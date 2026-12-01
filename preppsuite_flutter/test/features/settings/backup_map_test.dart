import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/maps/application/map_area_download.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_store.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_container.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_files.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_service.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../maps/pmtiles_fixture.dart';

/// The offline map in a backup (#342).
///
/// A map the app built is the country coarse and the chosen place at full
/// detail. It lay readable in every backup, and the box in its header
/// says to a few hundred metres where the household lives.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  late Directory temp;
  late AppDatabase db;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('backup-map-');
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
    await temp.delete(recursive: true);
  });

  /// A map around Braunschweig, made by [maker].
  Future<Uint8List> mapBy(String? maker) async {
    final bytes = buildArchive(
      tiles: {(14, 8619, 5383): 'Hauptstrasse 4'},
      bounds: (10.50, 52.24, 10.56, 52.29),
      metadata: {'name': ?maker, 'vector_layers': const []},
    );
    final file = File('${temp.path}/karte.pmtiles')..writeAsBytesSync(bytes);
    await const OfflineMapStore().save(
      location: file.path,
      label: 'karte.pmtiles',
    );
    return bytes;
  }

  Future<File> write(List<BackupCandidate> files) async {
    final file = File('${temp.path}/sicherung.preppsuite');
    final out = await file.open(mode: FileMode.write);
    await BackupService(db).writeBackup(
      out: out,
      householdId: 'home',
      passphrase: 'test-only-passphrase',
      files: files,
    );
    await out.close();
    return file;
  }

  /// Restores every file of [backup] into a folder of its own and answers
  /// the bytes of the map that came back.
  Future<Uint8List?> restoredMap(File backup) async {
    final source = await FileByteRangeSource.open(backup);
    addTearDown(source.close);
    final file = (await BackupFile.read(source))!;
    final opened = (await BackupService(
      db,
    ).open(file, 'test-only-passphrase', householdId: 'home'))!;
    String? map;
    final result = await restoreBackupFiles(
      reader: opened.file.reader!,
      key: opened.key,
      manifest: opened.files,
      selected: {for (final entry in opened.files) entry.index},
      targets: BackupFileTargets(
        folder: () async => Directory('${temp.path}/zurueck'),
        addPhotos: (_) async => 0,
        addDocument: (_, _, _) async {},
        useMap: (location, _) async => map = location,
        addArchive: (_, _, _) async {},
      ),
    );
    expect(result.failed, isEmpty);
    return map == null ? null : File(map!).readAsBytes();
  }

  bool holds(List<int> haystack, List<int> needle) {
    outer:
    for (var i = 0; i + needle.length <= haystack.length; i++) {
      for (var j = 0; j < needle.length; j++) {
        if (haystack[i + j] != needle[j]) continue outer;
      }
      return true;
    }
    return false;
  }

  test('a map the app built is sealed in the backup and comes back', () async {
    final map = await mapBy(builtMapName);
    final files = await collectBackupFiles(db, householdId: 'home');
    expect(files.single.entry.kind, BackupFileKind.map);
    expect(files.single.entry.encrypted, isTrue);

    final backup = await write(files);

    // The header holds the box around the place; not a byte of it, nor
    // of the rest of the archive, may stand in the file as it was.
    final written = await backup.readAsBytes();
    expect(holds(written, map.sublist(0, 127)), isFalse);
    expect(holds(written, map.sublist(map.length - 64)), isFalse);
    expect(await restoredMap(backup), map);
  });

  test('so is one that names no maker, or cannot be read', () async {
    await mapBy(null);
    expect(
      (await collectBackupFiles(
        db,
        householdId: 'home',
      )).single.entry.encrypted,
      isTrue,
    );
    expect(
      await mapIsPrivate(() async => throw const FileSystemException('weg')),
      isTrue,
    );
  });

  test(
    'an extract anybody can download stays plain, like the archives',
    () async {
      final map = await mapBy('OpenMapTiles');
      final files = await collectBackupFiles(db, householdId: 'home');
      expect(files.single.entry.encrypted, isFalse);

      final backup = await write(files);

      expect(holds(await backup.readAsBytes(), map.sublist(0, 127)), isTrue);
      expect(await restoredMap(backup), map);
    },
  );

  test(
    'the map of a backup written before comes back as it was written',
    () async {
      // Up to 3.0.3 a map went in plain and its entry said nothing about
      // it: an entry without the word is read as plain.
      final map = await mapBy(builtMapName);
      const before = BackupFileEntry(
        index: 0,
        kind: BackupFileKind.map,
        label: 'karte.pmtiles',
      );
      expect(before.toJson(), isNot(contains('encrypted')));
      final backup = await write([
        BackupCandidate(
          entry: before,
          open: () async => MemoryByteRangeSource(map),
        ),
      ]);

      expect(holds(await backup.readAsBytes(), map.sublist(0, 127)), isTrue);
      expect(await restoredMap(backup), map);
    },
  );

  test('the list says which map is sealed, and only a map can be unsealed', () {
    const sealed = BackupFileEntry(
      index: 3,
      kind: BackupFileKind.map,
      label: 'karte.pmtiles',
      encrypted: true,
    );
    expect(BackupFileEntry.fromJson(sealed.toJson())!.encrypted, isTrue);
    expect(sealed.withIndex(4).encrypted, isTrue);

    // Photos and documents are sealed whatever the list says.
    final document = BackupFileEntry.fromJson({
      'index': 0,
      'kind': 'document',
      'label': 'police.pdf',
      'encrypted': false,
    })!;
    expect(document.encrypted, isTrue);
  });
}
