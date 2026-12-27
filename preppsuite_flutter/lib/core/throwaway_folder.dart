import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'portable_data.dart';

/// Where a carried copy keeps what it can lose at any time: a folder
/// beside its databases, on the disk that is taken away again.
const portableThrowawayFolderName = 'zwischenspeicher';

/// The folder for what the app can lose at any time and may leave behind:
/// the system's temporary one, except in two cases.
///
/// A carried copy has one of its own (#539). The computer a stick is put
/// into is often somebody else's. Until 3.3.0 the tiles of every map looked
/// at stayed in its temporary folder, named by their coordinates, and
/// nothing came back for them.
///
/// On Linux it is the app's cache (#540). The temporary folder there is
/// `/tmp`, which all accounts share: the others could read the names, and
/// whoever came first owned the folder and kept the rest from writing.
///
/// Whatever says something about the household belongs here rather than in
/// `getTemporaryDirectory`. A file that is gone again before the call that
/// wrote it returns may stay with the system.
Future<Directory> throwawayDirectory() async =>
    await _carried() ??
    await (_sharedByAllAccounts
        ? getApplicationCacheDirectory()
        : getTemporaryDirectory());

/// As [throwawayDirectory], but in an installation the app's own cache on
/// every platform.
Future<Directory> throwawayCacheDirectory() async =>
    await _carried() ?? await getApplicationCacheDirectory();

/// The system's temporary folder, where versions up to 3.3.0 left what now
/// goes to [throwawayDirectory]; null where that still is the same folder.
///
/// An installation on the computer a carried copy runs on uses it too, and
/// so may another account on Linux. Nothing there says whose it is; what is
/// not ours to delete the system refuses.
Future<Directory?> formerThrowawayDirectory() async =>
    portableSupportDirectory != null || _sharedByAllAccounts
    ? await getTemporaryDirectory()
    : null;

/// Whether the temporary folder is one for all accounts of the computer.
/// Asked of the target platform, so that a test can be Linux.
bool get _sharedByAllAccounts =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

Future<Directory?> _carried() async {
  final folder = portableSupportDirectory;
  if (folder == null) return null;
  return Directory(
    p.join(folder.path, portableThrowawayFolderName),
  ).create(recursive: true);
}
