import '../../downloads/application/kept_files.dart';
import '../../knowledge/application/personal_document_store.dart';
import 'backup_files.dart';

/// Takes a document a backup has just written to [location] into the
/// library (#315).
///
/// A backup names a document by what it is called, as `presentBackupFiles`
/// does when it asks what this device already has. So a document of the
/// same name that this device holds is the same document, and what this
/// device holds of it -- its dates, its place in the library, the text an
/// index or a recognition read out of it -- is newer than the backup.
///
/// * **It opens:** it stays as it is. The restore wrote its file all the
///   same, because it was asked to, but the library does not get a second
///   entry of that name with the backup's older dates, whose reminders
///   would ring for a deadline long since moved. Until #315 the entry
///   made way whenever its location differed from the restored one, and
///   under macOS that is every time: each remembered file gets a new
///   bookmark, the same file included. Newer dates and the recognised
///   text were gone.
/// * **It does not open:** it is pointed at the restored file, keeping
///   everything else about it, the index included. That is the case the
///   restore exists for -- a grant that did not survive a new app
///   identity, a disk that is gone. More such entries of the same name
///   are broken copies and go.
/// * **There is none:** the restored file is added with the backup's
///   dates, and indexed where it was indexed before.
///
/// Either way a date the backup knows only goes onto an entry that has
/// none at all, the same rule as the settings (#257). [opens] asks whether
/// a location can be read, [forget] takes an entry and its index away,
/// [index] builds the index of an entry.
Future<void> takeRestoredDocument(
  String location,
  String label,
  BackupFileEntry entry, {
  required Future<bool> Function(String location) opens,
  required Future<void> Function(PersonalDocument document) forget,
  required Future<void> Function(PersonalDocument document) index,
  PersonalDocumentStore store = const PersonalDocumentStore(),
}) async {
  PersonalDocument? held;
  final unreadable = <PersonalDocument>[];
  for (final document in await store.load()) {
    if (document.label != label) continue;
    if (document.location == location || await opens(document.location)) {
      held ??= document;
    } else {
      unreadable.add(document);
    }
  }
  final deadline = entry.meta['documentDeadline'];
  final indexed = entry.meta['indexed'] == true;

  if (held != null) {
    if (!_hasDeadline(held)) await store.restoreDeadline(held, deadline);
    // Not taken in, so a grant Android keeps for it goes back (#410).
    if (held.location != location) await releaseUnkeptFiles([location]);
    return;
  }

  if (unreadable.isNotEmpty) {
    final kept = unreadable.first;
    for (final broken in unreadable.skip(1)) {
      await forget(broken);
    }
    await store.relocate(kept.id, location);
    final moved = (await store.load()).firstWhere((d) => d.id == kept.id);
    if (!_hasDeadline(moved)) await store.restoreDeadline(moved, deadline);
    if (indexed && !moved.isSearchable) await index(moved);
    return;
  }

  final documents = await store.add(location: location, label: label);
  final document = documents.firstWhere((d) => d.location == location);
  await store.restoreDeadline(document, deadline);
  // Indexed again where it was indexed before, so a search finds it as it
  // did. The index itself is not in the backup: it is derived from the
  // file and sealed with this device's key.
  if (indexed) await index(document);
}

bool _hasDeadline(PersonalDocument document) =>
    document.validUntil != null ||
    document.remindOn != null ||
    document.reviewedOn != null ||
    document.originalLocation.isNotEmpty;
