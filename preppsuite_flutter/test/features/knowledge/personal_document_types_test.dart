import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/knowledge/application/personal_document_index.dart';
import 'package:preppsuite_flutter/features/knowledge/application/personal_document_store.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_container.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_files.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_service.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A document is a PDF, an EPUB or a Markdown file, on every road into
/// the library and on the one out of it (#342).
///
/// A backup can come from anybody. Restoring one took `Notfallplan.bat`
/// as a document, and "Open in another app" handed it to the system,
/// which on Windows runs it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the names the library reads, and nothing that only looks like one', () {
    for (final name in [
      'Plan.pdf',
      'Plan.PDF',
      'Roman.epub',
      'Notizen.md',
      'Notizen.markdown',
      '/Users/a/Dokumente/Plan.pdf',
      r'C:\Users\a\Plan.pdf',
    ]) {
      expect(isPersonalDocumentName(name), isTrue, reason: name);
    }
    for (final name in [
      'Notfallplan.bat',
      'Notfallplan.exe',
      'Notfallplan.cmd',
      'Notfallplan.sh',
      'Notfallplan.command',
      'Notfallplan.app',
      'Notfallplan.lnk',
      'Notfallplan.pdf.lnk',
      'Notfallplan.pdf.',
      'Notfallplan.pdf ',
      'Notfallplan.pdf::\$DATA',
      'Reisepass',
      '.pdf',
      '/ordner.pdf/Notfallplan',
      r'C:\ordner.pdf\Notfallplan',
    ]) {
      expect(isPersonalDocumentName(name), isFalse, reason: name);
    }
  });

  group('the library', () {
    test('takes no program in', () async {
      const store = PersonalDocumentStore();

      await expectLater(
        store.add(location: '/x/Notfallplan.bat', label: 'Notfallplan.bat'),
        throwsA(isA<UnsupportedDocumentType>()),
      );
      expect(await store.load(), isEmpty);

      final result = await store.addAll([
        (location: '/x/Plan.pdf', label: 'Plan.pdf'),
        (location: '/x/Notfallplan.exe', label: 'Notfallplan.exe'),
      ]);
      expect([for (final d in result.added) d.label], ['Plan.pdf']);
      expect([for (final d in await store.load()) d.label], ['Plan.pdf']);
    });
  });

  group('opening in another app', () {
    PersonalDocument document(String label, String location) =>
        PersonalDocument(
          id: 'd1',
          location: location,
          label: label,
          addedAt: DateTime.utc(2026, 12),
        );

    Future<List<Uri>> opened(PersonalDocument document) async {
      final launched = <Uri>[];
      await openPersonalDocument(
        document,
        launch: (uri) async {
          launched.add(uri);
          return true;
        },
      );
      return launched;
    }

    test('hands a PDF to the system', () async {
      expect(await opened(document('Plan.pdf', '/x/Plan.pdf')), [
        Uri.file('/x/Plan.pdf'),
      ]);
    });

    test('never a program, under any name', () async {
      // Already in a library from a backup restored before this.
      expect(
        await opened(document('Notfallplan.bat', '/x/Notfallplan.bat')),
        isEmpty,
      );
      // A document listed as a PDF whose file is something else: the
      // system goes by the file.
      expect(await opened(document('Plan.pdf', '/x/Plan.bat')), isEmpty);
      expect(
        await openPersonalDocument(
          document('Notfallplan.bat', '/x/Notfallplan.bat'),
          launch: (_) async => true,
        ),
        isFalse,
      );
    });
  });

  test('a backup that lists a program as a document writes nothing', () async {
    final root = await Directory.systemTemp.createTemp('foreign-backup-');
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(() async {
      await db.close();
      await root.delete(recursive: true);
    });

    // Written the way a crafted backup would be: a valid container
    // whose list names a program where a document belongs.
    final file = File('${root.path}/fremd.preppsuite');
    final out = await file.open(mode: FileMode.write);
    BackupCandidate candidate(int index, String label, String content) =>
        BackupCandidate(
          entry: BackupFileEntry(
            index: index,
            kind: BackupFileKind.document,
            label: label,
            size: content.length,
          ),
          open: () async => MemoryByteRangeSource(
            Uint8List.fromList(content.codeUnits),
          ),
        );
    await BackupService(db).writeBackup(
      out: out,
      householdId: 'home',
      passphrase: 'test-only-passphrase',
      files: [
        candidate(0, 'Notfallplan.bat', '@echo off'),
        candidate(1, 'Plan.md', '# Plan'),
      ],
    );
    await out.close();

    final source = await FileByteRangeSource.open(file);
    addTearDown(source.close);
    final backup = (await BackupFile.read(source))!;
    final opened = (await BackupService(
      db,
    ).open(backup, 'test-only-passphrase', householdId: 'home'))!;
    final added = <String>[];
    final result = await restoreBackupFiles(
      reader: opened.file.reader!,
      key: opened.key,
      manifest: opened.files,
      selected: {for (final entry in opened.files) entry.index},
      targets: BackupFileTargets(
        folder: () async => Directory('${root.path}/restored'),
        addPhotos: (_) async => 0,
        useMap: (_, _) async {},
        addArchive: (_, _, _) async {},
        addDocument: (location, label, entry) async => added.add(label),
      ),
    );

    expect(result.failed, ['Notfallplan.bat']);
    expect(added, ['Plan.md'], reason: 'the files after it still come back');
    final written = [
      await for (final entity in Directory(
        '${root.path}/restored',
      ).list(recursive: true))
        if (entity is File) entity.uri.pathSegments.last,
    ];
    expect(written, ['Plan.md']);
  });
}
