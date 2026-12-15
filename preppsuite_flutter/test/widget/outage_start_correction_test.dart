import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:preppsuite_flutter/features/energy/presentation/outage_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Correcting the start of the blackout clock asks for the day as well as
/// the time (#310). The day used to come from the stored start, and a
/// blackout since Saturday evening, noticed on Sunday morning and
/// corrected on Sunday night, became half an hour old.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// A start an hour ago, to the minute, as the screen would store it.
  DateTime anHourAgo() {
    final at = DateTime.now().subtract(const Duration(hours: 1));
    return DateTime(at.year, at.month, at.day, at.hour, at.minute);
  }

  Future<SharedPreferences> show(WidgetTester tester, DateTime start) async {
    SharedPreferences.setMockInitialValues({
      'outageStartedAt': start.toUtc().toIso8601String(),
    });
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
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    return SharedPreferences.getInstance();
  }

  /// Opens the correction, types [day] into the date picker and keeps the
  /// time it offers.
  Future<void> correctTo(WidgetTester tester, DateTime day) async {
    await tester.tap(find.text('Anderer Zeitpunkt'));
    await tester.pumpAndSettle();
    expect(find.text('Seit wann ist der Strom weg?'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      DateFormat('dd.MM.yyyy').format(day),
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  testWidgets('the day chosen is the day the clock starts on', (tester) async {
    final start = anHourAgo();
    final prefs = await show(tester, start);
    final dayBefore = DateTime(start.year, start.month, start.day - 1);

    await correctTo(tester, dayBefore);

    final stored = DateTime.parse(
      prefs.getString('outageStartedAt')!,
    ).toLocal();
    expect(
      stored,
      DateTime(
        dayBefore.year,
        dayBefore.month,
        dayBefore.day,
        start.hour,
        start.minute,
      ),
    );
    // Over a day: the refrigerator's four hours are long gone.
    expect(find.text('Verderbliches entsorgen'), findsWidgets);
  });

  testWidgets('"running since" names the day, today too', (tester) async {
    final start = anHourAgo();
    await show(tester, start);

    expect(
      find.textContaining(DateFormat.MEd('de').format(start)),
      findsOneWidget,
    );
  });
}
