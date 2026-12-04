import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/maps/application/map_source_preference.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:preppsuite_flutter/features/maps/presentation/base_map_layer.dart';
import 'package:preppsuite_flutter/features/maps/presentation/map_coverage_notice.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import '../features/maps/pmtiles_fixture.dart';

/// The notice under a map whose tiles did not arrive, and its one action.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    onlineTileFailures.clear();
  });
  tearDown(onlineTileFailures.clear);

  testWidgets('switching to the archive says so when the choice cannot be '
      'kept (#435)', (tester) async {
    // The choice was written and not waited for: a refused write went
    // into the error log and nowhere else.
    final archive = await PmTilesArchive.open(
      _Bytes(buildArchive(tiles: {(0, 0, 0): 'world'})),
    );
    addTearDown(archive.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          offlineMapProvider.overrideWith(
            () => _FixedMap(OfflineMapState(label: 'Region', archive: archive)),
          ),
          mapSourceProvider.overrideWith(_Online.new),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: MapCoverageNotice(
              west: null,
              south: null,
              east: null,
              north: null,
              zoom: 10,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(MapCoverageNotice)),
    )!;
    onlineTileFailures.report();
    await tester.pumpAndSettle();
    SharedPreferencesStorePlatform.instance = _RefusedWrite();

    await tester.tap(find.text(l10n.mapCoverageUseOffline));
    await tester.pumpAndSettle();

    expect(find.text(l10n.errorPlatformRefused), findsOneWidget);
  });
}

class _Bytes implements ByteRangeSource {
  _Bytes(this.bytes);

  final Uint8List bytes;

  @override
  Future<Uint8List> read(int offset, int length) async =>
      Uint8List.sublistView(bytes, offset, offset + length);

  @override
  Future<void> close() async {}
}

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

/// Preferences whose writes fail the way a platform channel fails.
class _RefusedWrite extends InMemorySharedPreferencesStore {
  _RefusedWrite() : super.empty();

  @override
  Future<bool> setValue(String type, String key, Object value) async =>
      throw PlatformException(code: 'write-failed');
}
