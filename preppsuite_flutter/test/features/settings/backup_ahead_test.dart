import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_container.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_files.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_service.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/transfer/application/handover_photos.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backup_reader_3_1_0.dart' show BackupReader310;

/// A file that takes its time, and counts what has arrived.
class _SlowFile implements RandomAccessFile {
  _SlowFile({this.failAfter});

  /// Bytes after which the disk is full.
  final int? failAfter;
  final bytes = BytesBuilder();
  var writing = false;

  @override
  Future<RandomAccessFile> writeFrom(
    List<int> buffer, [
    int start = 0,
    int? end,
  ]) async {
    // What `dart:io` answers to a second operation on one file.
    if (writing) throw const FileSystemException('An async operation is …');
    writing = true;
    await Future<void>.delayed(const Duration(milliseconds: 2));
    writing = false;
    if (bytes.length + buffer.length > (failAfter ?? 1 << 40)) {
      throw const FileSystemException('No space left on device');
    }
    bytes.add(buffer);
    return this;
  }

  @override
  Future<RandomAccessFile> flush() async => this;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A source that hands out [most] bytes a read and tells [onRead].
class _Source extends MemoryByteRangeSource {
  _Source(super.bytes, {this.most = backupChunkSize, this.onRead});

  final int most;
  final void Function(int bytes)? onRead;
  var closed = false;

  @override
  Future<Uint8List> read(int offset, int length) async {
    final piece = await super.read(offset, min(length, most));
    onRead?.call(piece.length);
    return piece;
  }

  @override
  Future<void> close() async => closed = true;
}

/// A backup that works on several chunks at once is the backup it always
/// was, holds little in memory and lets go of everything (#501).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temp;
  late AppDatabase db;
  final key = FolderKey(Uint8List.fromList(List.filled(32, 7)));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    temp = Directory.systemTemp.createTempSync('ahead');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.upsertInventoryItem(
      InventoryItemsCompanion.insert(
        clientId: 'water',
        householdId: 'home',
        name: 'Trinkwasser',
        category: 'water',
        quantity: 12,
        unit: 'l',
        storageLocation: 'Keller',
        updatedAt: DateTime.utc(2026, 9, 8),
        dirty: const Value(true),
      ),
    );
  });
  tearDown(() async {
    await db.close();
    temp.deleteSync(recursive: true);
  });

  Uint8List noise(int length, int seed) {
    final random = Random(seed);
    return Uint8List.fromList(
      List.generate(length, (_) => random.nextInt(256)),
    );
  }

  Uint8List words(String word, int times) =>
      Uint8List.fromList(utf8.encode(word * times));

  BackupCandidate candidate(
    int index,
    BackupFileKind kind,
    Uint8List bytes, {
    Future<ByteRangeSource> Function()? open,
  }) => BackupCandidate(
    entry: BackupFileEntry(
      index: index,
      kind: kind,
      label: kind == BackupFileKind.photo ? '$index.jpg' : '$index.pdf',
      size: bytes.length,
      meta: {'owner': 'inventory', 'clientId': 'item-$index'},
    ),
    open: open ?? () async => MemoryByteRangeSource(bytes),
  );

  Future<List<String>> write(
    RandomAccessFile out,
    List<BackupCandidate> files, {
    BackupCancellation? cancellation,
    void Function(int bytes)? onBytes,
  }) => BackupService(db).writeBackup(
    out: out,
    householdId: 'home',
    passphrase: 'secret-123',
    files: files,
    cancellation: cancellation,
    onBytes: onBytes,
  );

  _Restored into(Directory folder) => _Restored(folder);

  group('the format is the one it was', () {
    test('a backup version 3.1.0 wrote comes back whole', () async {
      final source = await FileByteRangeSource.open(
        File('test/fixtures/backup_3_1_0.preppsuite'),
      );
      addTearDown(source.close);
      final backup = (await BackupFile.read(source))!;
      final opened = (await BackupService(
        db,
      ).open(backup, 'secret-123', householdId: 'home'))!;
      final target = into(Directory('${temp.path}/ziel'));

      final result = await restoreBackupFiles(
        reader: opened.file.reader!,
        key: opened.key,
        manifest: opened.files,
        selected: {0, 1, 2, 3},
        targets: target.targets,
      );

      expect(result.failed, isEmpty);
      expect(result.restored, 4);
      expect(
        {for (final photo in target.photos) photo.slot: photo.bytes},
        {0: words('Bild eins ', 60), 1: words('Bild zwei ', 60)},
      );
      expect(
        [for (final path in target.files) File(path).readAsBytesSync()],
        [words('Versicherungsschein ', 80), words('Lexikon ', 200)],
      );
    });

    test('version 3.1.0 reads what is written now', () async {
      final contents = [
        noise(700 * 1024, 1),
        noise(backupChunkSize * 2 + 77, 2),
        Uint8List(0),
        noise(1200 * 1024, 3),
        noise(backupChunkSize, 4),
        noise(10, 5),
      ];
      final file = File('${temp.path}/neu.preppsuite');
      final out = await file.open(mode: FileMode.write);
      await write(out, [
        for (final (index, bytes) in contents.indexed)
          candidate(
            index,
            index == 3 ? BackupFileKind.archive : BackupFileKind.photo,
            bytes,
          ),
      ]);
      await out.close();

      final source = await FileByteRangeSource.open(file);
      addTearDown(source.close);
      final reader = (await BackupReader310.open(source))!;
      final parameters = VaultParameters.fromJson(
        reader.envelope['key']! as Map<String, Object?>,
      )!;
      final backupKey = await deriveFolderKey('secret-123', parameters);
      for (final (index, bytes) in contents.indexed) {
        expect(await reader.nextEntry(), index);
        final read = BytesBuilder();
        final matches = await reader.copyEntry(
          index,
          encrypted: index != 3,
          key: backupKey,
          write: (piece) async => read.add(piece),
        );
        expect(matches, isTrue, reason: 'entry $index');
        expect(read.takeBytes(), bytes, reason: 'entry $index');
      }
      expect(await reader.nextEntry(), isNull);
    });

    test('every chunk has a nonce of its own', () async {
      final out = _SlowFile();
      final writer = BackupWriter(out, key);
      await writer.writeHeader({});
      // The same bytes throughout: only the nonce can tell them apart.
      for (var index = 0; index < 5; index++) {
        await writer.writeEntry(
          index,
          _Source(Uint8List(400), most: 40),
          encrypted: true,
        );
      }
      await writer.finish();

      final bytes = out.bytes.takeBytes();
      final view = ByteData.sublistView(bytes);
      final nonces = <String>{};
      var at = 14 + view.getUint32(10, Endian.little);
      var chunks = 0;
      while (bytes[at] == 0x46) {
        at += 5;
        while (true) {
          final length = view.getUint32(at, Endian.little);
          at += 4;
          if (length == 0) break;
          chunks++;
          nonces.add(base64Encode(bytes.sublist(at, at + 12)));
          at += length;
        }
        at += 4 + view.getUint32(at, Endian.little);
      }
      expect(chunks, 50);
      expect(nonces, hasLength(50));
    });
  });

  group('little is in memory at once', () {
    test('writing', () async {
      final out = _SlowFile();
      final writer = BackupWriter(out, key);
      await writer.writeHeader({});
      var read = 0;
      var written = 0;
      var most = 0;
      final bytes = noise(300 * 1024, 1);
      for (var index = 0; index < 6; index++) {
        await writer.writeEntry(
          index,
          _Source(
            bytes,
            most: 64 * 1024,
            onRead: (count) {
              read += count;
              most = max(most, read - written);
            },
          ),
          // Both kinds: sealing is slow, and so is the disk.
          encrypted: index.isEven,
          onBytes: (count) => written += count,
        );
        expect(writer.unitsUnderWay, lessThanOrEqualTo(backupUnitsAhead));
      }
      await writer.finish();

      expect(written, bytes.length * 6);
      // Several at a time, and no more than that.
      expect(most, greaterThan(64 * 1024));
      expect(most, lessThanOrEqualTo(backupUnitsAhead * 64 * 1024));
      expect(backupMaxBytesAhead, 4 * 1024 * 1024);
    });

    test('photos opened before their turn', () async {
      var open = 0;
      var most = 0;
      final bytes = noise(20 * 1024, 1);
      final unreadable = await write(_SlowFile(), [
        for (var index = 0; index < 30; index++)
          candidate(
            index,
            BackupFileKind.photo,
            bytes,
            open: () async {
              most = max(most, ++open);
              await Future<void>.delayed(const Duration(milliseconds: 1));
              if (index == 7) {
                open--;
                throw const FileSystemException('unreadable');
              }
              return _Counted(bytes, () => open--);
            },
          ),
      ]);

      expect(unreadable, ['7.jpg']);
      expect(open, 0);
      expect(most, inInclusiveRange(2, backupUnitsAhead));
    });

    test('reading', () async {
      final file = File('${temp.path}/lesen');
      final out = await file.open(mode: FileMode.write);
      final writer = BackupWriter(out, key);
      await writer.writeHeader({});
      final bytes = noise(300 * 1024, 1);
      for (var index = 0; index < 4; index++) {
        await writer.writeEntry(
          index,
          _Source(bytes, most: 64 * 1024),
          encrypted: true,
        );
      }
      await writer.finish();
      await out.close();

      var read = 0;
      var taken = 0;
      var most = 0;
      final reader = (await BackupReader.open(
        _Source(
          file.readAsBytesSync(),
          onRead: (count) {
            read += count;
            most = max(most, read - taken);
          },
        ),
      ))!;
      read = 0;
      most = 0;
      final results = <Future<bool>>[];
      while (true) {
        final index = await reader.nextEntry();
        if (index == null) break;
        final entry = await reader.readEntry(
          index,
          encrypted: true,
          key: key,
          write: (piece) async {
            await Future<void>.delayed(const Duration(milliseconds: 2));
            taken += piece.length;
          },
        );
        results.add(entry.matches);
      }
      expect(await Future.wait(results), everyElement(isTrue));
      expect(taken, bytes.length * 4);
      expect(most, greaterThan(64 * 1024));
      // Lengths, nonces and trailers come on top, a few hundred bytes each.
      expect(most, lessThan(backupUnitsAhead * 64 * 1024 + 8 * 1024));
    });
  });

  group('what stops half way lets go of everything', () {
    List<BackupCandidate> photos(List<_Source> opened, int count) => [
      for (var index = 0; index < count; index++)
        candidate(
          index,
          BackupFileKind.photo,
          Uint8List(0),
          open: () async {
            final source = _Source(noise(20 * 1024, index));
            opened.add(source);
            return source;
          },
        ),
    ];

    test('a cancel', () async {
      final out = _SlowFile();
      final cancellation = BackupCancellation();
      final opened = <_Source>[];
      await expectLater(
        write(
          out,
          photos(opened, 40),
          cancellation: cancellation,
          onBytes: (_) => cancellation.cancel(),
        ),
        throwsA(isA<BackupCancelled>()),
      );
      expect(out.writing, isFalse);
      final length = out.bytes.length;
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(out.bytes.length, length, reason: 'nothing is written after it');
      expect(opened, everyElement(predicate<_Source>((s) => s.closed)));
      expect(opened.length, lessThan(12));
    });

    test('a full disk', () async {
      final out = _SlowFile(failAfter: 120 * 1024);
      final opened = <_Source>[];
      await expectLater(
        write(out, photos(opened, 40)),
        throwsA(
          isA<FileSystemException>().having(
            (error) => error.message,
            'message',
            'No space left on device',
          ),
        ),
      );
      expect(out.writing, isFalse);
      expect(opened, everyElement(predicate<_Source>((s) => s.closed)));
      expect(opened.length, lessThan(16));
    });

    test('a restore onto a full disk', () async {
      final file = File('${temp.path}/voll.preppsuite');
      final out = await file.open(mode: FileMode.write);
      final writer = BackupWriter(out, key);
      await writer.writeHeader({});
      await writer.writeEntry(
        0,
        _Source(noise(400 * 1024, 1), most: 20 * 1024),
        encrypted: true,
      );
      await writer.finish();
      await out.close();
      final source = await FileByteRangeSource.open(file);
      addTearDown(source.close);
      final reader = (await BackupReader.open(source))!;
      final disk = _SlowFile(failAfter: 50 * 1024);

      expect(await reader.nextEntry(), 0);
      await expectLater(
        reader.copyEntry(0, encrypted: true, key: key, write: disk.writeFrom),
        throwsA(isA<FileSystemException>()),
      );
      expect(disk.writing, isFalse);
    });
  });

  test('photos come back in order, a damaged one costs only itself', () async {
    final file = File('${temp.path}/fotos.preppsuite');
    final out = await file.open(mode: FileMode.write);
    await write(out, [
      for (var index = 0; index < 20; index++)
        candidate(index, BackupFileKind.photo, noise(3000 + index, index)),
      candidate(20, BackupFileKind.document, noise(5000, 20)),
      candidate(21, BackupFileKind.photo, noise(3000, 21)),
    ]);
    await out.close();
    // Into the sealed bytes of the photo in the middle: the third from the
    // end of the photos is far enough from every header.
    final bytes = file.readAsBytesSync();
    final header = ByteData.sublistView(bytes).getUint32(10, Endian.little);
    var at = 14 + header;
    for (var skipped = 0; skipped < 9; skipped++) {
      at += 5;
      at += 4 + ByteData.sublistView(bytes).getUint32(at, Endian.little) + 4;
      at += 4 + ByteData.sublistView(bytes).getUint32(at, Endian.little);
    }
    bytes[at + 5 + 4 + 100] ^= 1;
    file.writeAsBytesSync(bytes);

    final source = await FileByteRangeSource.open(file);
    addTearDown(source.close);
    final opened = (await BackupService(
      db,
    ).open((await BackupFile.read(source))!, 'secret-123'))!;
    final target = into(Directory('${temp.path}/ziel'));
    final result = await restoreBackupFiles(
      reader: opened.file.reader!,
      key: opened.key,
      manifest: opened.files,
      selected: {for (var index = 0; index < 22; index++) index},
      targets: target.targets,
    );

    expect(result.failed, ['9.jpg']);
    expect(result.restored, 21);
    expect(
      [for (final photo in target.photos) photo.name],
      [
        for (var index = 0; index < 22; index++)
          if (index != 9 && index != 20) '$index.jpg',
      ],
    );
    expect(target.photos.last.bytes, noise(3000, 21));
  });
}

/// What a restore handed over, and where to.
class _Restored {
  _Restored(this.folder);

  final Directory folder;
  final photos = <HandoverPhoto>[];
  final files = <String>[];

  late final targets = BackupFileTargets(
    folder: () async => folder,
    addPhotos: (taken) async {
      photos.addAll(taken);
      return taken.length;
    },
    addDocument: (location, _, _) async => files.add(location),
    useMap: (location, _) async => files.add(location),
    addArchive: (location, _, _) async => files.add(location),
  );
}

/// Tells [onClose] when it is let go.
class _Counted extends MemoryByteRangeSource {
  _Counted(super.bytes, this.onClose);

  final void Function() onClose;

  @override
  Future<void> close() async => onClose();
}
