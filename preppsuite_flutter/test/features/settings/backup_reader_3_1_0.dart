/// The reader of version 3.1.0, as it was released.
///
/// A backup written today has to open in the version somebody still has, so
/// the tests hand it to this one (#501). Not to be changed along with
/// `backup_container.dart`: it says what that version does.
library;

import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart'
    show ByteRangeSource;
import 'package:preppsuite_flutter/features/settings/application/backup_container.dart'
    show BackupFormatException;
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';

const backupContainerVersion = 3;
const backupChunkSize = 1024 * 1024;

const _magic = 'PSBACKUP';
const _entryTag = 0x46; // F
const _endTag = 0x45; // E
const _nonceLength = 12;
const _macLength = 16;
const _maxTrailerLength = 64 * 1024;
const _maxChunkLength = backupChunkSize + _nonceLength + _macLength;

/// Reads a container front to back.
///
/// Sequential, but through a [ByteRangeSource]: skipping an entry the
/// person did not ask for jumps over its chunks instead of reading them,
/// which for an archive left out of a restore is the difference between
/// a second and an hour.
class BackupReader310 {
  BackupReader310._(this._source, this.envelope, this._offset);

  final ByteRangeSource _source;

  /// The format 2 envelope this container carries as its header.
  final Map<String, Object?> envelope;

  int _offset;
  bool _done = false;

  /// Null when [source] is not a format 3 container.
  static Future<BackupReader310?> open(ByteRangeSource source) async {
    final start = await source.read(0, _magic.length + 2 + 4);
    if (start.length < _magic.length + 6 ||
        ascii.decode(start.sublist(0, 8), allowInvalid: true) != _magic) {
      return null;
    }
    final view = ByteData.sublistView(start);
    final version = view.getUint16(_magic.length, Endian.little);
    if (version != backupContainerVersion) {
      throw const BackupFormatException('unknown container version');
    }
    final length = view.getUint32(_magic.length + 2, Endian.little);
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
    return BackupReader310._(source, decoded, offset + length);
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
    void Function(int bytes)? onBytes,
    bool preservePosition = false,
  }) async {
    // A restore may authenticate and hash before deciding whether an
    // existing file is identical. A mismatch then needs a second pass.
    final start = _offset;
    try {
      final hash = const DartSha256().newHashSink();
      var size = 0;
      var chunk = 0;
      while (true) {
        final length = await _u32At(_offset);
        _offset += 4;
        if (length == 0) break;
        if (length > _maxChunkLength) {
          throw const BackupFormatException('chunk too large');
        }
        final stored = await _readExactly(_source, _offset, length);
        _offset += length;
        final clear = encrypted
            ? await _openChunk(stored, key.bytes, index, chunk)
            : stored;
        if (clear == null) {
          // One flipped bit in a photo or a document (#405). Stopping
          // here left the reader in the middle of the entry, and the next
          // entry was looked for in its chunks: every file after it was
          // lost, and the restore ended in "backup failed". The rest of
          // this entry is stepped over from where it began.
          _offset = start;
          await skipEntry();
          return false;
        }
        hash.add(clear);
        size += clear.length;
        chunk++;
        await write(clear);
        onBytes?.call(clear.length);
      }
      hash.close();

      final trailerLength = await _u32At(_offset);
      _offset += 4;
      if (trailerLength > _maxTrailerLength) {
        throw const BackupFormatException('trailer too large');
      }
      final trailer = await _readExactly(_source, _offset, trailerLength);
      _offset += trailerLength;

      final String sealed;
      try {
        sealed = utf8.decode(trailer);
      } on FormatException {
        return false;
      }
      final clear = await decryptFromFolder(sealed, key);
      if (clear == null) return false;
      final Object? facts;
      try {
        facts = jsonDecode(clear);
      } on FormatException {
        return false;
      }
      if (facts is! Map<String, Object?>) return false;
      return facts['index'] == index &&
          facts['size'] == size &&
          facts['sha256'] == base64Encode(hash.hashBytes);
    } finally {
      if (preservePosition) _offset = start;
    }
  }

  Future<int> _u32At(int offset) async {
    final bytes = await _readExactly(_source, offset, 4);
    return ByteData.sublistView(bytes).getUint32(0, Endian.little);
  }
}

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
