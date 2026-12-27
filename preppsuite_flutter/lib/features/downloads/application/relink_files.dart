import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/platform_storage.dart';
import '../../../core/portable_data.dart';
import '../../knowledge/application/personal_document_store.dart';
import '../../knowledge/application/zim_store.dart';
import '../../maps/application/map_archive_access.dart';
import '../../maps/application/offline_map_store.dart';
import 'download_folder.dart';

/// Finds the map, the knowledge archives and the household's documents
/// again after an update has cut the app off from them (#120).
///
/// The files did not move. What breaks is the way the app remembered
/// them, and it breaks differently per platform:
///
/// * **iOS** keeps the app's own folder at a path with a container id in
///   it, and that id can change with an update. A download remembered by
///   its full path then points into a folder that no longer exists, while
///   the same file sits in the new one.
/// * **macOS** remembers a picked file by a security-scoped bookmark, and
///   the sandbox ties that to the signature of the app that made it. A
///   build signed ad hoc has a new signature every time, so a bookmark
///   from the last version may not open in this one.
///
/// In both cases the file is usually still in a folder the app *can* reach:
/// the download folder, or the data folder the household lives in. So at
/// start-up every remembered file is tried, and one that does not open is
/// looked for there -- by its name, and for an archive by its exact size
/// -- and remembered anew. The archive keeps its id and with it its
/// search index. What is not found is left exactly as it was: a disk that
/// is not plugged in is not a reason to forget anything. Where macOS says
/// that it is only the disk that is missing, nothing is even looked for
/// (#523): the one map file in the download folder may be another region's.
class FileRelinker {
  FileRelinker({
    Future<List<Directory>> Function()? folders,
    Future<bool> Function(String location)? opens,
    Future<String> Function(String path, String label)? remember,
  }) : _folders = folders ?? _reachableFolders,
       _opens = opens ?? locationOpens,
       _remember = remember ?? _rememberPath;

  final Future<List<Directory>> Function() _folders;
  final Future<bool> Function(String location) _opens;
  final Future<String> Function(String path, String label) _remember;

  /// How deep below each folder files are looked for. The download folder
  /// holds its archives at the top and documents one level down; anything
  /// deeper is somebody's own filing and not the app's to search.
  static const searchDepth = 2;

  /// Relinks what it can and answers how many files it found again.
  ///
  /// Once [stopped] says so, nothing more is written (#408). The start
  /// does not wait past its budget, and from then on the app reads and
  /// writes these stores itself: a run that went on would write the map
  /// and the library as they were when it began over whatever had
  /// changed since -- another map chosen, an archive added or removed.
  /// What it has not done, the next start does.
  Future<int> run({bool Function()? stopped}) async {
    bool timeUp() => stopped?.call() ?? false;
    List<_Candidate>? index;
    Future<List<_Candidate>> candidates() async =>
        index ??= await _index(await _folders());

    var found = 0;

    final map = await const OfflineMapStore().archive();
    if (map != null && !await _opens(map.location)) {
      final all = await candidates();
      // A map downloaded in the app is labelled with the place it covers,
      // "Niedersachsen", and only its old path knows the file's name.
      // Failing both, the one map file there is, if there is just one.
      final match =
          _byName(all, map.label) ??
          _byName(all, _fileNameIn(map.location)) ??
          _onlyOne(all, '.pmtiles');
      if (match != null) {
        final location = await _remember(match.path, map.label);
        if (timeUp()) return found;
        await const OfflineMapStore().save(
          location: location,
          label: map.label,
        );
        found++;
      }
    }
    if (timeUp()) return found;

    final library = await const ZimStore().library();
    var relinked = 0;
    final archives = <StoredArchive>[];
    for (final archive in library.archives) {
      if (timeUp()) return found;
      if (await _opens(archive.location)) {
        archives.add(archive);
        continue;
      }
      final all = await candidates();
      final match =
          _byName(all, archive.label) ??
          _byName(all, _fileNameIn(archive.location)) ??
          _bySize(all, archive.sizeBytes, extension: '.zim');
      if (match == null) {
        archives.add(archive);
        continue;
      }
      archives.add(
        archive.relocated(await _remember(match.path, archive.label)),
      );
      relinked++;
    }
    if (timeUp()) return found;
    if (relinked > 0) {
      await const ZimStore().save(archives, selectedId: library.selectedId);
      found += relinked;
    }

    const documents = PersonalDocumentStore();
    for (final document in await documents.load()) {
      if (timeUp()) return found;
      if (await _opens(document.location)) continue;
      final all = await candidates();
      final match =
          _byName(all, document.label) ??
          _byName(all, _fileNameIn(document.location));
      if (match == null) continue;
      final location = await _remember(match.path, document.label);
      if (timeUp()) return found;
      await documents.relocate(document.id, location);
      found++;
    }
    return found;
  }

  /// Every file below [folders], to [searchDepth], with its size.
  static Future<List<_Candidate>> _index(List<Directory> folders) async {
    final found = <_Candidate>[];
    final seen = <String>{};
    Future<void> walk(Directory folder, int depth) async {
      if (found.length > 20000) return;
      try {
        await for (final entry in folder.list(followLinks: false)) {
          final name = p.basename(entry.path);
          if (name.startsWith('.') || name.endsWith('.part')) continue;
          if (entry is File) {
            if (!seen.add(entry.path)) continue;
            try {
              found.add(_Candidate(entry.path, await entry.length()));
            } on FileSystemException {
              continue;
            }
          } else if (entry is Directory && depth < searchDepth) {
            await walk(entry, depth + 1);
          }
        }
      } on FileSystemException {
        // A folder the app may not read. Nothing to find there.
      }
    }

    for (final folder in folders) {
      await walk(folder, 0);
    }
    return found;
  }

  static _Candidate? _byName(List<_Candidate> candidates, String? label) {
    if (label == null || label.isEmpty) return null;
    for (final candidate in candidates) {
      if (p.basename(candidate.path) == label) return candidate;
    }
    return null;
  }

  /// The file name a stored path ends in. A handle -- a bookmark, an
  /// Android document -- has none to give.
  static String? _fileNameIn(String location) =>
      isNativeStorageHandle(location) ? null : p.basename(location);

  /// The single file with [extension], or null when there are none or
  /// several.
  static _Candidate? _onlyOne(List<_Candidate> candidates, String extension) {
    final matches = [
      for (final candidate in candidates)
        if (candidate.path.toLowerCase().endsWith(extension)) candidate,
    ];
    return matches.length == 1 ? matches.single : null;
  }

  /// An archive whose label is its title rather than its file name -- the
  /// Gutenberg library is called "Projekt Gutenberg-Bibliothek" -- is
  /// found by its size. Archives are gigabytes and their sizes do not
  /// repeat; two candidates of the same size are not guessed between.
  static _Candidate? _bySize(
    List<_Candidate> candidates,
    int? size, {
    required String extension,
  }) {
    if (size == null) return null;
    final matches = [
      for (final candidate in candidates)
        if (candidate.size == size &&
            candidate.path.toLowerCase().endsWith(extension))
          candidate,
    ];
    return matches.length == 1 ? matches.single : null;
  }
}

class _Candidate {
  const _Candidate(this.path, this.size);

  final String path;
  final int size;
}

/// The folders the app can reach without asking: where downloads go, and
/// the data folder where there is one. On macOS asking for the download
/// folder is also what opens its security scope.
Future<List<Directory>> _reachableFolders() async {
  final folders = <Directory>[];
  try {
    folders.add(await const DownloadFolder().current());
  } on Object {
    // No download folder to be had.
  }
  final portable = portableSupportDirectory;
  if (portable != null) folders.add(portable);
  return folders;
}

@visibleForTesting
Future<bool> locationOpens(String location) async {
  try {
    final source = await openMapArchive(location);
    try {
      return (await source.read(0, 1)).isNotEmpty;
    } finally {
      await source.close();
    }
  } on StorageAwayException {
    // Its drive is not connected. The way to it is still the right one.
    return true;
  } on Object {
    return false;
  }
}

/// A handle that survives the next start where the platform has them,
/// and the path where it does not.
Future<String> _rememberPath(String path, String label) async =>
    (await rememberStoragePath(path, label: label))?.value ?? path;

const _relinkedVersionKey = 'relinkLastVersion';

/// How long the first picture waits for the relinker.
///
/// Ten seconds right after an update, which is when it finds something.
/// Any other start has little to find and pays the most for it: with a
/// disk unplugged every one of them searched the folders for what is on
/// that disk (#302). It still runs, because an update is not the only way
/// a path goes stale: a phone restored from a backup comes back in a new
/// container with the same version.
Duration relinkBudget({String? lastVersion, String? version}) =>
    version != null && version == lastVersion
    ? const Duration(seconds: 2)
    : const Duration(seconds: 10);

/// Runs the relinker at start-up, bounded: a slow network volume must
/// not keep the app from opening. Whatever it did not finish, the next
/// start does.
///
/// `timeout` only stops the waiting, not the run: it went on behind the
/// start, and once it found something it wrote the map and the library as
/// they were when it began, over whatever the app had done meanwhile
/// (#408). So the run is told when its time is up and writes nothing
/// after that.
Future<void> relinkMovedFiles() async {
  SharedPreferences? preferences;
  String? version;
  try {
    preferences = await SharedPreferences.getInstance();
    version = (await PackageInfo.fromPlatform()).version;
  } on Object {
    // Then this start counts as an update: a longer wait, nothing skipped.
  }
  final budget = relinkBudget(
    lastVersion: preferences?.getString(_relinkedVersionKey),
    version: version,
  );
  // Set before the wait below gives up: both timers run as long, and the
  // one made first fires first.
  var timeUp = false;
  final deadline = Timer(budget, () => timeUp = true);
  try {
    final found = await FileRelinker()
        .run(stopped: () => timeUp)
        .timeout(budget);
    // Only after a run that finished, or the next start would be the short
    // one with the work of this update still open.
    if (version != null) {
      await preferences?.setString(_relinkedVersionKey, version);
    }
    if (found > 0) debugPrint('relinked $found file(s)');
  } on Object {
    // Never a reason not to start.
  } finally {
    deadline.cancel();
  }
}
