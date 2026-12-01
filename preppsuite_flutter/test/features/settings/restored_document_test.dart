import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/knowledge/application/personal_document_store.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_files.dart';
import 'package:preppsuite_flutter/features/settings/application/restored_documents.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What a restored document does to the library (#315).
///
/// The restore made way for every document of the same name whose
/// location differed from the restored one. Under macOS that is every
/// time -- each remembered file gets a new bookmark, the same file
/// included -- and the dates set since the backup and the recognised text
/// went with it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const store = PersonalDocumentStore();

  /// The backup's view of the document: older dates, and indexed.
  const fromBackup = BackupFileEntry(
    index: 0,
    kind: BackupFileKind.document,
    label: 'Ausweis.pdf',
    meta: {
      'indexed': true,
      'documentDeadline': {
        'validUntil': '2028-03-01',
        'remindOn': '2028-01-01',
        'reviewedOn': '2025-05-05',
        'originalLocation': 'Ordner im Keller',
      },
    },
  );

  /// The document as this device has it now: dates moved on since the
  /// backup, and its text recognised from the page images.
  Future<PersonalDocument> heldAt(String location, {bool dated = true}) async {
    final document = (await store.add(
      location: location,
      label: 'Ausweis.pdf',
    )).single;
    if (dated) {
      await store.updateDeadline(
        document.id,
        validUntil: DateTime(2036, 3, 1),
        remindOn: DateTime(2035, 12, 1),
        reviewedOn: DateTime(2026, 11, 20),
        originalLocation: 'Schublade im Flur',
      );
    }
    await store.updateIndex(
      document.id,
      status: 'ready',
      characters: 812,
      fingerprint: 'f1:1:1:x',
      recognized: true,
    );
    return (await store.load()).single;
  }

  final indexed = <String>[];
  final forgotten = <String>[];
  setUp(() {
    indexed.clear();
    forgotten.clear();
  });

  Future<void> restore(
    String location, {
    required Set<String> readable,
    BackupFileEntry entry = fromBackup,
  }) => takeRestoredDocument(
    location,
    entry.label,
    entry,
    opens: (location) async => readable.contains(location),
    forget: (document) async {
      forgotten.add(document.id);
      await store.remove(document.id);
    },
    index: (document) async => indexed.add(document.id),
  );

  test(
    'the same file under a new bookmark keeps its dates and its text',
    () async {
      final held = await heldAt('bookmark://alt');

      // The restore found the file where it was, and remembering it gave a
      // new bookmark for the same file.
      await restore('bookmark://neu', readable: {'bookmark://alt'});

      final after = (await store.load()).single;
      expect(after.id, held.id);
      expect(after.location, 'bookmark://alt');
      expect(after.validUntil, DateTime(2036, 3, 1));
      expect(after.remindOn, DateTime(2035, 12, 1));
      expect(after.reviewedOn, DateTime(2026, 11, 20));
      expect(after.originalLocation, 'Schublade im Flur');
      expect(after.indexStatus, 'ready');
      expect(after.indexedCharacters, 812);
      expect(after.recognized, isTrue);
      expect(indexed, isEmpty);
      expect(forgotten, isEmpty);
    },
  );

  test('a document that opens elsewhere gets no second entry with the '
      "backup's older dates", () async {
    final held = await heldAt('/Dokumente/Ausweis.pdf');

    await restore(
      '/Downloads/PreppSuite-Dokumente/Ausweis.pdf',
      readable: {'/Dokumente/Ausweis.pdf'},
    );

    final after = await store.load();
    expect(after, hasLength(1), reason: 'its reminders would ring for 2028');
    expect(after.single.id, held.id);
    expect(after.single.validUntil, DateTime(2036, 3, 1));
  });

  test('one that does not open is pointed at the restored file and keeps '
      'everything else', () async {
    final held = await heldAt('bookmark://abgelaufen');

    await restore('bookmark://neu', readable: {'bookmark://neu'});

    final after = (await store.load()).single;
    expect(after.id, held.id);
    expect(after.location, 'bookmark://neu');
    expect(after.validUntil, DateTime(2036, 3, 1));
    expect(after.indexStatus, 'ready');
    expect(after.recognized, isTrue);
    expect(indexed, isEmpty, reason: 'its index is still the one it had');
  });

  test('more broken copies of it go', () async {
    final first = await heldAt('bookmark://weg-1');
    await store.add(location: 'bookmark://weg-2', label: 'Ausweis.pdf');

    await restore('bookmark://neu', readable: {'bookmark://neu'});

    final after = await store.load();
    expect([for (final d in after) d.id], [first.id]);
    expect(after.single.location, 'bookmark://neu');
    expect(forgotten, hasLength(1));
  });

  test("one held without dates takes the backup's", () async {
    await heldAt('/Dokumente/Ausweis.pdf', dated: false);

    await restore(
      '/Dokumente/Ausweis.pdf',
      readable: {'/Dokumente/Ausweis.pdf'},
    );

    final after = (await store.load()).single;
    expect(after.validUntil, DateTime(2028, 3, 1));
    expect(after.originalLocation, 'Ordner im Keller');
  });

  test(
    "none held: added with the backup's dates and indexed as it was",
    () async {
      await restore(
        '/Downloads/PreppSuite-Dokumente/Ausweis.pdf',
        readable: {},
      );

      final after = (await store.load()).single;
      expect(after.location, '/Downloads/PreppSuite-Dokumente/Ausweis.pdf');
      expect(after.validUntil, DateTime(2028, 3, 1));
      expect(after.remindOn, DateTime(2028, 1, 1));
      expect(indexed, [after.id]);
    },
  );
}
