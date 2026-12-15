import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:preppsuite_flutter/features/checklists/application/checklist_providers.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/map_source_preference.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:preppsuite_flutter/features/maps/presentation/base_map_layer.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_providers.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_sync_controller.dart';
import 'package:preppsuite_flutter/features/warnings/presentation/warning_list_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/maps/pmtiles_fixture.dart';
import 'fake_warning_sync.dart';

/// The credit under a map, which every source asks for in its terms
/// (#427): MapTiler by name, and on every map the app draws, the warning
/// preview included.
void main() {
  late Directory workspace;
  late PmTilesArchive mapTiler;

  setUpAll(() async {
    workspace = Directory.systemTemp.createTempSync('preppsuite-credit');
    final file = File('${workspace.path}/maptiler.pmtiles')
      ..writeAsBytesSync(
        buildArchive(
          maxZoom: 6,
          tiles: {(1, 0, 0): 'x'},
          metadata: {
            'attribution':
                '<a href="https://www.maptiler.com/copyright/">&copy; '
                'MapTiler</a> <a href="https://www.openstreetmap.org/'
                'copyright">&copy; OpenStreetMap contributors</a>',
          },
        ),
      );
    mapTiler = await PmTilesArchive.open(
      await FileByteRangeSource.open(file),
    );
  });

  tearDownAll(() async {
    await mapTiler.close();
    workspace.deleteSync(recursive: true);
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  OfflineMapController Function() offlineMap(OfflineMapState state) =>
      () => _OfflineMap(state);

  Future<void> showCredit(
    WidgetTester tester,
    OfflineMapState state, {
    bool compact = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          offlineMapProvider.overrideWith(offlineMap(state)),
          mapSourceProvider.overrideWith(_Offline.new),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: FlutterMap(
                options: const MapOptions(
                  initialCenter: LatLng(52.27, 10.53),
                  initialZoom: 10,
                ),
                children: [
                  BaseMapAttribution(
                    l10n: AppLocalizations.of(context)!,
                    compact: compact,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('a map downloaded from MapTiler credits MapTiler', (
    tester,
  ) async {
    await showCredit(
      tester,
      OfflineMapState(
        label: 'maptiler.pmtiles',
        archive: mapTiler,
        credit: MapCredit.mapTiler,
      ),
      compact: true,
    );

    expect(
      find.text('© MapTiler © OpenStreetMap contributors · © OpenMapTiles'),
      findsOneWidget,
    );
  });

  testWidgets('a map downloaded from OpenFreeMap gives OpenFreeMap\'s own '
      'sentence, with no © added', (tester) async {
    await showCredit(
      tester,
      OfflineMapState(
        label: 'openfreemap.pmtiles',
        archive: mapTiler,
        credit: MapCredit.openFreeMap,
      ),
    );

    // The credit sits behind the attribution button.
    await tester.tap(
      find.descendant(
        // ignore: deprecated_member_use
        of: find.byType(RichAttributionWidget),
        matching: find.byType(IconButton),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('OpenFreeMap © OpenMapTiles Data from OpenStreetMap'),
      findsOneWidget,
    );
    expect(find.textContaining('© OpenFreeMap'), findsNothing);
  });

  // The preview in an opened warning drew its map with no credit at all.
  testWidgets('the warning preview names its source', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    const household = HouseholdProfile(
      id: 'h',
      name: 'Haushalt',
      countryCode: 'DE',
      regionKey: '053340000000',
    );
    final warning = Warning(
      source: 'bbk',
      externalId: 'w',
      countryCode: 'DE',
      regionKey: '05334',
      severity: 'severe',
      eventType: 'storm',
      headline: 'Sturm',
      polygonsJson: '["52.6,10.0 53.0,10.0 53.0,11.0 52.6,11.0"]',
      effective: DateTime.utc(2026),
      sent: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      notified: false,
    );

    await tester.binding.setSurfaceSize(const Size(500, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          offlineMapProvider.overrideWith(offlineMap(const OfflineMapState())),
          mapSourceProvider.overrideWith(_Offline.new),
          warningSyncControllerProvider.overrideWith2(FakeWarningSync.new),
          appDatabaseProvider.overrideWithValue(db),
          householdProfileProvider.overrideWith(
            () => _Profile(household),
          ),
          allWarningsProvider.overrideWith((ref) => Stream.value([warning])),
          checklistTemplatesProvider(
            'h',
          ).overrideWith((ref) => Stream.value(const <ChecklistTemplate>[])),
          allChecklistItemsProvider('h')
              .overrideWith((ref) => Stream.value([])),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: WarningListScreen(
            profile: household,
            now: DateTime.utc(2026, 5, 4),
          ),
        ),
      ),
    );
    for (var turn = 0; turn < 8; turn++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.tap(find.byType(ExpansionTile));
    for (var turn = 0; turn < 8; turn++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final preview = find.ancestor(
      of: find.byType(FlutterMap),
      matching: find.byType(AspectRatio),
    );
    expect(preview, findsOneWidget);
    expect(
      find.descendant(
        of: preview,
        matching: find.text(
          'OpenFreeMap © OpenMapTiles Data from OpenStreetMap',
        ),
      ),
      findsOneWidget,
    );
  });
}

class _OfflineMap extends OfflineMapController {
  _OfflineMap(this._state);

  final OfflineMapState _state;

  @override
  Future<OfflineMapState> build() async => _state;
}

class _Offline extends MapSourceController {
  @override
  MapSourcePreference build() => MapSourcePreference.offline;
}

class _Profile extends HouseholdProfileController {
  _Profile(this._profile);

  final HouseholdProfile _profile;

  @override
  Future<HouseholdProfile?> build() async => _profile;
}
