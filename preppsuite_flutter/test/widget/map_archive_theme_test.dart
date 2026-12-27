import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:preppsuite_flutter/features/maps/application/map_source_preference.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:preppsuite_flutter/features/maps/application/vector_tile_disk_cache.dart';
import 'package:preppsuite_flutter/features/maps/presentation/base_map_layer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

import '../features/maps/pmtiles_fixture.dart';

/// Two archives must not share the key their rendered tiles are cached
/// under (#427).
///
/// `vector_map_tiles` puts every rendered tile into Flutter's image
/// cache, which the whole app shares and which outlives the map layer,
/// under the theme's id and the tile's coordinates. With the same theme
/// for every archive, a map that switched to a freshly downloaded archive
/// kept drawing the old archive's pictures for every tile still cached.
void main() {
  late Directory workspace;
  late PmTilesArchive first;
  late PmTilesArchive second;
  late PmTilesArchive firstAgain;

  Future<PmTilesArchive> open(
    String name,
    Map<(int, int, int), String> tiles,
  ) async {
    final file = File('${workspace.path}/$name');
    if (!file.existsSync()) {
      file.writeAsBytesSync(buildArchive(maxZoom: 6, tiles: tiles));
    }
    return PmTilesArchive.open(await FileByteRangeSource.open(file));
  }

  setUpAll(() async {
    workspace = Directory.systemTemp.createTempSync('preppsuite-theme-id');
    // Tiles away from where the map looks, so nothing is drawn: what is
    // under test is the key, not the picture.
    first = await open('first.pmtiles', {(1, 0, 0): 'last year'});
    second = await open('second.pmtiles', {(1, 0, 0): 'this year, longer'});
    firstAgain = await open('first.pmtiles', {});
  });

  tearDownAll(() async {
    await first.close();
    await second.close();
    await firstAgain.close();
    workspace.deleteSync(recursive: true);
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the same file gives the same id, another file another', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    String id(PmTilesArchive archive, [Brightness b = Brightness.light]) =>
        container
            .read(
              archiveMapThemeProvider((
                brightness: b,
                archive: archive.header.fingerprint,
              )),
            )
            .id;

    expect(id(first), isNot(id(second)));
    // Opened again, as after a restart: the pictures drawn from it then
    // are still its own and worth keeping.
    expect(id(firstAgain), id(first));
    // And the style still counts, as before (see map_style_fingerprint).
    expect(id(first, Brightness.dark), isNot(id(first)));
    expect(
      id(first),
      startsWith(container.read(mapThemeProvider(Brightness.light)).id),
    );
  });

  testWidgets('the map layer files its tiles under the archive in use', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        offlineMapProvider.overrideWith(
          () => _Switchable(OfflineMapState(label: 'first', archive: first)),
        ),
        mapSourceProvider.overrideWith(_Offline.new),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: FlutterMap(
            options: const MapOptions(
              initialCenter: LatLng(-60, 170),
              initialZoom: 3,
            ),
            children: const [BaseMapLayer()],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    String themeId() =>
        tester.widget<VectorTileLayer>(find.byType(VectorTileLayer)).theme.id;

    final before = themeId();
    // Named, not left to the library, whose own choice is the computer's
    // temporary folder even for a copy carried on a stick (#539).
    expect(
      tester.widget<VectorTileLayer>(find.byType(VectorTileLayer)).cacheFolder,
      same(offlineVectorTileCacheFolder),
    );

    (container.read(offlineMapProvider.notifier) as _Switchable).use(
      OfflineMapState(label: 'second', archive: second),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(themeId(), isNot(before));

    // Let the layer go, and its timers run out, before the archives are
    // closed.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  });
}

class _Switchable extends OfflineMapController {
  _Switchable(this._initial);

  final OfflineMapState _initial;

  @override
  Future<OfflineMapState> build() async => _initial;

  void use(OfflineMapState next) => state = AsyncData(next);
}

class _Offline extends MapSourceController {
  @override
  MapSourcePreference build() => MapSourcePreference.offline;
}
