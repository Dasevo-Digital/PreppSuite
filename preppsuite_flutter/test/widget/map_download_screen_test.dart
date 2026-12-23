import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/maps/application/map_download_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/tile_source.dart';
import 'package:preppsuite_flutter/features/maps/presentation/map_download_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'accessibility.dart';

/// Preferences whose writes wait until the test lets them through.
class _HeldPreferences extends InMemorySharedPreferencesStore {
  _HeldPreferences(this.release) : super.empty();

  final Completer<void> release;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    await release.future;
    return super.setValue(valueType, key, value);
  }
}

/// The area picker. What matters is that it names a tile count before
/// anything is fetched — that number is the only warning somebody gets
/// before committing a phone to a download.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MapDownloadScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('counts the tiles for the visible area', (tester) async {
    await show(tester);

    expect(find.text('Kartenausschnitt laden'), findsOneWidget);
    expect(find.text('Detailstufe'), findsOneWidget);
    expect(find.textContaining('Kacheln'), findsWidgets);

    // Free and key-less is the default; the other one needs an account.
    expect(
      find.text('OpenFreeMap (frei, ohne Schlüssel)'),
      findsOneWidget,
    );

    // The public server is credited and the restraint is spelled out
    // rather than left to the tile limit alone.
    expect(find.textContaining('öffentlichen Server'), findsOneWidget);
  });

  testWidgets('offers a place to search for, not only the viewport', (
    tester,
  ) async {
    await show(tester);

    expect(find.text('Ort, Kreis, Bundesland oder Land'), findsOneWidget);

    // Until something is searched for, the area is what is on screen,
    // and the screen says which of the two it is.
    expect(find.text('Sichtbarer Ausschnitt'), findsOneWidget);

    // The level was picked for the area rather than left at a default.
    expect(
      find.text('Höchste Stufe, die für dieses Gebiet noch geht.'),
      findsOneWidget,
    );
  });

  // Seen on an iPhone 17: the panel took 55 % of the screen with the
  // keyboard over the lower half, and its end and the button were cut off.
  testWidgets('fits above the keyboard while a place is typed', (tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 62);
    addTearDown(tester.view.reset);
    await show(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the download button is there and enabled for a small area', (
    tester,
  ) async {
    await show(tester);

    final button = find.widgetWithText(FilledButton, 'Karte herunterladen');
    expect(button, findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  });

  testWidgets('the map download screen meets the accessibility guidelines', (
    tester,
  ) async {
    await show(tester);
    await expectAccessible(tester);
  });

  testWidgets('the map download screen survives twice the font size', (
    tester,
  ) async {
    useLargeText(tester);
    await show(tester);
  });

  /// A choice stored as the screen closes is the one the next download
  /// uses (#436). The provider it lives in is never disposed on its own:
  /// through the closed screen's `ref` the invalidation threw, and
  /// skipped, the old choice stayed until the next start.
  group('closed while the choice is stored (#436)', () {
    late Completer<void> release;

    /// The platform's key store, in memory; a key is written when the
    /// test lets it through.
    late Map<String, String> keys;
    const keyStore = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    TestDefaultBinaryMessenger messenger() =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    setUp(() {
      keys = {};
      messenger().setMockMethodCallHandler(keyStore, (call) async {
        final arguments = (call.arguments as Map).cast<String, Object?>();
        final key = arguments['key'] as String?;
        switch (call.method) {
          case 'read':
            return keys[key];
          case 'write':
            await release.future;
            keys[key!] = arguments['value']! as String;
          case 'delete':
            keys.remove(key);
        }
        return null;
      });
    });
    tearDown(() => messenger().setMockMethodCallHandler(keyStore, null));

    /// The screen on top of another one, which stays.
    Future<ProviderContainer> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // Made inside the test, so that what waits for it runs on the
      // test's clock.
      release = Completer<void>();
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            locale: Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: Text('Karten')),
          ),
        ),
      );
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .push(
              MaterialPageRoute<void>(
                builder: (_) => const MapDownloadScreen(),
              ),
            ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      return ProviderScope.containerOf(
        tester.element(find.text('Karten', skipOffstage: false)),
      );
    }

    /// Closes the screen while the store waits, then lets it write.
    Future<void> closeThenRelease(WidgetTester tester) async {
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(MapDownloadScreen), findsNothing);
      release.complete();
      await tester.pump();
    }

    testWidgets('the provider', (tester) async {
      final container = await open(tester);
      SharedPreferencesStorePlatform.instance = _HeldPreferences(release);

      final picker = find.byType(DropdownButtonFormField<MapTileProvider>);
      await tester.ensureVisible(picker);
      await tester.pump();
      await tester.tap(picker);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('MapTiler (Konto und Schlüssel nötig)').last);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await closeThenRelease(tester);

      expect(tester.takeException(), isNull);
      final source = await container.read(mapSourceProvider.future);
      expect(source.provider, MapTileProvider.mapTiler);
    });

    testWidgets('the key', (tester) async {
      SharedPreferences.setMockInitialValues({'mapTileProvider': 'mapTiler'});
      final container = await open(tester);

      final field = find.widgetWithText(TextField, 'API-Schlüssel');
      await tester.ensureVisible(field);
      await tester.pump();
      await tester.enterText(field, 'schluessel-123');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await closeThenRelease(tester);

      expect(tester.takeException(), isNull);
      final source = await container.read(mapSourceProvider.future);
      expect(source.apiKey, 'schluessel-123');
    });
  });
}
