import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/first_aid/application/step_speech.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/household/application/swedish_counties.dart';
import 'package:preppsuite_flutter/features/household/presentation/profile_setup_screen.dart';
import 'package:preppsuite_flutter/features/phrasebook/presentation/phrase_display.dart';
import 'package:preppsuite_flutter/features/settings/presentation/my_region_card.dart';
import 'package:preppsuite_flutter/features/settings/presentation/swedish_county_field.dart';
import 'package:preppsuite_flutter/features/settings/presentation/warning_readiness_card.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_providers.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_sync_controller.dart';
import 'package:preppsuite_flutter/features/warnings/presentation/warning_list_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'accessibility.dart';
import 'fake_warning_sync.dart';

class _Recording extends HouseholdProfileController {
  _Recording(this.initial);

  final HouseholdProfile? initial;
  HouseholdProfile? created;
  HouseholdProfile? saved;

  @override
  Future<HouseholdProfile?> build() async => initial;

  @override
  Future<HouseholdProfile> create({
    required String name,
    required String countryCode,
    String? regionKey,
    int personCount = 1,
    int children = 0,
    int dogs = 0,
    int cats = 0,
  }) async => created = HouseholdProfile(
    id: 'h',
    name: name,
    countryCode: countryCode,
    regionKey: regionKey,
  );

  @override
  Future<void> save(HouseholdProfile profile) async => saved = profile;
}

/// A device with a voice for every language it is asked about.
class _EveryVoice implements StepSpeech {
  @override
  Future<bool> isAvailable(String languageCode) async => true;

  @override
  Future<void> speak(String text, {required String languageCode}) async {}

  @override
  Future<void> stop() async {}
}

/// What a Swedish household sets, and what it reads (#531).
void main() {
  final de = lookupAppLocalizations(const Locale('de'));

  setUp(() => SharedPreferences.setMockInitialValues({}));

  HouseholdProfile household(String country, [String? region]) =>
      HouseholdProfile(
        id: 'h',
        name: 'Test',
        countryCode: country,
        regionKey: region,
      );

  Future<_Recording> pump(
    WidgetTester tester,
    Widget child, {
    HouseholdProfile? initial,
    List<Warning> warnings = const [],
  }) async {
    final controller = _Recording(initial);
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          householdProfileProvider.overrideWith(() => controller),
          warningSyncControllerProvider.overrideWith2(FakeWarningSync.new),
          allWarningsProvider.overrideWith((ref) => Stream.value(warnings)),
          phraseSpeechProvider.overrideWithValue(_EveryVoice()),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  Future<void> choose(WidgetTester tester, String from, String to) async {
    await tester.tap(find.text(from).last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(to).last,
      60,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(to).last);
    await tester.pumpAndSettle();
  }

  group('the county', () {
    testWidgets('is asked for when a household in Sweden is set up', (
      tester,
    ) async {
      final controller = await pump(
        tester,
        const ProfileSetupScreen(initialCountryCode: 'SE'),
      );
      expect(find.text(de.regionKeyLabel), findsNothing);
      await tester.enterText(find.byType(TextFormField).first, 'Muster');
      await choose(tester, de.swedishCountyAll, 'Skåne län');
      await tester.tap(find.text(de.profileSetupSubmit));
      await tester.pumpAndSettle();

      expect(controller.created!.regionKey, 'SE-12');
    });

    testWidgets('may be left out', (tester) async {
      final controller = await pump(
        tester,
        const ProfileSetupScreen(initialCountryCode: 'SE'),
      );
      await tester.enterText(find.byType(TextFormField).first, 'Muster');
      await tester.tap(find.text(de.profileSetupSubmit));
      await tester.pumpAndSettle();

      expect(controller.created!.countryCode, 'SE');
      expect(controller.created!.regionKey, isNull);
    });

    testWidgets('every one can be chosen', (tester) async {
      final chosen = <SwedishCounty?>[];
      await pump(
        tester,
        Scaffold(
          body: SwedishCountyField(county: null, onChanged: chosen.add),
        ),
      );
      await choose(tester, de.swedishCountyAll, 'Örebro län');
      expect(chosen.single!.number, '18');
      expect(swedishCounties, hasLength(21));
      expect({for (final county in swedishCounties) county.key}.length, 21);
    });

    Future<_Recording> edit(WidgetTester tester, HouseholdProfile of) async {
      final controller = await pump(
        tester,
        Scaffold(
          body: MyRegionCard(profile: of, l10n: de),
        ),
        initial: of,
      );
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      return controller;
    }

    Future<void> save(WidgetTester tester) async {
      await tester.tap(find.text(de.saveButton));
      await tester.pumpAndSettle();
    }

    testWidgets('is named in the settings and changed there', (tester) async {
      final controller = await edit(tester, household('SE', 'SE-03'));
      expect(find.text('Uppsala län'), findsWidgets);
      expect(find.textContaining('SE-03'), findsNothing);

      await choose(tester, 'Uppsala län', 'Hallands län');
      await save(tester);
      expect(controller.saved!.regionKey, 'SE-13');
    });

    testWidgets('a German key does not move to Sweden, nor a county back', (
      tester,
    ) async {
      final toSweden = await edit(tester, household('DE', '03101'));
      await choose(tester, 'Deutschland', 'Schweden');
      await save(tester);
      expect(toSweden.saved!.countryCode, 'SE');
      expect(toSweden.saved!.regionKey, isNull);

      final toGermany = await edit(tester, household('SE', 'SE-12'));
      await choose(tester, 'Schweden', 'Deutschland');
      await save(tester);
      expect(toGermany.saved!.countryCode, 'DE');
      expect(toGermany.saved!.regionKey, isNull);
    });
  });

  group('the warnings', () {
    Warning vma({String? region = 'SE-12'}) => Warning(
      source: 'krisinformation',
      externalId: 'SRCAP20260827211643I',
      countryCode: 'SE',
      regionKey: region,
      severity: 'severe',
      eventType: 'VMA',
      headline: 'Viktigt meddelande till allmänheten i Skåne län',
      description: 'Kraftig rök. Gå inomhus.',
      areaDescription: 'Skåne län',
      senderContact: 'Sveriges Radio',
      effective: DateTime.now().subtract(const Duration(hours: 1)),
      sent: DateTime.now().subtract(const Duration(hours: 1)),
      updatedAt: DateTime.now(),
      notified: true,
    );

    Widget list(HouseholdProfile profile) =>
        WarningListScreen(profile: profile, now: DateTime(2026, 5, 20));

    testWidgets('an empty list is empty of both, and says where they come '
        'from', (tester) async {
      const quiet =
          'Aktuell keine Wetterwarnungen und keine VMA für dein Land.';
      final now = DateTime(2026, 5, 20).toUtc();
      final earlier = now.subtract(const Duration(hours: 3));

      // Not while one of the two has not been heard from for hours.
      SharedPreferences.setMockInitialValues({
        'warningPollLastComplete.krisinformation': earlier.toIso8601String(),
        'warningPollLastComplete.meteoalarm': now.toIso8601String(),
      });
      await pump(tester, list(household('SE')));
      expect(find.text(quiet), findsNothing);

      SharedPreferences.setMockInitialValues({
        'warningPollLastComplete.krisinformation': now.toIso8601String(),
        'warningPollLastComplete.meteoalarm': now.toIso8601String(),
      });
      await pump(tester, list(household('SE')));

      expect(find.text(quiet), findsOneWidget);
      expect(find.text('Wetterwarnungen und VMA'), findsOneWidget);
      expect(find.text('Nur Wetterwarnungen'), findsNothing);
      expect(find.text('Krisinformation.se öffnen'), findsOneWidget);
      await expectAccessible(tester);
    });

    testWidgets('a message names its source, its county and why it is here', (
      tester,
    ) async {
      final warning = vma();
      await pump(tester, list(household('SE', 'SE-12')), warnings: [warning]);
      await tester.tap(find.text(warning.headline));
      await tester.pumpAndSettle();

      expect(find.text('Kraftig rök. Gå inomhus.'), findsOneWidget);
      expect(
        find.textContaining('Krisinformation.se (Schweden)'),
        findsOneWidget,
      );
      expect(find.text('Sie betrifft dein Län.'), findsOneWidget);
      // No German or English voice reads Swedish.
      expect(find.text(de.warningReadAloud), findsNothing);
    });

    testWidgets('without a county the text does not speak of Germany', (
      tester,
    ) async {
      for (final (region, text) in [
        ('SE-12', de.warningRelevanceNoCounty),
        (null, de.warningRelevanceWholeCountry),
      ]) {
        final warning = vma(region: region);
        await pump(tester, list(household('SE')), warnings: [warning]);
        await tester.tap(find.text(warning.headline));
        await tester.pumpAndSettle();
        expect(find.text(text), findsOneWidget);
        expect(find.textContaining('Deutschland'), findsNothing);
        expect(find.textContaining('bundesweit'), findsNothing);
      }
    });

    testWidgets('a feed that did not answer is named on its own', (
      tester,
    ) async {
      const attempt = '2026-12-27T08:00:00.000Z';
      SharedPreferences.setMockInitialValues({
        'warningPollLastAttempt': attempt,
        'warningPollLastComplete.krisinformation': '2026-12-27T06:00:00.000Z',
        'warningPollLastComplete.meteoalarm': attempt,
      });
      await pump(
        tester,
        Scaffold(
          body: WarningReadinessCard(
            profile: household('SE'),
            l10n: de,
            onManagePlaces: () {},
          ),
        ),
      );

      expect(find.text('Teilweise nicht erreichbar'), findsOneWidget);
      expect(find.text(de.warningSourceLaggingKrisinformation), findsOneWidget);
      expect(find.textContaining('BBK'), findsNothing);
    });
  });

  testWidgets('the setup survives twice the font size', (tester) async {
    useLargeText(tester);
    await pump(tester, const ProfileSetupScreen(initialCountryCode: 'SE'));
  });
}
