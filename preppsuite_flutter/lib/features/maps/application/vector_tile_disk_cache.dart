import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Empties the folder the vector map writes tile bytes to (#292).
///
/// `vector_map_tiles` keeps what it read in `<temp>/.vector_map` for a
/// month, under the tile's coordinates and the source name alone --
/// `12_2200_1343_openmaptiles.pbf` -- and nothing in that name says which
/// archive the bytes came from. After another archive was taken into use,
/// every tile looked at before came back from the old one: last year's
/// streets after a fresh download, or another region's where two overlap.
/// The folder is the library's default, which this app does not move.
///
/// Best effort. A test without a platform, or a file still being written,
/// costs at most a tile read twice.
Future<void> clearVectorTileDiskCache() => _empty(
  () async => Directory(
    p.join((await getTemporaryDirectory()).path, '.vector_map'),
  ),
);

/// Empties what both maps keep, for a household that is deleted (#535).
///
/// The files are named by their coordinates: together they are a list of
/// the places somebody looked at, their own street first of all. The
/// downloaded map itself stays; it covers a region, not a street.
Future<void> clearAllVectorTileDiskCaches() async {
  await clearVectorTileDiskCache();
  await _empty(onlineVectorTileCacheFolder);
}

Future<void> _empty(Future<Directory> Function() cache) async {
  try {
    final folder = await cache();
    if (await folder.exists()) await folder.delete(recursive: true);
  } on Object {
    // Nothing worth telling anybody about.
  }
}

/// Where the online map keeps what it fetched (#424).
///
/// Not the library's default folder, which is the offline map's. The files
/// there are named by coordinates and source alone, and both maps read a
/// source of the same name, so in one folder a tile fetched from the
/// network would come back as part of the archive -- past its edge, where
/// the archive has nothing -- and the archive's tile as the network's.
/// [clearVectorTileDiskCache] leaves this folder alone, which is right:
/// nothing in it came from an archive.
Future<Directory> onlineVectorTileCacheFolder() async => Directory(
  p.join((await getTemporaryDirectory()).path, '.vector_map_online'),
);
