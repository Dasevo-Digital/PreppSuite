import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:preppsuite_flutter/core/app_database_providers.dart';
import 'package:preppsuite_flutter/core/keep_screen_on.dart';
import 'package:preppsuite_flutter/features/transfer/presentation/qr_receive_screen.dart';
import 'package:preppsuite_flutter/features/transfer/presentation/qr_send_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

/// The sending screen had no test at all, although it is 426 lines and the
/// only way a household reaches a device with no network. The chain itself
/// is covered by `qr_chain_test.dart`; what is checked here is the screen
/// around it -- that it comes up, shows pictures, and that the speed
/// control a person is meant to reach for is reachable.
void main() {
  late AppDatabase db;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          // Without the network: binding a socket and announcing itself
          // is not a thing a test should do, and it is also what a device
          // without a network sees.
          home: const QrSendScreen(householdId: 'home', offerNetwork: false),
        ),
      ),
    );
    await tester.pump();
    // SQLite work is not driven by the widget clock. Wait for the actual
    // frames, rather than assuming two pumps completed the snapshot.
    final ready = find.byIcon(Icons.slow_motion_video);
    for (
      var attempt = 0;
      attempt < 500 && ready.evaluate().isEmpty;
      attempt++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(ready, findsOneWidget);
  }

  group('the display stays on (#352)', () {
    late List<bool> asked;

    setUp(() {
      asked = [];
      final before = screenAwakeToggle;
      screenAwakeToggle = (on) async => asked.add(on);
      addTearDown(() => screenAwakeToggle = before);
    });

    testWidgets('while the pictures run, and is let go after', (tester) async {
      await show(tester);
      expect(asked, [true]);

      await tester.pumpWidget(const SizedBox());
      expect(asked, [true, false]);
    });

    testWidgets('while the other device films them', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const QrReceiveScreen(householdId: 'home'),
          ),
        ),
      );
      expect(asked, [true]);

      await tester.pumpWidget(const SizedBox());
      expect(asked, [true, false]);
    });
  });

  testWidgets('shows a picture even for an empty household', (tester) async {
    await show(tester);

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(QrSendScreen), findsOneWidget);
  });

  testWidgets('the speed can be changed in both directions', (tester) async {
    // The frame rate is the one thing somebody has to adjust while
    // filming, and it is adjustable because the right value depends on
    // the camera and the light rather than on us.
    await show(tester);

    final slower = find.byIcon(Icons.slow_motion_video);
    final faster = find.byIcon(Icons.fast_forward);
    expect(slower, findsOneWidget);
    expect(faster, findsOneWidget);

    Finder button(Finder icon) =>
        find.ancestor(of: icon, matching: find.byType(OutlinedButton)).first;
    OutlinedButton current(Finder icon) =>
        tester.widget<OutlinedButton>(button(icon));

    await tester.ensureVisible(slower);
    await tester.pump();
    expect(slower.hitTestable(), findsOneWidget);
    expect(current(slower).onPressed, isNotNull);
    expect(current(faster).onPressed, isNotNull);

    await tester.tap(button(slower));
    await tester.pump();
    expect(current(slower).onPressed, isNull);
    expect(current(faster).onPressed, isNotNull);

    await tester.tap(button(faster));
    await tester.pump();
    expect(current(slower).onPressed, isNotNull);
    expect(current(faster).onPressed, isNotNull);

    await tester.tap(button(faster));
    await tester.pump();
    expect(current(slower).onPressed, isNotNull);
    expect(current(faster).onPressed, isNull);

    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving takes the timer with it', (tester) async {
    // A periodic timer that outlives its screen fails the test framework
    // rather than the app, which is exactly why it is worth a test: it
    // would otherwise keep redrawing a widget that is gone.
    await show(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));

    expect(tester.takeException(), isNull);
  });
}
