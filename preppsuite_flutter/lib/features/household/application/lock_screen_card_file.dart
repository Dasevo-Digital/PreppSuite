import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../core/throwaway_folder.dart';

/// The folder the lock-screen card is written to for the share sheet.
///
/// A folder of its own, so whatever is in it can go in one step: the card
/// names a blood group, allergies and medication, and it is written
/// without the encryption the rest of the household's files get. A share
/// that is cut off leaves it there, so it is on the disk of a carried copy
/// (#539) and never where other accounts can read it (#540).
Directory _folderIn(Directory parent) =>
    Directory(p.join(parent.path, 'lock-screen-card'));

/// Where the card named [baseName] is written before it is shared.
Future<File> lockScreenCardFile(String baseName) async {
  final folder = _folderIn(await throwawayDirectory());
  await folder.create(recursive: true);
  return File(p.join(folder.path, '$baseName.png'));
}

/// Removes every copy of the card from the temporary folder (#293).
///
/// The comment that came with it said the copy lived for the seconds the
/// share sheet takes. Nothing deleted it: it stayed, unencrypted, until
/// the system happened to clear the folder, and outlived "delete the
/// household and local data". Called once the share sheet is done and by
/// that reset. Also takes the file earlier versions left loose in the
/// folder itself.
Future<void> deleteLockScreenCardFiles() async {
  await _deleteIn(throwawayDirectory);
  await deleteLockScreenCardsInTemporaryFolder();
}

/// Removes a card that a version up to 3.3.0 left in the system's
/// temporary folder, where that is no longer the folder in use.
Future<void> deleteLockScreenCardsInTemporaryFolder() =>
    _deleteIn(formerThrowawayDirectory);

Future<void> _deleteIn(Future<Directory?> Function() parent) async {
  try {
    final parentFolder = await parent();
    if (parentFolder == null) return;
    final folder = _folderIn(parentFolder);
    if (await folder.exists()) await folder.delete(recursive: true);
    final legacy = File(
      p.join(folder.parent.path, 'notfallkarte-sperrbildschirm.png'),
    );
    if (await legacy.exists()) await legacy.delete();
  } on Object {
    // No temporary folder, as in a test; or one already gone.
  }
}
