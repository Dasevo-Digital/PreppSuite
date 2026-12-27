import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'portable_data.dart';

/// Where a carried copy keeps what it can lose at any time: a folder
/// beside its databases, on the disk that is taken away again.
const portableThrowawayFolderName = 'zwischenspeicher';

/// The folder for what the app can lose at any time and may leave behind:
/// the system's temporary one, and for a carried copy one of its own
/// (#539).
///
/// The computer a stick is put into is often somebody else's. Until 3.3.0
/// the tiles of every map looked at stayed in its temporary folder, named
/// by their coordinates, and nothing came back for them.
///
/// Whatever says something about the household belongs here rather than in
/// `getTemporaryDirectory`. A file that is gone again before the call that
/// wrote it returns may stay with the system.
Future<Directory> throwawayDirectory() async =>
    await _carried() ?? await getTemporaryDirectory();

/// As [throwawayDirectory], but in an installation the app's own cache:
/// on Linux the temporary folder is one that all accounts share.
Future<Directory> throwawayCacheDirectory() async =>
    await _carried() ?? await getApplicationCacheDirectory();

Future<Directory?> _carried() async {
  final folder = portableSupportDirectory;
  if (folder == null) return null;
  return Directory(
    p.join(folder.path, portableThrowawayFolderName),
  ).create(recursive: true);
}
