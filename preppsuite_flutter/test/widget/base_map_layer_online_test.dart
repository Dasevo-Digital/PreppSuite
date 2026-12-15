import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:preppsuite_flutter/features/maps/application/map_source_preference.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/online_map_tiles.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:preppsuite_flutter/features/maps/application/vector_tile_disk_cache.dart';
import 'package:preppsuite_flutter/features/maps/presentation/base_map_layer.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

import '../features/maps/online_tiles_fixture.dart';
import '../features/maps/pmtiles_fixture.dart';

class _FixedMap extends OfflineMapController {
  _FixedMap(this.fixed);

  final OfflineMapState fixed;

  @override
  Future<OfflineMapState> build() async => fixed;
}

class _Online extends MapSourceController {
  @override
  MapSourcePreference build() => MapSourcePreference.online;
}

/// The map without an archive, as most people first see it (#424): drawn
/// from OpenFreeMap's vector tiles, in the offline map's style, dark in
/// the dark, and credited the way OpenFreeMap asks.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    onlineTileFailures.clear();
  });

  Future<void> show(
    WidgetTester tester, {
    OpenFreeMapTileProvider? tiles,
    OfflineMapState state = const OfflineMapState(),
    Brightness brightness = Brightness.light,
    List<Widget> children = const [BaseMapLayer()],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          offlineMapProvider.overrideWith(() => _FixedMap(state)),
          mapSourceProvider.overrideWith(_Online.new),
          onlineMapTilesProvider.overrideWithValue(tiles ?? fakeOnlineTiles()),
        ],
        child: MaterialApp(
          theme: ThemeData(brightness: brightness),
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: FlutterMap(
            options: const MapOptions(
              initialCenter: LatLng(52.2689, 10.5268),
              initialZoom: 10,
            ),
            children: children,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// The renderer tidies its file cache three seconds after it is set up,
  /// on a timer of its own that would otherwise outlive the test.
  Future<void> letItTidyUp(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 3));

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(FlutterMap)));

  group('without an archive', () {
    testWidgets('the map is drawn from OpenFreeMap in the offline style', (
      tester,
    ) async {
      await show(tester);

      final layer = tester.widget<VectorTileLayer>(
        find.byType(VectorTileLayer),
      );
      expect(
        layer.tileProviders.tileProviderBySource['openmaptiles'],
        isA<OpenFreeMapTileProvider>(),
      );
      expect(
        layer.theme.id,
        container(tester).read(onlineMapThemeProvider(Brightness.light)).id,
      );
      // Its own folder: the offline map's names its files by coordinates
      // and source alone.
      expect(layer.cacheFolder, same(onlineVectorTileCacheFolder));
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is TileLayer &&
              (widget.urlTemplate ?? '').contains('openstreetmap'),
        ),
        findsNothing,
      );
      await letItTidyUp(tester);
    });

    testWidgets('in the dark it is the turned style, not a filter', (
      tester,
    ) async {
      await show(tester, brightness: Brightness.dark);

      final layer = tester.widget<VectorTileLayer>(
        find.byType(VectorTileLayer),
      );
      expect(
        layer.theme.id,
        container(tester).read(onlineMapThemeProvider(Brightness.dark)).id,
      );
      expect(
        layer.theme.id,
        isNot(
          container(tester).read(onlineMapThemeProvider(Brightness.light)).id,
        ),
      );
      await letItTidyUp(tester);
    });

    testWidgets('with no connection it says so, and fills in once the '
        'connection is back', (tester) async {
      var online = false;
      final tiles = OpenFreeMapTileProvider(
        httpClient: MockClient((request) async {
          if (!online) throw const SocketException('network is unreachable');
          return request.url.path == '/planet'
              ? http.Response(openFreeMapDescription(), 200)
              : http.Response('', 404);
        }),
      );

      await show(tester, tiles: tiles);

      // No renderer for a map with nothing to draw, and the notice above
      // the map has its reason.
      expect(find.byType(VectorTileLayer), findsNothing);
      expect(onlineTileFailures.recent, isTrue);

      online = true;
      await tester.pump(onlineMapRetry);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(VectorTileLayer), findsOneWidget);
      await letItTidyUp(tester);
    });
  });

  group('the credit', () {
    Future<String> creditShown(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.info_outlined));
      await tester.pumpAndSettle();
      // ignore: deprecated_member_use
      final attribution = tester.widget<RichAttributionWidget>(
        // ignore: deprecated_member_use
        find.byType(RichAttributionWidget),
      );
      // ignore: deprecated_member_use
      final source = attribution.attributions.single as TextSourceAttribution;
      // What is on the screen, „©“ and all.
      expect(find.textContaining(source.text), findsOneWidget);
      return tester.widget<Text>(find.textContaining(source.text)).data!;
    }

    testWidgets('online is the sentence OpenFreeMap asks for', (
      tester,
    ) async {
      await show(
        tester,
        children: [
          Builder(
            builder: (context) =>
                BaseMapAttribution(l10n: AppLocalizations.of(context)!),
          ),
        ],
      );

      expect(
        await creditShown(tester),
        'OpenFreeMap © OpenMapTiles Data from OpenStreetMap',
      );
    });

    testWidgets('offline names OpenStreetMap and OpenMapTiles, with one '
        '„©“ each', (tester) async {
      final workspace = Directory.systemTemp.createTempSync('preppsuite-424');
      addTearDown(() => workspace.deleteSync(recursive: true));
      final file = File('${workspace.path}/extract.pmtiles')
        ..writeAsBytesSync(
          buildArchive(minZoom: 0, maxZoom: 12, tiles: {(0, 0, 0): 'world'}),
        );
      final archive = await tester.runAsync(
        () async => PmTilesArchive.open(await FileByteRangeSource.open(file)),
      );
      addTearDown(() => tester.runAsync(archive!.close));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            offlineMapProvider.overrideWith(
              () => _FixedMap(
                OfflineMapState(label: 'Niedersachsen', archive: archive),
              ),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: FlutterMap(
              options: const MapOptions(
                initialCenter: LatLng(52.2689, 10.5268),
                initialZoom: 10,
              ),
              children: [
                Builder(
                  builder: (context) =>
                      BaseMapAttribution(l10n: AppLocalizations.of(context)!),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        await creditShown(tester),
        '© OpenStreetMap contributors · © OpenMapTiles',
      );
    });
  });
}
