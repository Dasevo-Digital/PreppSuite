import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'portable_data.dart';
import 'throwaway_folder.dart';

/// Files the app writes only to hand them on: a backup for the share
/// sheet, the meeting points as GPX or KML, a shopping list (#325).
///
/// Each of these used to be written loose into the temporary folder and
/// never removed again. "For the seconds it takes another app to pick it
/// up" said the comments, and nothing came back for it: a backup the size
/// of the household's archives a day, the meeting points in the clear
/// beside a database that is otherwise encrypted, and none of it touched by
/// "delete household". On Linux that folder is `/tmp`, the one every user
/// of the computer shares.
///
/// So they go into a folder of their own in the app's cache, which is
/// per user everywhere, and whatever is in it goes at the next start and
/// with the household. Not right after the share sheet closes: the app
/// that took the file may still be reading it, and a backup can take
/// minutes to copy.
///
/// A carried copy keeps the folder on its disk (#539): "the next start" on
/// somebody else's computer may never come.
class ShareStaging {
  const ShareStaging();

  /// Where the folder lives, for a test to point elsewhere.
  @visibleForTesting
  static Future<Directory> Function() cacheFolder = throwawayCacheDirectory;

  /// The app's cache on this computer, where a carried copy put these
  /// files up to 3.3.0, for a test to point elsewhere.
  @visibleForTesting
  static Future<Directory> Function() computerCacheFolder =
      getApplicationCacheDirectory;

  /// The system's temporary folder, where earlier versions put these
  /// files, for a test to point elsewhere.
  @visibleForTesting
  static Future<Directory> Function() temporaryFolder = getTemporaryDirectory;

  static const _folderName = 'share';

  /// Left alone by [sweep] for this long: a share another window has
  /// under way, or one the receiving app is still reading.
  static const keepFor = Duration(hours: 1);

  Future<Directory> folder() async =>
      Directory(p.join((await cacheFolder()).path, _folderName));

  /// A place for [name], in a folder that exists.
  Future<File> file(String name) async {
    final directory = await folder();
    await directory.create(recursive: true);
    await sweep();
    return File(p.join(directory.path, name));
  }

  /// Removes what earlier handovers left behind, older than [keepFor], and
  /// the files earlier versions left loose in the temporary folder.
  Future<void> sweep({DateTime? now}) async {
    final cutoff = (now ?? DateTime.now()).subtract(keepFor);
    try {
      await _deleteIn(await folder(), before: cutoff);
    } on Object {
      // No cache folder, as in a test.
    }
    await _deleteLeftOnComputer(before: cutoff);
    await _deleteLegacy(before: cutoff);
  }

  /// Removes everything, whatever its age. For a household that is
  /// deleted: the meeting points and its backups must not outlive it.
  ///
  /// Also what the share plugin copied on Android: it hands every file on
  /// from a copy in a cache folder of its own and only clears that at the
  /// next share.
  Future<void> clear() async {
    try {
      final directory = await folder();
      if (await directory.exists()) await directory.delete(recursive: true);
    } on Object {
      // No cache folder, as in a test; or one already gone.
    }
    await _deleteLeftOnComputer();
    await _deleteLegacy();
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final plugin = Directory(
          p.join((await temporaryFolder()).path, 'share_plus'),
        );
        if (await plugin.exists()) await plugin.delete(recursive: true);
      } on Object {
        // Next time.
      }
    }
  }

  /// What a carried copy up to 3.3.0 left in the cache of the computer it
  /// runs on (#539). An installation has nothing there but its [folder].
  static Future<void> _deleteLeftOnComputer({DateTime? before}) async {
    if (portableSupportDirectory == null) return;
    try {
      await _deleteIn(
        Directory(p.join((await computerCacheFolder()).path, _folderName)),
        before: before,
      );
    } on Object {
      // No cache folder, as in a test.
    }
  }

  static Future<void> _deleteIn(Directory directory, {DateTime? before}) async {
    try {
      if (!await directory.exists()) return;
      await for (final entry in directory.list(followLinks: false)) {
        await _deleteIfOlder(entry, before);
      }
    } on Object {
      // No cache folder, as in a test; or one that went meanwhile.
    }
  }

  /// What 3.0.9 and earlier wrote into the temporary folder itself.
  static final _legacy = RegExp(
    r'^preppsuite-(orte\.(gpx|kml)'
    r'|backup-\d{4}-\d{2}-\d{2}\.preppsuite'
    r'|einkaufsliste-\d{4}-\d{2}-\d{2}\.json)$',
  );

  static Future<void> _deleteLegacy({DateTime? before}) async {
    try {
      final directory = await temporaryFolder();
      if (!await directory.exists()) return;
      await for (final entry in directory.list(followLinks: false)) {
        if (entry is! File || !_legacy.hasMatch(p.basename(entry.path))) {
          continue;
        }
        await _deleteIfOlder(entry, before);
      }
    } on Object {
      // No temporary folder, as in a test.
    }
  }

  static Future<void> _deleteIfOlder(
    FileSystemEntity entry,
    DateTime? before,
  ) async {
    try {
      if (before != null) {
        final modified = (await entry.stat()).modified;
        if (!modified.isBefore(before)) return;
      }
      await entry.delete(recursive: true);
    } on FileSystemException {
      // Somebody else's file in a shared folder, or one in use: next time.
    }
  }
}

/// Removes the copy a photo picker made of [path] once the app has read it
/// (#325).
///
/// On iOS and Android the picker hands over a copy in the app's temporary
/// or cache folder, in the clear, and leaves it there: the household's own
/// copy is sealed, this one was not. On the desktops the path is the
/// person's own file, which must stay -- so nothing is removed there, and
/// on the phones only a file inside one of the app's own throwaway
/// folders.
Future<void> deletePickerCopy(String path) async {
  if (kIsWeb || !(Platform.isIOS || Platform.isAndroid)) return;
  try {
    final file = File(path);
    final throwaway = <String>[
      // iOS: the picker writes to `tmp`, which `getTemporaryDirectory`
      // is not there (that one is `Library/Caches`).
      Directory.systemTemp.path,
      (await ShareStaging.temporaryFolder()).path,
      (await ShareStaging.cacheFolder()).path,
    ];
    final inside = throwaway.any(
      (folder) => p.isWithin(p.canonicalize(folder), p.canonicalize(path)),
    );
    if (inside && await file.exists()) await file.delete();
  } on Object {
    // Left for the system to clear.
  }
}
