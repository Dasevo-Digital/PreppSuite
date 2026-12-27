import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/settings_arrival.dart';
import 'package:preppsuite_flutter/features/energy/presentation/outage_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The blackout clock travels with the household: started on one device,
/// it runs on all of them, and ended on one, it is over everywhere. A
/// screen left open must follow that, and must not start a clock that
/// another device has stopped (#258).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String hoursAgo(int hours) =>
      DateTime.now().toUtc().subtract(Duration(hours: hours)).toIso8601String();

  Future<SharedPreferences> show(
    WidgetTester tester,
    Map<String, Object> stored,
  ) async {
    SharedPreferences.setMockInitialValues(stored);
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: OutageScreen(),
      ),
    );
    await tester.pumpAndSettle();
    // The screen ticks every 30 seconds; it has to be gone at the end.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    return SharedPreferences.getInstance();
  }

  testWidgets('five hours on, the refrigerator says to discard, not to '
      'wait two more hours (#273)', (tester) async {
    await show(tester, {'outageStartedAt': hoursAgo(5)});
    // The refrigerator's four hours are over: its perishables go now.
    expect(find.text('Verderbliches entsorgen'), findsOneWidget);
    expect(find.textContaining('entsorgen in'), findsNothing);
  });

  testWidgets('a running clock leads to where help is without a call (#527)', (
    tester,
  ) async {
    await show(tester, {'outageStartedAt': hoursAgo(5)});
    expect(find.text('Wenn der Notruf nicht geht'), findsOneWidget);
    expect(find.text('Nächste Wache oder Klinik'), findsOneWidget);
  });

  testWidgets('a freezer past its day has two hours for what has thawed', (
    tester,
  ) async {
    await show(tester, {
      'outageStartedAt': hoursAgo(25),
      'outageFreezerFull': false,
    });
    expect(find.text('Verderbliches entsorgen'), findsOneWidget);
    expect(find.textContaining('Abgelaufen – entsorgen in'), findsOneWidget);
  });

  group('a freezer nobody has asked about (#310)', () {
    testWidgets('counts as half full, and the screen says so', (tester) async {
      await show(tester, {'outageStartedAt': hoursAgo(25)});

      // A full freezer would have 23 hours left; a half-full one is over.
      expect(find.textContaining('Abgelaufen – entsorgen in'), findsOneWidget);
      expect(
        find.text('Gerechnet mit: Halb voll oder weniger'),
        findsOneWidget,
      );
      expect(find.textContaining('Noch nicht angegeben'), findsWidgets);
    });

    testWidgets('starting the clock is no answer', (tester) async {
      final prefs = await show(tester, const {});

      await tester.tap(find.text('Der Strom ist jetzt weg'));
      await tester.pumpAndSettle();

      expect(prefs.containsKey('outageFreezerFull'), isFalse);
      expect(find.textContaining('Noch nicht angegeben'), findsWidgets);
    });

    testWidgets('an answer replaces the assumption', (tester) async {
      final prefs = await show(tester, {'outageStartedAt': hoursAgo(26)});

      await tester.tap(find.text('Gut gefüllt'));
      await tester.pumpAndSettle();

      expect(prefs.getBool('outageFreezerFull'), isTrue);
      expect(find.text('Gerechnet mit: Gut gefüllt'), findsOneWidget);
      expect(find.textContaining('Noch nicht angegeben'), findsNothing);
      expect(find.textContaining('Abgelaufen – entsorgen in'), findsNothing);
    });
  });

  testWidgets('a blackout ended elsewhere stays ended when the freezer '
      'answer changes here', (tester) async {
    final prefs = await show(tester, {'outageStartedAt': hoursAgo(1)});
    expect(find.text('Der Strom ist jetzt weg'), findsNothing);

    // The power came back and the laptop stopped the clock.
    await prefs.remove('outageStartedAt');
    announceSettingsArrival();
    await tester.pumpAndSettle();
    expect(find.text('Der Strom ist jetzt weg'), findsOneWidget);

    await tester.tap(find.text('Halb voll oder weniger'));
    await tester.pumpAndSettle();

    expect(prefs.getString('outageStartedAt'), isNull);
    expect(prefs.getBool('outageFreezerFull'), isFalse);
  });

  testWidgets('even when the arrival was missed', (tester) async {
    final prefs = await show(tester, {'outageStartedAt': hoursAgo(1)});

    // Ended elsewhere, and this screen was not told.
    await prefs.remove('outageStartedAt');
    await tester.tap(find.text('Halb voll oder weniger'));
    await tester.pumpAndSettle();

    expect(prefs.getString('outageStartedAt'), isNull);
    expect(find.text('Der Strom ist jetzt weg'), findsOneWidget);
  });

  testWidgets('a blackout started elsewhere shows up here', (tester) async {
    final prefs = await show(tester, const {});
    expect(find.text('Der Strom ist jetzt weg'), findsOneWidget);

    await prefs.setString('outageStartedAt', hoursAgo(2));
    announceSettingsArrival();
    await tester.pumpAndSettle();

    expect(find.text('Der Strom ist jetzt weg'), findsNothing);
  });

  testWidgets('starting here keeps the earlier start from elsewhere', (
    tester,
  ) async {
    final prefs = await show(tester, const {});
    final earlier = hoursAgo(3);
    await prefs.setString('outageStartedAt', earlier);

    await tester.tap(find.text('Der Strom ist jetzt weg'));
    await tester.pumpAndSettle();

    expect(prefs.getString('outageStartedAt'), earlier);
  });
}
