import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../core/throwaway_folder.dart';

const _offlineFolder = '.vector_map';
const _onlineFolder = '.vector_map_online';

/// Where the offline map keeps the tiles it read.
///
/// Mostly the library's own default, `<temp>/.vector_map`. A carried copy
/// keeps them on its disk (#539) and Linux in the app's cache (#540), which
/// is why the folder is named to the library at all.
Future<Directory> offlineVectorTileCacheFolder() async =>
    Directory(p.join((await throwawayDirectory()).path, _offlineFolder));

/// Where the online map keeps what it fetched (#424).
///
/// Not the offline map's folder. The files there are named by coordinates
/// and source alone, and both maps read a source of the same name, so in
/// one folder a tile fetched from the network would come back as part of
/// the archive -- past its edge, where the archive has nothing -- and the
/// archive's tile as the network's. [clearVectorTileDiskCache] leaves this
/// folder alone, which is right: nothing in it came from an archive.
Future<Directory> onlineVectorTileCacheFolder() async =>
    Directory(p.join((await throwawayDirectory()).path, _onlineFolder));

/// Empties the folder the vector map writes tile bytes to (#292).
///
/// `vector_map_tiles` keeps what it read in [offlineVectorTileCacheFolder]
/// for a month, under the tile's coordinates and the source name alone --
/// `12_2200_1343_openmaptiles.pbf` -- and nothing in that name says which
/// archive the bytes came from. After another archive was taken into use,
/// every tile looked at before came back from the old one: last year's
/// streets after a fresh download, or another region's where two overlap.
///
/// Best effort. A test without a platform, or a file still being written,
/// costs at most a tile read twice.
Future<void> clearVectorTileDiskCache() => _empty(offlineVectorTileCacheFolder);

/// Empties what both maps keep, for a household that is deleted (#535).
///
/// The files are named by their coordinates: together they are a list of
/// the places somebody looked at, their own street first of all. The
/// downloaded map itself stays; it covers a region, not a street.
Future<void> clearAllVectorTileDiskCaches() async {
  await clearVectorTileDiskCache();
  await _empty(onlineVectorTileCacheFolder);
  await clearTilesInTemporaryFolder();
}

/// Removes the tiles that versions up to 3.3.0 left in the system's
/// temporary folder, for a carried copy (#539) and on Linux (#540). Nothing
/// where that still is the folder in use.
///
/// An installation beside a carried copy uses the same folder, and nothing
/// says whose tile is whose. It reads or fetches its own once more, which
/// costs less than a list of places that stays.
Future<void> clearTilesInTemporaryFolder() async {
  for (final name in const [_offlineFolder, _onlineFolder]) {
    await _empty(() async {
      final former = await formerThrowawayDirectory();
      return former == null ? null : Directory(p.join(former.path, name));
    });
  }
}

Future<void> _empty(Future<Directory?> Function() cache) async {
  try {
    final folder = await cache();
    if (folder == null || !await folder.exists()) return;
    // A link somebody else put there goes itself, never what it points to.
    await folder.delete(recursive: true);
  } on Object {
    // Nothing worth telling anybody about.
  }
}
