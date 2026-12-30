/// Backup format 3: the household and every file that belongs to it, in
/// one file that is written and read a piece at a time (#114).
///
/// Formats 1 and 2 were a JSON envelope, built in memory and handed to a
/// file picker whole. That is fine for rows and settings and impossible
/// for what a household keeps beside them: a Wikipedia archive is fifty
/// gigabytes. So the files go into a container of their own, and the
/// envelope rides in it as its header -- the same map, decrypted by the
/// same code, so a format 3 backup restores its household exactly as a
/// format 2 one does.
///
/// ```text
/// file    = "PSBACKUP" u16(3) u32(len) header-json entry* "E"
/// entry   = "F" u32(index) chunk* u32(0) u32(len) trailer
/// chunk   = u32(len) bytes                 -- len > 0
/// ```
///
/// All integers little-endian. The header is the format 2 envelope plus
/// a `files` section: the list of entries, encrypted like every other
/// section. Each entry is cut into chunks of at most [backupChunkSize]
/// bytes, and its trailer -- encrypted too -- carries its index, length
/// and SHA-256, so a file that was cut short, swapped with another or
/// altered is refused rather than restored.
///
/// What is private is encrypted chunk by chunk: the photos, the
/// household's own documents and a map the app built around its place
/// (#342). What is public is not -- the knowledge archives and a map
/// extract somebody downloaded whole are the same bytes anybody can
/// download, and AES-GCM in pure Dart runs at a few megabytes a second,
/// which for an encyclopedia is the better part of a day. Their integrity
/// rests on the hash in the encrypted trailer instead, and which archives
/// a household keeps is only in the encrypted list. Which entries are
/// sealed the list says (`BackupFileEntry.encrypted`).
library;

import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import '../../../core/bounded_input.dart';
import '../../../core/resource_limits.dart';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart' show PlatformException;

import '../../maps/application/pmtiles_archive.dart' show ByteRangeSource;
import '../../sharing/application/folder_crypto.dart';

/// The version a container announces after its magic.
const backupContainerVersion = 3;

/// How much of a file goes into one chunk.
const backupChunkSize = 1024 * 1024;

/// How many units a backup or a restore has under way at once (#501): a
/// chunk being sealed or opened, a file opened before its turn.
///
/// AES-GCM in pure Dart takes some 50 ms a megabyte on a fast computer and
/// several times that on a telephone, on one core, and a household's photos
/// are sealed twice: on the device and in the backup. Four at a time use the
/// cores a telephone has to spare, and keep what is in memory small. What is
/// written and in which order does not change.
const backupUnitsAhead = 4;

/// The most file contents a backup or a restore holds at once: chunks read
/// and not yet passed on. Beside them come at most [backupUnitsAhead] - 1
/// photos opened before their turn, or read back and waiting for it.
const backupMaxBytesAhead = backupUnitsAhead * backupChunkSize;

const _magic = 'PSBACKUP';
const _entryTag = 0x46; // F
const _endTag = 0x45; // E
const _nonceLength = 12;
const _macLength = 16;

/// The largest header a container may have (#420).
///
/// The header is the household's rows and settings, read whole, decoded
/// and parsed before anything in the file is checked. Up to 3.0.3 it could
/// claim 512 MiB, and a crafted file could take a telephone's memory with
/// it. A household is a few megabytes; the shared folder already refuses a
/// device file of the same rows above [maxSnapshotBytes], and the slack on
/// top is for the settings and the list of files beside them. The writer
/// keeps to it as well, so no backup is written that cannot be read back.
const backupMaxHeaderBytes = maxSnapshotBytes + 8 * 1024 * 1024;
const _maxTrailerLength = 64 * 1024;
const _maxChunkLength = backupChunkSize + _nonceLength + _macLength;

/// Whether [head] -- the first bytes of a file -- start a format 3
/// container rather than a JSON backup.
bool looksLikeBackupContainer(List<int> head) {
  if (head.length < _magic.length) return false;
  for (var i = 0; i < _magic.length; i++) {
    if (head[i] != _magic.codeUnitAt(i)) return false;
  }
  return true;
}

/// A [ByteRangeSource] over bytes already in memory -- a photo, opened
/// out of the vault, on its way into a backup.
class MemoryByteRangeSource implements ByteRangeSource {
  MemoryByteRangeSource(this.bytes);

  final Uint8List bytes;

  @override
  Future<Uint8List> read(int offset, int length) async {
    if (offset >= bytes.length) return Uint8List(0);
    final end = offset + length > bytes.length ? bytes.length : offset + length;
    return Uint8List.sublistView(bytes, offset, end);
  }

  @override
  Future<void> close() async {}
}

/// Thrown when a container is damaged, cut short or altered.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => 'BackupFormatException: $message';
}

/// Thrown out of a long write or read that was cancelled.
class BackupCancelled implements Exception {
  const BackupCancelled();
}

/// Asked between chunks whether to stop.
class BackupCancellation extends CancellationToken {
  bool get isCancelled => cancelled;
  @override
  void check() {
    if (cancelled) throw const BackupCancelled();
  }
}

/// Steps that begin as soon as there is room and take effect one after the
/// other, in the order they were added (#501).
///
/// The first step to fail ends the row: nothing after it takes effect, and
/// its error comes out of the next [room] and of [done].
class _InOrder {
  Future<void> _last = Future.value();
  final _open = ListQueue<Future<void>>();
  (Object, StackTrace)? _failure;

  /// Units added and not yet through.
  int get length => _open.length;

  /// Comes back once another unit may be added.
  Future<void> room() async {
    while (_failure == null && _open.length >= backupUnitsAhead) {
      await _open.first;
    }
    _throwFailure();
  }

  /// Adds [work], which has begun, and what [then] does with its outcome.
  /// [isUnit] false is for what weighs nothing and needs no [room].
  void add<T>(
    Future<T> work,
    Future<void> Function(T value) then, {
    bool isUnit = true,
  }) {
    // Looked at in its turn; until then an error is nobody's.
    work.ignore();
    final before = _last;
    Future<void> step() async {
      await before;
      if (_failure != null) return;
      try {
        await then(await work);
      } on Object catch (error, stack) {
        _failure = (error, stack);
      }
    }

    late final Future<void> mine;
    mine = step().whenComplete(() {
      if (isUnit) _open.remove(mine);
    });
    _last = mine;
    if (isUnit) _open.add(mine);
  }

  /// Once nothing is under way any more, failed or not.
  Future<void> settled() => _last;

  Future<void> done() async {
    await _last;
    _throwFailure();
  }

  void _throwFailure() {
    if (_failure case (final error, final stack)?) {
      Error.throwWithStackTrace(error, stack);
    }
  }
}

/// Writes a container, the entries in the order the header lists them.
///
/// [writeEntry] comes back once the file is read; the last chunks may still
/// be on their way then. [finish] waits for them. After an error or a
/// cancel, [settled] has to be awaited before the file is closed.
class BackupWriter {
  BackupWriter(
    this._out,
    this._key, {
    @visibleForTesting this.maxHeaderBytes = backupMaxHeaderBytes,
  });

  final RandomAccessFile _out;
  final FolderKey _key;

  /// [backupMaxHeaderBytes], smaller only in tests.
  final int maxHeaderBytes;

  Future<void> writeHeader(Map<String, Object?> envelope) async {
    final header = utf8.encode(jsonEncode(envelope));
    if (header.length > maxHeaderBytes) {
      // Refused here rather than written: a reader would refuse it later,
      // when the backup is all that is left.
      throw const BackupFormatException('household too large for a backup');
    }
    final start = BytesBuilder(copy: false)
      ..add(ascii.encode(_magic))
      ..add(_u16(backupContainerVersion))
      ..add(_u32(header.length));
    await _out.writeFrom(start.takeBytes());
    await _out.writeFrom(header);
  }

  final _writing = _InOrder();

  /// Chunks read and not yet written.
  int get unitsUnderWay => _writing.length;

  /// Once nothing is written any more, whatever became of it.
  Future<void> settled() => _writing.settled();

  /// Copies everything [source] holds into entry [index].
  ///
  /// Read until a read comes back empty rather than until one comes back
  /// short: that costs one read per file, and it does not depend on any
  /// source filling every buffer it is handed. [onBytes] is told how many
  /// bytes went in, for a progress bar.
  Future<void> writeEntry(
    int index,
    ByteRangeSource source, {
    required bool encrypted,
    BackupCancellation? cancellation,
    void Function(int bytes)? onBytes,
  }) async {
    _write(Future.value([_entryTag, ..._u32(index)]));
    final hash = const DartSha256().newHashSink();
    var offset = 0;
    var chunk = 0;
    while (true) {
      cancellation?.check();
      await _writing.room();
      final clear = _own(await source.read(offset, backupChunkSize));
      if (clear.isEmpty) break;
      final size = clear.length;
      _writing.add(
        encrypted
            ? _sealChunk(clear, _key.bytes, index, chunk)
            : Future.value(clear),
        (stored) async {
          await _out.writeFrom(_u32(stored.length));
          await _out.writeFrom(stored);
          onBytes?.call(size);
        },
      );
      hash.add(clear);
      offset += size;
      chunk++;
    }
    hash.close();
    _write(Future.value(_u32(0)));
    _write(
      encryptForFolder(
        jsonEncode({
          'index': index,
          'size': offset,
          'sha256': base64Encode(hash.hashBytes),
        }),
        _key,
      ).then((sealed) {
        final trailer = utf8.encode(sealed);
        return [..._u32(trailer.length), ...trailer];
      }),
    );
  }

  /// The few bytes around the chunks.
  void _write(Future<List<int>> bytes) =>
      _writing.add(bytes, _out.writeFrom, isUnit: false);

  Future<void> finish() async {
    await _writing.done();
    await _out.writeFrom([_endTag]);
    await _out.flush();
  }
}

/// [bytes] in a buffer of their own. A view into a whole photo would keep
/// that photo in memory, and send all of it to the isolate that seals this
/// part.
Uint8List _own(Uint8List bytes) => bytes.length == bytes.buffer.lengthInBytes
    ? bytes
    : Uint8List.fromList(bytes);

/// Reads a container front to back.
///
/// Sequential, but through a [ByteRangeSource]: skipping an entry the
/// person did not ask for jumps over its chunks instead of reading them,
/// which for an archive left out of a restore is the difference between
/// a second and an hour.
class BackupReader {
  BackupReader._(this._source, this.envelope, this._offset);

  final ByteRangeSource _source;

  /// The format 2 envelope this container carries as its header.
  final Map<String, Object?> envelope;

  int _offset;
  bool _done = false;

  /// The chunks of every entry being read, one row: they go to their
  /// entries in the order they lie in the file.
  var _reading = _InOrder();

  /// Null when [source] is not a format 3 container.
  static Future<BackupReader?> open(ByteRangeSource source) async {
    final start = await source.read(0, _magic.length + 2 + 4);
    if (start.length < _magic.length + 6 || !looksLikeBackupContainer(start)) {
      return null;
    }
    final view = ByteData.sublistView(start);
    final version = view.getUint16(_magic.length, Endian.little);
    if (version != backupContainerVersion) {
      throw const BackupFormatException('unknown container version');
    }
    final length = view.getUint32(_magic.length + 2, Endian.little);
    if (length > backupMaxHeaderBytes) {
      throw const BackupFormatException('header too large');
    }
    final offset = start.length;
    final header = await _readExactly(source, offset, length);
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(header));
    } on FormatException {
      throw const BackupFormatException('header is not JSON');
    }
    if (decoded is! Map<String, Object?>) {
      throw const BackupFormatException('header is not an object');
    }
    return BackupReader._(source, decoded, offset + length);
  }

  /// The index of the next entry, or null at the end.
  ///
  /// After this the caller has to take the entry -- [copyEntry] or
  /// [skipEntry] -- before asking for the next.
  Future<int?> nextEntry() async {
    if (_done) return null;
    final tag = await _readExactly(_source, _offset, 1);
    _offset += 1;
    if (tag[0] == _endTag) {
      _done = true;
      return null;
    }
    if (tag[0] != _entryTag) {
      throw const BackupFormatException('expected an entry');
    }
    final index = await _u32At(_offset);
    _offset += 4;
    return index;
  }

  /// Steps over the entry [nextEntry] just named, without reading it.
  Future<void> skipEntry() async {
    while (true) {
      final length = await _u32At(_offset);
      _offset += 4;
      if (length == 0) break;
      if (length > _maxChunkLength) {
        throw const BackupFormatException('chunk too large');
      }
      _offset += length;
    }
    final trailer = await _u32At(_offset);
    if (trailer > _maxTrailerLength) {
      throw const BackupFormatException('trailer too large');
    }
    _offset += 4 + trailer;
  }

  /// Hands the entry [nextEntry] just named to [write], a chunk at a
  /// time, and checks it against its trailer at the end.
  ///
  /// Returns false when the entry does not match -- a damaged chunk, a
  /// wrong length, a wrong hash, a trailer for a different entry or one
  /// that does not decode. The caller has then written something it must
  /// throw away; nothing here can unwrite it. Either way the reader stands
  /// after the whole entry, trailer included, so that the next one is read
  /// from where it starts (#405).
  Future<bool> copyEntry(
    int index, {
    required bool encrypted,
    required FolderKey key,
    required Future<void> Function(Uint8List bytes) write,
    BackupCancellation? cancellation,
    void Function(int bytes)? onBytes,
    bool preservePosition = false,
  }) async {
    // A restore may authenticate and hash before deciding whether an
    // existing file is identical. A mismatch then needs a second pass.
    final start = _offset;
    try {
      final entry = await readEntry(
        index,
        encrypted: encrypted,
        key: key,
        write: write,
        cancellation: cancellation,
        onBytes: onBytes,
      );
      return await entry.matches;
    } finally {
      if (preservePosition) _offset = start;
    }
  }

  /// [copyEntry] for somebody who does not wait: comes back as soon as the
  /// entry is read from the file and the next one can be asked for, while
  /// its last chunks are still being opened (#501). `matches` is what
  /// [copyEntry] answers, once they are through.
  ///
  /// A spot of the medium that cannot be read (#552) is a damaged chunk
  /// like any other: the stick that has gone bad in one photo still has the
  /// others. The lengths between the chunks cannot be done without, so a
  /// medium that is gone altogether, or a bad spot right there, ends the
  /// reading with the error it gave.
  ///
  /// When this throws, nothing is written any more.
  Future<({Future<bool> matches})> readEntry(
    int index, {
    required bool encrypted,
    required FolderKey key,
    required Future<void> Function(Uint8List bytes) write,
    BackupCancellation? cancellation,
    void Function(int bytes)? onBytes,
  }) async {
    final reading = _reading;
    final hash = const DartSha256().newHashSink();
    final matches = Completer<bool>();
    var size = 0;
    var chunk = 0;
    var damaged = false;
    try {
      while (true) {
        cancellation?.check();
        final length = await _u32At(_offset);
        _offset += 4;
        if (length == 0) break;
        if (length > _maxChunkLength) {
          throw const BackupFormatException('chunk too large');
        }
        await reading.room();
        if (damaged) {
          // One flipped bit in a photo or a document (#405). The rest of
          // the entry is stepped over, so that the next one is found.
          _offset += length;
          continue;
        }
        final Uint8List stored;
        try {
          stored = await _readExactly(_source, _offset, length);
        } on Object catch (error) {
          if (!_isReadError(error)) rethrow;
          damaged = true;
          _offset += length;
          continue;
        }
        _offset += length;
        reading.add(
          encrypted
              ? _openChunk(stored, key.bytes, index, chunk)
              : Future<Uint8List?>.value(stored),
          (clear) async {
            if (clear == null) damaged = true;
            if (damaged || clear == null) return;
            hash.add(clear);
            size += clear.length;
            await write(clear);
            onBytes?.call(clear.length);
          },
        );
        chunk++;
      }

      final trailerLength = await _u32At(_offset);
      _offset += 4;
      if (trailerLength > _maxTrailerLength) {
        throw const BackupFormatException('trailer too large');
      }
      Future<Map<String, Object?>?> says;
      try {
        says = _openTrailer(
          await _readExactly(_source, _offset, trailerLength),
          key,
        );
      } on Object catch (error) {
        if (!_isReadError(error)) rethrow;
        says = Future.value();
      }
      _offset += trailerLength;

      reading.add(says, (facts) async {
        hash.close();
        matches.complete(
          !damaged &&
              facts != null &&
              facts['index'] == index &&
              facts['size'] == size &&
              facts['sha256'] == base64Encode(hash.hashBytes),
        );
      }, isUnit: false);
    } on Object {
      // What is under way may still be writing into a file the caller is
      // about to close. The row begins anew: the entries before this one
      // have what they need.
      await reading.settled();
      _reading = _InOrder();
      rethrow;
    }
    Future<bool> outcome() async {
      await reading.settled();
      // Something failed before the end of the entry: that is the answer.
      if (!matches.isCompleted) await reading.done();
      return matches.future;
    }

    return (matches: outcome()..ignore());
  }

  static Future<Map<String, Object?>?> _openTrailer(
    Uint8List trailer,
    FolderKey key,
  ) async {
    try {
      final clear = await decryptFromFolder(utf8.decode(trailer), key);
      final facts = clear == null ? null : jsonDecode(clear);
      return facts is Map<String, Object?> ? facts : null;
    } on FormatException {
      return null;
    }
  }

  Future<int> _u32At(int offset) async {
    final bytes = await _readExactly(_source, offset, 4);
    return ByteData.sublistView(bytes).getUint32(0, Endian.little);
  }
}

/// Whether [error] is the system failing to read a file, as a [File] or the
/// native bridges say it -- not the file making no sense, and not a cancel.
bool _isReadError(Object error) =>
    error is FileSystemException || error is PlatformException;

/// [length] bytes at [offset], or a [BackupFormatException] when the
/// file ends first. Read in pieces: a header of a few hundred megabytes
/// should not be one message across a platform channel.
Future<Uint8List> _readExactly(
  ByteRangeSource source,
  int offset,
  int length,
) async {
  if (length == 0) return Uint8List(0);
  final out = BytesBuilder(copy: false);
  var read = 0;
  while (read < length) {
    final want = length - read > 4 * backupChunkSize
        ? 4 * backupChunkSize
        : length - read;
    final piece = await source.read(offset + read, want);
    if (piece.isEmpty) {
      throw const BackupFormatException('file ends early');
    }
    out.add(piece);
    read += piece.length;
  }
  return out.takeBytes();
}

/// What a chunk is bound to. Without it a chunk could be moved to
/// another place in the same entry, or into another entry, and still
/// decrypt.
List<int> _aad(int index, int chunk) =>
    utf8.encode('psbackup$backupContainerVersion/$index/$chunk');

// Off the interface's isolate: a megabyte of AES-GCM in pure Dart is a
// good part of a second.
Future<Uint8List> _sealChunk(
  Uint8List clear,
  Uint8List key,
  int index,
  int chunk,
) => Isolate.run(() async {
  final algorithm = AesGcm.with256bits();
  final box = await algorithm.encrypt(
    clear,
    secretKey: SecretKey(key),
    nonce: algorithm.newNonce(),
    aad: _aad(index, chunk),
  );
  return (BytesBuilder(copy: false)
        ..add(box.nonce)
        ..add(box.cipherText)
        ..add(box.mac.bytes))
      .takeBytes();
});

Future<Uint8List?> _openChunk(
  Uint8List stored,
  Uint8List key,
  int index,
  int chunk,
) {
  if (stored.length < _nonceLength + _macLength) return Future.value(null);
  return Isolate.run(() async {
    final body = stored.length - _macLength;
    try {
      final clear = await AesGcm.with256bits().decrypt(
        SecretBox(
          Uint8List.sublistView(stored, _nonceLength, body),
          nonce: Uint8List.sublistView(stored, 0, _nonceLength),
          mac: Mac(Uint8List.sublistView(stored, body)),
        ),
        secretKey: SecretKey(key),
        aad: _aad(index, chunk),
      );
      return Uint8List.fromList(clear);
    } on SecretBoxAuthenticationError {
      return null;
    }
  });
}

Uint8List _u16(int value) =>
    Uint8List(2)..buffer.asByteData().setUint16(0, value, Endian.little);

Uint8List _u32(int value) =>
    Uint8List(4)..buffer.asByteData().setUint32(0, value, Endian.little);
