import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/portable_data.dart';
import '../../../core/throwaway_folder.dart';

/// The folder the lock-screen card is written to for the share sheet.
///
/// A folder of its own, so whatever is in it can go in one step: the card
/// names a blood group, allergies and medication, and it is written
/// without the encryption the rest of the household's files get. For a
/// carried copy it is on the carried disk (#539): a share that is cut off
/// leaves nothing about anybody's health on the computer.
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
  await deleteLockScreenCardsLeftOnComputer();
}

/// Removes a card that a carried copy up to 3.3.0 left in the temporary
/// folder of the computer it runs on (#539). Nothing in an installation.
Future<void> deleteLockScreenCardsLeftOnComputer() async {
  if (portableSupportDirectory != null) await _deleteIn(getTemporaryDirectory);
}

Future<void> _deleteIn(Future<Directory> Function() parent) async {
  try {
    final folder = _folderIn(await parent());
    if (await folder.exists()) await folder.delete(recursive: true);
    final legacy = File(
      p.join(folder.parent.path, 'notfallkarte-sperrbildschirm.png'),
    );
    if (await legacy.exists()) await legacy.delete();
  } on Object {
    // No temporary folder, as in a test; or one already gone.
  }
}
