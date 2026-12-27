import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_providers.dart';
import 'package:preppsuite_flutter/features/warnings/presentation/warning_list_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';

import 'accessibility.dart';

import 'package:preppsuite_flutter/features/warnings/application/warning_sync_controller.dart';

import 'fake_warning_sync.dart';

void main() {
  HouseholdProfile profile(String countryCode) => HouseholdProfile(
    id: 'household-1',
    name: 'Testhaushalt',
    countryCode: countryCode,
  );

  Future<void> pumpScreen(WidgetTester tester, String countryCode) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // The screen keeps the poll alive; this one fetches nothing.
          warningSyncControllerProvider.overrideWith2(FakeWarningSync.new),
          // Served as a plain value rather than a drift stream: a real one
          // never settles inside a widget test.
          allWarningsProvider.overrideWith((ref) => Stream.value(const [])),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          // Away from the warning day, so this stays a test about the
          // NINA advisory and not about what else the screen shows.
          home: WarningListScreen(
            profile: profile(countryCode),
            now: DateTime(2026, 5, 20),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a German household is pointed at NINA', (tester) async {
    // The honest version of "we do not do push": the BBK's own app is
    // faster than this one can be, and saying so beats being quietly
    // slower.
    await pumpScreen(tester, 'DE');

    expect(find.textContaining('NINA'), findsOneWidget);
  });

  testWidgets('a household outside Germany is not', (tester) async {
    // NINA covers Germany only. Recommending a German federal app to an
    // Austrian household would be wrong, not merely useless.
    await pumpScreen(tester, 'AT');

    expect(find.textContaining('NINA'), findsNothing);
  });

  group('outside Germany (#524)', () {
    testWidgets('the empty list is empty of weather warnings, and says who '
        'warns of the rest', (tester) async {
      for (final (country, service) in [
        ('CH', 'Alertswiss'),
        ('NL', 'NL-Alert'),
      ]) {
        await pumpScreen(tester, country);

        expect(
          find.text('Aktuell keine Wetterwarnungen für dein Land.'),
          findsOneWidget,
        );
        expect(
          find.text('Aktuell keine Warnungen für deine Region.'),
          findsNothing,
        );
        expect(find.text('Nur Wetterwarnungen'), findsOneWidget);
        expect(find.text('$service öffnen'), findsOneWidget);
      }
    });

    testWidgets('without a verified page there is the sentence alone', (
      tester,
    ) async {
      await pumpScreen(tester, 'PL');

      expect(find.text('Nur Wetterwarnungen'), findsOneWidget);
      expect(find.byIcon(Icons.open_in_new), findsNothing);
    });

    testWidgets('a household in Germany sees none of it', (tester) async {
      await pumpScreen(tester, 'DE');

      expect(
        find.text('Aktuell keine Warnungen für deine Region.'),
        findsOneWidget,
      );
      expect(find.text('Nur Wetterwarnungen'), findsNothing);
      expect(find.byIcon(Icons.open_in_new), findsNothing);
    });

    testWidgets('the card meets the accessibility guidelines', (tester) async {
      await pumpScreen(tester, 'CH');
      await expectAccessible(tester);
    });

    testWidgets('and survives twice the font size', (tester) async {
      useLargeText(tester);
      await pumpScreen(tester, 'CH');
    });
  });

  testWidgets('the NINA hint meets the accessibility guidelines', (
    tester,
  ) async {
    await pumpScreen(tester, 'DE');
    await expectAccessible(tester);
  });

  testWidgets('the NINA hint survives twice the font size', (
    tester,
  ) async {
    useLargeText(tester);
    await pumpScreen(tester, 'DE');
  });
}
