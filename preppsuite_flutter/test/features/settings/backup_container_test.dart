import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/resource_limits.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_container.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_files.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_service.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/transfer/application/handover_photos.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Format 3: a backup that carries the files beside the rows (#114).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  late Directory temp;
  late AppDatabase source;
  late AppDatabase target;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('backup3');
    source = AppDatabase.forTesting(NativeDatabase.memory());
    target = AppDatabase.forTesting(NativeDatabase.memory());
    await source.upsertInventoryItem(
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
    await source.close();
    await target.close();
    await temp.delete(recursive: true);
  });

  // Larger than one chunk, so the chunking is exercised and not only the
  // single-chunk case.
  final archiveBytes = Uint8List.fromList(
    List.generate(backupChunkSize * 2 + 4321, (i) => (i * 31) % 251),
  );
  final photoBytes = Uint8List.fromList(utf8.encode('JPEG-' * 1000));
  final documentBytes = Uint8List.fromList(
    utf8.encode('Versicherungsschein Nummer 4711 ' * 2000),
  );

  List<BackupCandidate> candidates() => [
    BackupCandidate(
      entry: BackupFileEntry(
        index: 0,
        kind: BackupFileKind.photo,
        label: 'b3f0.jpg',
        size: photoBytes.length,
        meta: const {'owner': 'inventory', 'clientId': 'water'},
      ),
      open: () async => MemoryByteRangeSource(photoBytes),
    ),
    BackupCandidate(
      entry: BackupFileEntry(
        index: 1,
        kind: BackupFileKind.document,
        label: 'police.pdf',
        size: documentBytes.length,
        meta: const {'indexed': true},
      ),
      open: () async => MemoryByteRangeSource(documentBytes),
    ),
    BackupCandidate(
      entry: BackupFileEntry(
        index: 2,
        kind: BackupFileKind.archive,
        label: 'wikipedia_de_test.zim',
        size: archiveBytes.length,
        meta: const {'selected': true},
      ),
      open: () async => MemoryByteRangeSource(archiveBytes),
    ),
  ];

  Future<File> write({List<BackupCandidate>? files}) async {
    final file = File('${temp.path}/sicherung.preppsuite');
    final out = await file.open(mode: FileMode.write);
    await BackupService(source).writeBackup(
      out: out,
      householdId: 'home',
      passphrase: 'secret-123',
      files: files ?? candidates(),
    );
    await out.close();
    return file;
  }

  Future<OpenedBackup?> open(File file, [String pass = 'secret-123']) async {
    final backup = await BackupFile.read(await FileByteRangeSource.open(file));
    return BackupService(target).open(backup!, pass, householdId: 'home');
  }

  ({
    BackupFileTargets targets,
    List<HandoverPhoto> photos,
    List<String> documents,
    List<String> archives,
  })
  targetsInto(Directory folder) {
    final photos = <HandoverPhoto>[];
    final documents = <String>[];
    final archives = <String>[];
    return (
      targets: BackupFileTargets(
        folder: () async => folder,
        addPhotos: (taken) async {
          photos.addAll(taken);
          return taken.length;
        },
        addDocument: (location, label, entry) async => documents.add(location),
        useMap: (location, label) async {},
        addArchive: (location, label, entry) async => archives.add(location),
      ),
      photos: photos,
      documents: documents,
      archives: archives,
    );
  }

  test('rows and files come back, byte for byte', () async {
    final file = await write();
    final opened = await open(file);
    expect(opened, isNotNull);
    expect(opened!.files.map((e) => e.label), [
      'b3f0.jpg',
      'police.pdf',
      'wikipedia_de_test.zim',
    ]);

    expect(await BackupService(target).restoreOpened(opened), 1);

    final folder = Directory('${temp.path}/ziel');
    final into = targetsInto(folder);
    final result = await restoreBackupFiles(
      reader: opened.file.reader!,
      key: opened.key,
      manifest: opened.files,
      selected: {0, 1, 2},
      targets: into.targets,
    );

    expect(result.failed, isEmpty);
    expect(result.restored, 3);
    expect(into.photos.single.bytes, photoBytes);
    expect(into.photos.single.clientId, 'water');
    expect(await File(into.documents.single).readAsBytes(), documentBytes);
    expect(
      into.documents.single,
      contains(restoredDocumentsFolder),
      reason: 'the household papers go into a folder of their own',
    );
    expect(await File(into.archives.single).readAsBytes(), archiveBytes);
    expect(
      folder.listSync(recursive: true).whereType<File>().map((f) => f.path),
      everyElement(isNot(endsWith('.part'))),
    );
  });

  test('a second photo of an item comes back as the second (#211)', () async {
    BackupCandidate photo(int index, String label, Map<String, Object?> meta) =>
        BackupCandidate(
          entry: BackupFileEntry(
            index: index,
            kind: BackupFileKind.photo,
            label: label,
            size: photoBytes.length,
            meta: meta,
          ),
          open: () async => MemoryByteRangeSource(photoBytes),
        );
    final file = await write(
      files: [
        photo(0, 'a.jpg', const {'owner': 'inventory', 'clientId': 'water'}),
        photo(1, 'b.jpg', const {
          'owner': 'inventory',
          'clientId': 'water',
          'slot': 1,
        }),
        // A place no item has: refused rather than guessed at.
        photo(2, 'c.jpg', const {
          'owner': 'inventory',
          'clientId': 'water',
          'slot': 5,
        }),
      ],
    );
    final opened = (await open(file))!;

    final into = targetsInto(Directory('${temp.path}/ziel'));
    final result = await restoreBackupFiles(
      reader: opened.file.reader!,
      key: opened.key,
      manifest: opened.files,
      selected: {0, 1, 2},
      targets: into.targets,
    );

    expect(
      {for (final photo in into.photos) photo.name: photo.slot},
      {
        'a.jpg': 0,
        'b.jpg': 1,
      },
    );
    expect(result.failed, ['c.jpg']);
  });

  test('private files are encrypted, public ones are not', () async {
    final bytes = await (await write()).readAsBytes();
    final text = latin1.decode(bytes);
    expect(text.contains('Versicherungsschein'), isFalse);
    expect(text.contains('JPEG-JPEG'), isFalse);
    // Which files a household keeps is in the encrypted list only.
    expect(text.contains('police.pdf'), isFalse);
    expect(text.contains('wikipedia_de_test'), isFalse);
  });

  test('a wrong passphrase opens nothing', () async {
    expect(await open(await write(), 'wrong-pass'), isNull);
  });

  test('an altered archive is refused, not restored', () async {
    final file = await write();
    final bytes = await file.readAsBytes();
    // Somewhere in the middle of the archive's plain bytes.
    final marker = archiveBytes.sublist(backupChunkSize, backupChunkSize + 64);
    final at = _indexOf(bytes, marker);
    expect(at, greaterThan(0));
    bytes[at + 10] ^= 0xff;
    await file.writeAsBytes(bytes);

    final opened = (await open(file))!;
    final folder = Directory('${temp.path}/ziel');
    final into = targetsInto(folder);
    final result = await restoreBackupFiles(
      reader: opened.file.reader!,
      key: opened.key,
      manifest: opened.files,
      selected: {2},
      targets: into.targets,
    );
    expect(result.failed, ['wikipedia_de_test.zim']);
    expect(into.archives, isEmpty);
    expect(folder.listSync(recursive: true).whereType<File>(), isEmpty);
  });

  group('a damaged private file costs only itself (#405)', () {
    Future<
      ({
        BackupFilesRestored result,
        List<HandoverPhoto> photos,
        List<String> documents,
        List<String> archives,
      })
    >
    restoreAfter(void Function(Uint8List bytes) damage) async {
      final file = await write();
      final bytes = await file.readAsBytes();
      damage(bytes);
      await file.writeAsBytes(bytes);

      final opened = (await open(file))!;
      final into = targetsInto(Directory('${temp.path}/ziel'));
      final result = await restoreBackupFiles(
        reader: opened.file.reader!,
        key: opened.key,
        manifest: opened.files,
        selected: {0, 1, 2},
        targets: into.targets,
      );
      return (
        result: result,
        photos: into.photos,
        documents: into.documents,
        archives: into.archives,
      );
    }

    test('a flipped bit in a document leaves the files after it', () async {
      final restored = await restoreAfter((bytes) {
        final document = _entries(bytes).singleWhere((e) => e.index == 1);
        bytes[document.chunks.first + 20] ^= 0x01;
      });

      expect(restored.result.failed, ['police.pdf']);
      expect(restored.result.restored, 2);
      expect(restored.documents, isEmpty);
      expect(restored.photos.single.bytes, photoBytes);
      expect(await File(restored.archives.single).readAsBytes(), archiveBytes);
    });

    test('so does one in a photo', () async {
      final restored = await restoreAfter((bytes) {
        final photo = _entries(bytes).singleWhere((e) => e.index == 0);
        bytes[photo.chunks.first + 20] ^= 0x01;
      });

      expect(restored.result.failed, ['b3f0.jpg']);
      expect(restored.photos, isEmpty);
      expect(
        await File(restored.documents.single).readAsBytes(),
        documentBytes,
      );
      expect(await File(restored.archives.single).readAsBytes(), archiveBytes);
    });

    test('and a trailer that is not even text', () async {
      final restored = await restoreAfter((bytes) {
        final document = _entries(bytes).singleWhere((e) => e.index == 1);
        bytes[document.trailer + 5] = 0xff;
      });

      expect(restored.result.failed, ['police.pdf']);
      expect(await File(restored.archives.single).readAsBytes(), archiveBytes);
    });

    test('pictures read before a file that ends early are kept', () async {
      final file = await write();
      final bytes = await file.readAsBytes();
      final archive = _entries(bytes).singleWhere((e) => e.index == 2);
      // Cut off in the middle of the archive, as by a full disk.
      await file.writeAsBytes(bytes.sublist(0, archive.chunks[1] + 100));

      final opened = (await open(file))!;
      final into = targetsInto(Directory('${temp.path}/ziel'));
      await expectLater(
        restoreBackupFiles(
          reader: opened.file.reader!,
          key: opened.key,
          manifest: opened.files,
          selected: {0, 1, 2},
          targets: into.targets,
        ),
        throwsA(isA<BackupFormatException>()),
      );

      expect(into.photos.single.bytes, photoBytes);
    });
  });

  group('a check reads to the end (#543)', () {
    /// The backup after [change], opened and checked.
    Future<BackupCheck> checkAfter(
      Uint8List Function(Uint8List bytes) change, {
      List<BackupCandidate>? files,
    }) async {
      final file = await write(files: files);
      await file.writeAsBytes(change(await file.readAsBytes()));
      final opened = (await open(file))!;
      return BackupService(target).check(opened);
    }

    Uint8List flipped(Uint8List bytes, int at) => bytes..[at] ^= 0x01;
    List<String> labels(List<BackupFileEntry> entries) => [
      for (final entry in entries) entry.label,
    ];

    test('and finds a whole backup whole', () async {
      final opened = (await open(await write()))!;
      var read = 0;
      final seen = <String>[];
      final check = await BackupService(target).check(
        opened,
        onFile: (entry) => seen.add(entry.label),
        onBytes: (bytes) => read += bytes,
      );
      expect(check.isSound, isTrue);
      expect(check.rows, 1);
      expect(check.files.readable, 3);
      expect(check.files.damaged, isEmpty);
      expect(check.files.missing, isEmpty);
      expect(seen, ['b3f0.jpg', 'police.pdf', 'wikipedia_de_test.zim']);
      expect(
        read,
        photoBytes.length + documentBytes.length + archiveBytes.length,
      );
      // Nothing was put anywhere.
      expect(await target.watchInventoryItems('home').first, isEmpty);
    });

    for (final (index, label) in [
      (0, 'b3f0.jpg'),
      (1, 'police.pdf'),
      (2, 'wikipedia_de_test.zim'),
    ]) {
      test('a flipped bit in $label', () async {
        final check = await checkAfter(
          (bytes) => flipped(
            bytes,
            _entries(bytes).singleWhere((e) => e.index == index).chunks.last +
                20,
          ),
        );
        expect(check.isSound, isFalse);
        expect(labels(check.files.damaged), [label]);
        expect(check.files.readable, 2);
        expect(check.files.brokenOff, isFalse);
      });
    }

    test('a file cut off in the middle, wherever that is', () async {
      final whole = await (await write()).readAsBytes();
      final entries = _entries(whole);
      for (final (length, readable, lost) in [
        // In the archive, in the document, before the first file.
        (entries[2].chunks[1] + 100, 2, ['wikipedia_de_test.zim']),
        (
          entries[1].chunks.first + 9,
          1,
          ['police.pdf', 'wikipedia_de_test.zim'],
        ),
        (
          entries[0].chunks.first - 9,
          0,
          ['b3f0.jpg', 'police.pdf', 'wikipedia_de_test.zim'],
        ),
        // All there but the mark at the very end.
        (whole.length - 1, 3, <String>[]),
      ]) {
        final check = await checkAfter(
          (bytes) => Uint8List.sublistView(bytes, 0, length),
        );
        expect(check.isSound, isFalse, reason: '$length');
        expect(check.files.brokenOff, isTrue, reason: '$length');
        expect(check.files.readable, readable, reason: '$length');
        expect(labels(check.files.damaged), lost, reason: '$length');
        expect(check.files.missing, isEmpty);
      }
    });

    test('a file that was not there at the time is no damage', () async {
      final files = candidates()
        ..[1] = BackupCandidate(
          entry: candidates()[1].entry,
          open: () async => throw const FileSystemException('unplugged'),
        );
      final check = await checkAfter((bytes) => bytes, files: files);
      expect(check.isSound, isTrue);
      expect(labels(check.files.missing), ['police.pdf']);
      expect(check.files.readable, 2);
    });

    test('a list that is gone is not an empty one', () async {
      for (final (section, has) in [
        ('files', (BackupCheck c) => c.fileListUnreadable),
        ('device', (BackupCheck c) => c.planUnreadable),
        ('household', (BackupCheck c) => c.settingsUnreadable),
      ]) {
        final check = await checkAfter((bytes) {
          // Into the sealed text of the section, which stays valid JSON.
          final at = _indexOf(bytes, utf8.encode('"$section":'));
          final data = _indexOf(
            Uint8List.sublistView(bytes, at),
            utf8.encode(r'\"data\":\"'),
          );
          final spot = at + data + 20;
          bytes[spot] = bytes[spot] == 0x41 ? 0x42 : 0x41;
          return bytes;
        });
        expect(has(check), isTrue, reason: section);
        expect(check.isSound, isFalse, reason: section);
        expect(check.rows, 1);
      }
    });

    test('a household without files, and the older formats', () async {
      final empty = await checkAfter((bytes) => bytes, files: const []);
      expect(empty.isSound, isTrue);
      expect(empty.files.readable, 0);

      final raw = await BackupService(
        source,
      ).exportHousehold('home', 'secret-123');
      final two = jsonDecode(raw) as Map<String, Object?>;
      final one = {...two, 'preppsuiteBackup': 1}..remove('household');
      for (final envelope in [two, one]) {
        final file = File('${temp.path}/alt.json')
          ..writeAsStringSync(jsonEncode(envelope));
        final check = await BackupService(target).check((await open(file))!);
        expect(check.isSound, isTrue);
        expect(check.rows, 1);
      }
    });

    test('stops when it is told to', () async {
      final opened = (await open(await write()))!;
      final cancellation = BackupCancellation();
      await expectLater(
        BackupService(target).check(
          opened,
          cancellation: cancellation,
          onFile: (entry) {
            if (entry.kind == BackupFileKind.archive) cancellation.cancel();
          },
        ),
        throwsA(isA<BackupCancelled>()),
      );
    });
  });

  group('a medium that has gone bad in one place (#552)', () {
    const labels = ['b3f0.jpg', 'police.pdf', 'wikipedia_de_test.zim'];

    /// The backup on a stick that cannot be read where [bad] says.
    Future<(OpenedBackup, _WornSource)> on(
      int Function(List<({int index, List<int> chunks, int trailer})> entries)
      bad,
    ) async {
      final bytes = await (await write()).readAsBytes();
      final stick = _WornSource(bytes);
      final backup = await BackupFile.read(stick);
      final opened = await BackupService(
        target,
      ).open(backup!, 'secret-123', householdId: 'home');
      stick.bad = bad(_entries(bytes));
      return (opened!, stick);
    }

    for (var index = 0; index < 3; index++) {
      test('costs ${labels[index]}, and the others are read', () async {
        // Each round derives the key anew, which takes its time.
        for (final trailer in [false, if (index == 1) true]) {
          int bad(List<({int index, List<int> chunks, int trailer})> entries) =>
              trailer ? entries[index].trailer : entries[index].chunks.first;
          final others = [...labels]..removeAt(index);

          final (toCheck, _) = await on(bad);
          final check = await BackupService(target).check(toCheck);
          expect(check.isSound, isFalse);
          expect(check.files.brokenOff, isFalse);
          expect(check.files.damaged.single.label, labels[index]);
          expect(check.files.readable, 2);

          final (toRestore, _) = await on(bad);
          final into = targetsInto(
            Directory('${temp.path}/ziel-$index-$trailer'),
          );
          final result = await restoreBackupFiles(
            reader: toRestore.file.reader!,
            key: toRestore.key,
            manifest: toRestore.files,
            selected: {0, 1, 2},
            targets: into.targets,
          );
          expect(result.failed, [labels[index]]);
          expect(result.restored, 2);
          expect(
            [
              for (final photo in into.photos) photo.name,
              for (final path in [...into.documents, ...into.archives])
                path.split(RegExp(r'[/\\]')).last,
            ],
            others,
          );
        }
      });
    }

    test('pulled out altogether it ends with the error', () async {
      final (opened, stick) = await on((entries) => entries[1].chunks.first);
      stick.gone = true;
      await expectLater(
        BackupService(target).check(opened),
        throwsA(isA<FileSystemException>()),
      );
    });
  });

  group('a file under a wrong number (#552)', () {
    Future<BackupCheck> checkWith(int index, int mask) async {
      final file = await write();
      final bytes = await file.readAsBytes();
      final entry = _entries(bytes)[index];
      // The number is four bytes, before the four of the first length.
      bytes[entry.chunks.first - 8] ^= mask;
      await file.writeAsBytes(bytes);
      return BackupService(target).check((await open(file))!);
    }

    test('that no file has is not taken for one left out', () async {
      final check = await checkWith(1, 0x40);
      expect(check.isSound, isFalse);
      expect(check.files.unlisted, isTrue);
      expect(check.files.damaged.single.label, 'police.pdf');
      expect(check.files.missing, isEmpty);
    });

    test('nor one that another file has', () async {
      final check = await checkWith(2, 0x03);
      expect(check.isSound, isFalse);
      expect(check.files.unlisted, isTrue);
      expect(check.files.damaged.single.label, 'wikipedia_de_test.zim');
      expect(check.files.readable, 2);
    });

    test('but one of a kind this version does not know is no damage', () async {
      final opened = (await open(await write()))!;
      final check = await checkBackupFiles(
        reader: opened.file.reader!,
        key: opened.key,
        manifest: opened.files.sublist(0, 2),
        passedOver: const {2},
      );
      expect(check.unlisted, isFalse);
      expect(check.damaged, isEmpty);
      expect(check.readable, 2);
    });
  });

  test('what was not asked for is skipped, not written', () async {
    final opened = (await open(await write()))!;
    final into = targetsInto(Directory('${temp.path}/ziel'));
    final result = await restoreBackupFiles(
      reader: opened.file.reader!,
      key: opened.key,
      manifest: opened.files,
      selected: {0},
      targets: into.targets,
    );
    expect(result.restored, 1);
    expect(into.archives, isEmpty);
    expect(into.documents, isEmpty);
  });

  test('a file of the same name and size already there is used', () async {
    final opened = (await open(await write()))!;
    final folder = Directory('${temp.path}/ziel')..createSync();
    final existing = File('${folder.path}/wikipedia_de_test.zim')
      ..writeAsBytesSync(archiveBytes);
    final modified = existing.lastModifiedSync();

    final into = targetsInto(folder);
    await restoreBackupFiles(
      reader: opened.file.reader!,
      key: opened.key,
      manifest: opened.files,
      selected: {2},
      targets: into.targets,
    );
    expect(into.archives.single, existing.path);
    expect(existing.lastModifiedSync(), modified);
  });

  test(
    'different documents with the same name and size both survive',
    () async {
      final files = [
        for (final text in ['AAAA', 'BBBB'])
          BackupCandidate(
            entry: const BackupFileEntry(
              index: 0,
              kind: BackupFileKind.document,
              label: 'plan.md',
              size: 4,
            ),
            open: () async =>
                MemoryByteRangeSource(Uint8List.fromList(utf8.encode(text))),
          ),
      ];
      final opened = (await open(await write(files: files)))!;
      final into = targetsInto(Directory('${temp.path}/ziel'));
      final result = await restoreBackupFiles(
        reader: opened.file.reader!,
        key: opened.key,
        manifest: opened.files,
        selected: {0, 1},
        targets: into.targets,
      );
      expect(result.restored, 2);
      expect(result.failed, isEmpty);
      expect(into.documents.toSet(), hasLength(2));
      expect(
        [for (final path in into.documents) File(path).readAsStringSync()],
        ['AAAA', 'BBBB'],
      );
    },
  );

  test('same-sized wrong contents are not reused', () async {
    final opened = (await open(await write()))!;
    final folder = Directory('${temp.path}/ziel')..createSync();
    final wrong = Uint8List.fromList(archiveBytes)..[0] ^= 1;
    final existing = File('${folder.path}/wikipedia_de_test.zim')
      ..writeAsBytesSync(wrong);
    final into = targetsInto(folder);
    final result = await restoreBackupFiles(
      reader: opened.file.reader!,
      key: opened.key,
      manifest: opened.files,
      selected: {2},
      targets: into.targets,
    );
    expect(result.restored, 1);
    expect(into.archives.single, isNot(existing.path));
    expect(File(into.archives.single).readAsBytesSync(), archiveBytes);
    expect(existing.readAsBytesSync(), wrong);
  });

  test(
    'an identical existing file does not bypass backup authentication',
    () async {
      final file = File('${temp.path}/authentication.backup');
      final out = await file.open(mode: FileMode.write);
      final writer = BackupWriter(
        out,
        FolderKey(Uint8List.fromList(List.filled(32, 7))),
      );
      await writer.writeHeader({});
      final bytes = Uint8List.fromList([1, 2, 3, 4]);
      await writer.writeEntry(
        0,
        MemoryByteRangeSource(bytes),
        encrypted: false,
      );
      await writer.finish();
      await out.close();
      final input = await FileByteRangeSource.open(file);
      addTearDown(input.close);
      final reader = (await BackupReader.open(input))!;
      final folder = Directory('${temp.path}/ziel')..createSync();
      File('${folder.path}/archive.zim').writeAsBytesSync(bytes);
      final into = targetsInto(folder);
      final result = await restoreBackupFiles(
        reader: reader,
        key: FolderKey(Uint8List.fromList(List.filled(32, 8))),
        manifest: [
          const BackupFileEntry(
            index: 0,
            kind: BackupFileKind.archive,
            label: 'archive.zim',
            size: 4,
          ),
        ],
        selected: {0},
        targets: into.targets,
      );
      expect(result.restored, 0);
      expect(result.failed, ['archive.zim']);
      expect(into.archives, isEmpty);
    },
  );

  // What restoring must never do is write over a file that is already
  // there and is not the one in the backup (#132).
  test(
    'a different file of the same name is kept, the restore goes beside it',
    () async {
      final opened = (await open(await write()))!;
      final folder = Directory('${temp.path}/ziel')..createSync();
      final mine = Uint8List.fromList(utf8.encode('meine eigene Datei'));
      final existing = File('${folder.path}/wikipedia_de_test.zim')
        ..writeAsBytesSync(mine);

      final into = targetsInto(folder);
      final result = await restoreBackupFiles(
        reader: opened.file.reader!,
        key: opened.key,
        manifest: opened.files,
        selected: {2},
        targets: into.targets,
      );
      expect(result.restored, 1);
      expect(existing.readAsBytesSync(), mine);
      expect(into.archives.single, '${folder.path}/wikipedia_de_test (2).zim');
      expect(File(into.archives.single).readAsBytesSync(), archiveBytes);
    },
  );

  test('a cancelled restore leaves no half file behind', () async {
    final opened = (await open(await write()))!;
    final folder = Directory('${temp.path}/ziel');
    final cancellation = BackupCancellation();
    final into = targetsInto(folder);
    await expectLater(
      restoreBackupFiles(
        reader: opened.file.reader!,
        key: opened.key,
        manifest: opened.files,
        selected: {2},
        targets: into.targets,
        cancellation: cancellation,
        // After the first chunk of the archive, which has three.
        onBytes: (entry, bytes) => cancellation.cancel(),
      ),
      throwsA(isA<BackupCancelled>()),
    );
    expect(into.archives, isEmpty);
    expect(
      folder.listSync().map((e) => e.path.split('/').last),
      isNot(contains(endsWith('.part'))),
    );
    expect(File('${folder.path}/wikipedia_de_test.zim').existsSync(), isFalse);
  });

  test(
    'a file the app cannot take into use is named, the rest come back',
    () async {
      final opened = (await open(await write()))!;
      final into = targetsInto(Directory('${temp.path}/ziel'));
      final refusing = BackupFileTargets(
        folder: into.targets.folder,
        addPhotos: into.targets.addPhotos,
        addDocument: into.targets.addDocument,
        useMap: into.targets.useMap,
        addArchive: (location, label, entry) async =>
            throw const FormatException('not a ZIM file'),
      );
      final result = await restoreBackupFiles(
        reader: opened.file.reader!,
        key: opened.key,
        manifest: opened.files,
        selected: {0, 1, 2},
        targets: refusing,
      );
      expect(result.restored, 2);
      expect(result.failed, ['wikipedia_de_test.zim']);
      expect(into.photos, hasLength(1));
      expect(into.documents, hasLength(1));
    },
  );

  test(
    'documents go into their own folder, the map is taken into use',
    () async {
      final mapBytes = Uint8List.fromList(utf8.encode('PMTiles' * 300));
      final files = [
        ...candidates(),
        BackupCandidate(
          entry: BackupFileEntry(
            index: 3,
            kind: BackupFileKind.map,
            label: 'Niedersachsen.pmtiles',
            size: mapBytes.length,
          ),
          open: () async => MemoryByteRangeSource(mapBytes),
        ),
      ];
      final opened = (await open(await write(files: files)))!;
      final folder = Directory('${temp.path}/ziel');
      final maps = <(String, String)>[];
      final into = targetsInto(folder);
      final result = await restoreBackupFiles(
        reader: opened.file.reader!,
        key: opened.key,
        manifest: opened.files,
        selected: {1, 3},
        targets: BackupFileTargets(
          folder: into.targets.folder,
          addPhotos: into.targets.addPhotos,
          addDocument: into.targets.addDocument,
          useMap: (location, label) async => maps.add((location, label)),
          addArchive: into.targets.addArchive,
        ),
      );
      expect(result.restored, 2);
      expect(
        into.documents.single,
        '${folder.path}/$restoredDocumentsFolder/police.pdf',
      );
      expect(maps.single.$2, 'Niedersachsen.pmtiles');
      expect(File(maps.single.$1).readAsBytesSync(), mapBytes);
    },
  );

  test(
    'a picture whose row it belongs to is unknown is not guessed at',
    () async {
      final files = candidates()
        ..[0] = BackupCandidate(
          entry: BackupFileEntry(
            index: 0,
            kind: BackupFileKind.photo,
            label: 'b3f0.jpg',
            size: photoBytes.length,
            meta: const {'owner': 'inventory'},
          ),
          open: () async => MemoryByteRangeSource(photoBytes),
        );
      final opened = (await open(await write(files: files)))!;
      final into = targetsInto(Directory('${temp.path}/ziel'));
      final result = await restoreBackupFiles(
        reader: opened.file.reader!,
        key: opened.key,
        manifest: opened.files,
        selected: {0},
        targets: into.targets,
      );
      expect(into.photos, isEmpty);
      expect(result.failed, ['b3f0.jpg']);
    },
  );

  test('a file that could not be read is listed as missing', () async {
    final files = candidates()
      ..[1] = BackupCandidate(
        entry: candidates()[1].entry,
        open: () async => throw const FileSystemException('unplugged'),
      );
    final file = File('${temp.path}/sicherung.preppsuite');
    final out = await file.open(mode: FileMode.write);
    final unreadable = await BackupService(source).writeBackup(
      out: out,
      householdId: 'home',
      passphrase: 'secret-123',
      files: files,
    );
    await out.close();
    expect(unreadable, ['police.pdf']);

    final opened = (await open(file))!;
    final into = targetsInto(Directory('${temp.path}/ziel'));
    final result = await restoreBackupFiles(
      reader: opened.file.reader!,
      key: opened.key,
      manifest: opened.files,
      selected: {0, 1, 2},
      targets: into.targets,
    );
    expect(result.restored, 2);
    expect(result.failed, ['police.pdf']);
  });

  test('a format 2 backup still opens through the same road', () async {
    final raw = await BackupService(
      source,
    ).exportHousehold('home', 'secret-123');
    final file = File('${temp.path}/alt.json')..writeAsStringSync(raw);
    final opened = await open(file);
    expect(opened, isNotNull);
    expect(opened!.files, isEmpty);
    expect(opened.file.reader, isNull);
    expect(await BackupService(target).restoreOpened(opened), 1);
  });

  test('a cancelled write stops between chunks', () async {
    final cancellation = BackupCancellation();
    final file = File('${temp.path}/sicherung.preppsuite');
    final out = await file.open(mode: FileMode.write);
    await expectLater(
      BackupService(source).writeBackup(
        out: out,
        householdId: 'home',
        passphrase: 'secret-123',
        files: candidates(),
        cancellation: cancellation,
        onFile: (entry) {
          if (entry.kind == BackupFileKind.archive) cancellation.cancel();
        },
      ),
      throwsA(isA<BackupCancelled>()),
    );
    await out.close();
  });

  group('a header that claims too much (#420)', () {
    test('is refused before a byte of it is read', () async {
      // The length field says one byte more than any backup may have.
      final start = BytesBuilder()
        ..add(ascii.encode('PSBACKUP'))
        ..add([backupContainerVersion, 0])
        ..add(
          (ByteData(4)..setUint32(0, backupMaxHeaderBytes + 1, Endian.little))
              .buffer
              .asUint8List(),
        );
      final source = _CountingSource(start.takeBytes());

      await expectLater(
        BackupReader.open(source),
        throwsA(isA<BackupFormatException>()),
      );
      expect(source.largestRead, lessThanOrEqualTo(14));
    });

    test('is not written either', () async {
      final file = File('${temp.path}/too-large.backup');
      final out = await file.open(mode: FileMode.write);
      addTearDown(out.close);
      final writer = BackupWriter(
        out,
        FolderKey(Uint8List.fromList(List.filled(32, 7))),
        maxHeaderBytes: 64,
      );

      await expectLater(
        writer.writeHeader({'rows': 'x' * 100}),
        throwsA(isA<BackupFormatException>()),
      );
      expect(await out.length(), 0);
    });

    test('leaves room for every household the shared folder takes', () {
      expect(backupMaxHeaderBytes, greaterThan(maxSnapshotBytes));
      expect(backupMaxHeaderBytes, lessThanOrEqualTo(128 * 1024 * 1024));
    });
  });
}

/// Where each entry of a container keeps its chunks and its trailer: the
/// offsets of their bytes, read the way the format is written down in
/// `backup_container.dart`.
List<({int index, List<int> chunks, int trailer})> _entries(Uint8List bytes) {
  final view = ByteData.sublistView(bytes);
  var offset = 'PSBACKUP'.length + 2;
  offset += 4 + view.getUint32(offset, Endian.little);
  final entries = <({int index, List<int> chunks, int trailer})>[];
  while (bytes[offset] == 0x46) {
    final index = view.getUint32(offset + 1, Endian.little);
    offset += 5;
    final chunks = <int>[];
    while (true) {
      final length = view.getUint32(offset, Endian.little);
      offset += 4;
      if (length == 0) break;
      chunks.add(offset);
      offset += length;
    }
    final trailerLength = view.getUint32(offset, Endian.little);
    offset += 4;
    entries.add((index: index, chunks: chunks, trailer: offset));
    offset += trailerLength;
  }
  return entries;
}

int _indexOf(List<int> haystack, List<int> needle) {
  outer:
  for (var i = 0; i <= haystack.length - needle.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) continue outer;
    }
    return i;
  }
  return -1;
}

/// A stick with one spot that cannot be read any more: every read that
/// touches the byte at [bad] fails the way the system says it.
class _WornSource extends MemoryByteRangeSource {
  _WornSource(super.bytes);

  int? bad;
  var gone = false;

  @override
  Future<Uint8List> read(int offset, int length) {
    final spot = bad;
    if (gone || (spot != null && offset <= spot && spot < offset + length)) {
      throw const FileSystemException(
        'read failed',
        '/Volumes/Stick/sicherung.preppsuite',
        OSError('Input/output error', 5),
      );
    }
    return super.read(offset, length);
  }
}

/// Bytes in memory that remember the largest single read asked of them.
class _CountingSource implements ByteRangeSource {
  _CountingSource(this.bytes);

  final Uint8List bytes;
  var largestRead = 0;

  @override
  Future<Uint8List> read(int offset, int length) async {
    if (length > largestRead) largestRead = length;
    if (offset >= bytes.length) return Uint8List(0);
    final end = offset + length > bytes.length ? bytes.length : offset + length;
    return Uint8List.sublistView(bytes, offset, end);
  }

  @override
  Future<void> close() async {}
}
