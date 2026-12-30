import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/settings_arrival.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/settings/presentation/warning_notification_scope_card.dart';
import 'package:preppsuite_flutter/features/warnings/application/dwd_areas.dart';
import 'package:preppsuite_flutter/features/warnings/application/dwd_areas_provider.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_freshness.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_notification_scope.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_status_store.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_providers.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/categories.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'accessibility.dart';

class _Profile extends HouseholdProfileController {
  _Profile(this.initial);

  final HouseholdProfile initial;

  @override
  Future<HouseholdProfile?> build() async => initial;
}

/// The choice of which warnings ring (#546).
void main() {
  final areas = DwdAreas.parse('''
# name;district;state
Stadt Braunschweig;03101;NI
Kreis Goslar;03153;NI
Stadt Hamburg;02000;HH
''');

  HouseholdProfile household({
    String country = 'DE',
    String? region = '03101',
    List<WarningRegion> extra = const [],
  }) => HouseholdProfile(
    id: 'h',
    name: 'Test',
    countryCode: country,
    regionKey: region,
    extraRegions: extra,
  );

  Future<void> show(
    WidgetTester tester,
    HouseholdProfile profile, {
    Map<String, Object> settings = const {'notificationsEnabled': true},
    Locale locale = const Locale('de'),
    List<Warning> warnings = const [],
    Duration? askedAgo = const Duration(minutes: 5),
  }) async {
    SharedPreferences.setMockInitialValues(settings);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          activeWarningsProvider.overrideWith((ref) => Stream.value(warnings)),
          warningPollStatusProvider.overrideWith(
            (ref) async => WarningPollStatus(
              sourceComplete: {
                if (askedAgo != null)
                  'bbk': DateTime.now().toUtc().subtract(askedAgo),
              },
            ),
          ),
          dwdAreasProvider.overrideWith((ref) async => areas),
          householdProfileProvider.overrideWith(() => _Profile(profile)),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Builder(
                builder: (context) => WarningNotificationScopeCard(
                  // As the page was opened, before the place was set.
                  profile: household(region: null),
                  l10n: AppLocalizations.of(context)!,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<WarningNotificationScope> stored() =>
      const WarningNotificationScopeStore().load();

  testWidgets('only the city, from "severe" up', (tester) async {
    await show(tester, household());
    expect(
      tester.widget<RadioGroup<bool>>(find.byType(RadioGroup<bool>)).groupValue,
      isTrue,
      reason: 'as it was before there was a choice',
    );

    await tester.tap(find.text('Nur Stadt Braunschweig'));
    await tester.pumpAndSettle();
    expect((await stored()).ownState, isFalse);

    await tester.tap(find.text('Mäßig'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Schwer').last);
    await tester.pumpAndSettle();
    expect(
      await stored(),
      const WarningNotificationScope(
        minimum: WarningSeverity.severe,
        ownState: false,
      ),
    );

    await tester.tap(find.text('Stadt Braunschweig und Niedersachsen'));
    await tester.pumpAndSettle();
    expect((await stored()).ownState, isTrue);
    expect((await stored()).minimum, WarningSeverity.severe);
  });

  testWidgets('the followed places by name, where there are any', (
    tester,
  ) async {
    await show(tester, household());
    expect(find.text('Auch weitere Orte'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await show(
      tester,
      household(
        extra: const [
          WarningRegion(
            kind: WarningRegionKind.kreis,
            value: '03153',
            label: 'Oma',
          ),
          WarningRegion(kind: WarningRegionKind.bundesland, value: 'TH'),
        ],
      ),
    );
    expect(find.text('Oma, Thüringen'), findsOneWidget);
    await tester.tap(find.text('Auch weitere Orte'));
    await tester.pumpAndSettle();
    expect((await stored()).followedPlaces, isFalse);
  });

  testWidgets('hazards at home are the exception from the level, by default '
      '(#556)', (tester) async {
    const label = 'Gefahrenmeldungen für Stadt Braunschweig immer melden';
    await show(tester, household());
    expect(
      tester
          .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, label))
          .value,
      isTrue,
    );
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    expect((await stored()).ownHazards, isFalse);

    // From the lowest level up there is nothing to make one from.
    await tester.tap(find.text('Mäßig'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gering').last);
    await tester.pumpAndSettle();
    expect(find.text(label), findsNothing);
  });

  testWidgets('without a main place it says so, and where to set one', (
    tester,
  ) async {
    await show(tester, household(region: null));
    expect(find.textContaining('Dein Hauptort fehlt noch'), findsOneWidget);
    expect(find.byType(RadioGroup<bool>), findsNothing);
    await tester.tap(find.text('Warnorte verwalten'));
    await tester.pumpAndSettle();
    expect(find.text('Meine Warnorte'), findsOneWidget);
  });

  testWidgets('a city that is its Land, and another country: the level alone', (
    tester,
  ) async {
    for (final profile in [
      household(region: '02000'),
      household(country: 'AT', region: null),
    ]) {
      await show(tester, profile);
      expect(find.byType(RadioGroup<bool>), findsNothing);
      expect(find.textContaining('Hauptort'), findsNothing);
      expect(
        find.text('Gefahrenmeldungen für Stadt Hamburg immer melden'),
        profile.countryCode == 'DE' ? findsOneWidget : findsNothing,
      );
      expect(find.text('Mäßig'), findsOneWidget);
      expect(
        find.textContaining('ganz Deutschland'),
        profile.countryCode == 'DE' ? findsOneWidget : findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('how many of those in force would have rung (#557)', (
    tester,
  ) async {
    final at = DateTime.utc(2026, 12, 30, 12);
    Warning warning(
      String id,
      String? region,
      String severity, {
      String source = 'meteoalarm',
      String? messageType,
    }) => Warning(
      source: source,
      externalId: id,
      countryCode: 'DE',
      regionKey: region,
      severity: severity,
      messageType: messageType,
      eventType: 'Sturm',
      headline: 'Sturm',
      effective: at,
      sent: at,
      updatedAt: at,
      notified: true,
    );
    await show(
      tester,
      household(),
      warnings: [
        // One message with two areas is one warning.
        warning('a#1', '03101', 'severe'),
        warning('a#2', '03153', 'severe'),
        warning('b#1', '03153', 'moderate'),
        warning('c#1', '03101', 'minor'),
        // For somewhere else, and one that is over.
        warning('d#1', 'BY', 'extreme'),
        warning(
          'mow.DE-NI-1',
          '03101',
          'minor',
          source: 'bbk',
          messageType: 'Cancel',
        ),
      ],
    );
    const running = 'Zurzeit laufen 3 Warnungen für deine Orte.';
    expect(
      find.text('$running Mit dieser Auswahl hätten sich 2 davon gemeldet.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Nur Stadt Braunschweig'));
    await tester.pumpAndSettle();
    expect(
      find.text('$running Mit dieser Auswahl hätte sich eine davon gemeldet.'),
      findsOneWidget,
    );
  });

  testWidgets('says nothing of the kind while nobody has asked (#557)', (
    tester,
  ) async {
    final line = find.textContaining('Zurzeit');
    await show(tester, household());
    expect(line, findsOneWidget);
    // Never yet, and not since yesterday: no all-clear from that.
    for (final ago in [null, const Duration(days: 1)]) {
      await tester.pumpWidget(const SizedBox());
      await show(tester, household(), askedAgo: ago);
      expect(line, findsNothing, reason: '$ago');
    }
  });

  testWidgets('says that it does nothing while notifications are off', (
    tester,
  ) async {
    await show(tester, household(), settings: const {});
    expect(
      find.textContaining('Schalte oben die Benachrichtigungen ein'),
      findsOneWidget,
    );
  });

  testWidgets('shows what another device or a backup brought', (tester) async {
    await show(tester, household());
    await const WarningNotificationScopeStore().save(
      const WarningNotificationScope(ownState: false),
    );
    announceSettingsArrival();
    await tester.pumpAndSettle();
    expect(
      tester.widget<RadioGroup<bool>>(find.byType(RadioGroup<bool>)).groupValue,
      isFalse,
    );
  });

  for (final language in ['de', 'en', 'es']) {
    testWidgets('fits a telephone at twice the font size ($language)', (
      tester,
    ) async {
      useLargeText(tester);
      await show(
        tester,
        household(
          extra: const [
            WarningRegion(kind: WarningRegionKind.kreis, value: '03153'),
          ],
        ),
        locale: Locale(language),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
