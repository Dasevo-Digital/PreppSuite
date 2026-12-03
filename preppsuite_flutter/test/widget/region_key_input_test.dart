import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/household/presentation/profile_setup_screen.dart';
import 'package:preppsuite_flutter/features/settings/presentation/additional_regions_card.dart';
import 'package:preppsuite_flutter/features/settings/presentation/my_region_card.dart';
import 'package:preppsuite_flutter/features/settings/presentation/region_key_field.dart';
import 'package:preppsuite_flutter/features/warnings/application/dwd_areas.dart';
import 'package:preppsuite_flutter/features/warnings/application/dwd_areas_provider.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'accessibility.dart';

/// Records what the screens hand over instead of writing it anywhere.
class _Recording extends HouseholdProfileController {
  _Recording(this.initial);

  final HouseholdProfile? initial;
  HouseholdProfile? created;
  HouseholdProfile? saved;
  WarningRegion? added;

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
  }) async {
    return created = HouseholdProfile(
      id: 'household-1',
      name: name,
      countryCode: countryCode,
      regionKey: regionKey,
      personCount: personCount,
      children: children,
      dogs: dogs,
      cats: cats,
    );
  }

  @override
  Future<void> save(HouseholdProfile profile) async => saved = profile;

  @override
  Future<void> addRegion(WarningRegion region) async => added = region;
}

/// The three fields a region key is typed into read it the same way, and
/// take it in the forms in which it is found (#433).
void main() {
  final areas = DwdAreas.parse(
    File('assets/dwd_warncells.csv').readAsStringSync(),
  );
  final de = lookupAppLocalizations(const Locale('de'));

  /// What the info under the field asked the browser to open.
  final opened = <Uri>[];
  var browserOpens = true;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    opened.clear();
    browserOpens = true;
  });

  HouseholdProfile profile({String? regionKey}) => HouseholdProfile(
    id: 'h1',
    name: 'Test',
    countryCode: 'DE',
    regionKey: regionKey,
  );

  Future<_Recording> pump(
    WidgetTester tester,
    Widget Function(BuildContext context) child, {
    HouseholdProfile? initial,
    Size size = const Size(500, 1400),
  }) async {
    final controller = _Recording(initial);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          householdProfileProvider.overrideWith(() => controller),
          dwdAreasProvider.overrideWith((ref) async => areas),
          registerLauncherProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return browserOpens;
          }),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: Builder(builder: child)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  // ---- the household setup ----

  Finder setupKeyField() =>
      find.widgetWithText(TextFormField, de.regionKeyLabel);

  Future<_Recording> setUpWith(WidgetTester tester, String typed) async {
    final controller = await pump(
      tester,
      (_) => const ProfileSetupScreen(),
    );
    await tester.enterText(find.byType(TextFormField).first, 'Familie Muster');
    await tester.enterText(setupKeyField(), typed);
    await tester.pumpAndSettle();
    final submit = find.widgetWithText(FilledButton, de.profileSetupSubmit);
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    return controller;
  }

  group('the household setup', () {
    for (final typed in ['02 0 00 000', '02000000', '020000000000']) {
      testWidgets('takes "$typed" as Hamburg', (tester) async {
        final controller = await setUpWith(tester, typed);
        expect(controller.created?.regionKey, '02000');
      });
    }

    testWidgets('names the district while a long key is typed', (
      tester,
    ) async {
      await pump(tester, (_) => const ProfileSetupScreen());
      await tester.enterText(setupKeyField(), '03 3 53 0');
      await tester.pumpAndSettle();
      expect(find.text('Kreis Harburg · Niedersachsen'), findsOneWidget);
    });

    testWidgets('refuses a postcode with the postcode hint', (tester) async {
      final controller = await setUpWith(tester, '21073');
      expect(controller.created, isNull);
      expect(find.text(de.regionKeyUnknown), findsOneWidget);
    });

    testWidgets('refuses a key of the wrong length as such', (tester) async {
      final controller = await setUpWith(tester, '0200000');
      expect(controller.created, isNull);
      expect(find.text(de.settingsRegionKeyInvalid), findsOneWidget);
    });
  });

  // ---- "Meine Region" ----

  Widget myRegion(BuildContext context, HouseholdProfile shown) =>
      MyRegionCard(profile: shown, l10n: AppLocalizations.of(context)!);

  Future<_Recording> editMyRegion(
    WidgetTester tester, {
    String? stored,
    String? typed,
  }) async {
    final shown = profile(regionKey: stored);
    final controller = await pump(
      tester,
      (context) => myRegion(context, shown),
      initial: shown,
    );
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    if (typed != null) {
      await tester.enterText(
        find.widgetWithText(TextFormField, de.regionKeyLabel),
        typed,
      );
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text(de.saveButton));
    await tester.pumpAndSettle();
    return controller;
  }

  group('"Meine Region"', () {
    for (final typed in ['02 0 00 0000 000', '02000000', '02.000']) {
      testWidgets('takes "$typed" as Hamburg', (tester) async {
        final controller = await editMyRegion(tester, typed: typed);
        expect(controller.saved?.regionKey, '02000');
      });
    }

    testWidgets('leaves a stored twelve-digit key as it was', (tester) async {
      final controller = await editMyRegion(tester, stored: '031010000000');
      expect(controller.saved?.regionKey, '031010000000');
    });

    testWidgets('refuses a postcode with the postcode hint', (tester) async {
      final controller = await editMyRegion(tester, typed: '21 073');
      expect(controller.saved, isNull);
      expect(find.text(de.regionKeyUnknown), findsOneWidget);
    });

    testWidgets('an empty field still clears the region', (tester) async {
      final controller = await editMyRegion(
        tester,
        stored: '03101',
        typed: '',
      );
      expect(controller.saved, isNotNull);
      expect(controller.saved!.regionKey, isNull);
    });
  });

  // ---- "Weitere Orte" ----

  Future<_Recording> addPlace(WidgetTester tester, String typed) async {
    final shown = profile(regionKey: '03101');
    final controller = await pump(
      tester,
      (context) => AdditionalRegionsCard(
        profile: shown,
        l10n: AppLocalizations.of(context)!,
      ),
      initial: shown,
    );
    await tester.tap(find.text(de.settingsAddRegionButton));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, de.settingsKreisSchluesselLabel),
      typed,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, de.settingsAddRegionButton),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  group('"Weitere Orte"', () {
    // It took only exactly five digits, not even the twelve the other
    // two fields took.
    for (final (typed, district) in [
      ('020000000000', '02000'),
      ('02 0 00 000', '02000'),
      ('03 3 53', '03353'),
      ('09779139', '09779'),
    ]) {
      testWidgets('takes "$typed" as $district', (tester) async {
        final controller = await addPlace(tester, typed);
        expect(
          controller.added,
          WarningRegion(kind: WarningRegionKind.kreis, value: district),
        );
        expect(controller.added?.value, district);
      });
    }

    testWidgets('refuses a postcode with the postcode hint', (tester) async {
      final controller = await addPlace(tester, '21073');
      expect(controller.added, isNull);
      expect(find.text(de.regionKeyUnknown), findsOneWidget);
    });

    testWidgets('refuses a key of the wrong length as such', (tester) async {
      final controller = await addPlace(tester, '0335');
      expect(controller.added, isNull);
      expect(find.text(de.settingsRegionKeyInvalid), findsOneWidget);
    });
  });

  // ---- a place found by its name ----

  /// Opens the screen or dialog and returns the field the key goes in.
  final screens = <String, Future<Finder> Function(WidgetTester tester)>{
    'the household setup': (tester) async {
      await pump(tester, (_) => const ProfileSetupScreen());
      await tester.enterText(
        find.byType(TextFormField).first,
        'Familie Muster',
      );
      return setupKeyField();
    },
    '"Meine Region"': (tester) async {
      final shown = profile(regionKey: '03101');
      await pump(tester, (context) => myRegion(context, shown), initial: shown);
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      return find.widgetWithText(TextFormField, de.regionKeyLabel);
    },
    '"Weitere Orte"': (tester) async {
      final shown = profile(regionKey: '03101');
      await pump(
        tester,
        (context) => AdditionalRegionsCard(
          profile: shown,
          l10n: AppLocalizations.of(context)!,
        ),
        initial: shown,
      );
      await tester.tap(find.text(de.settingsAddRegionButton));
      await tester.pumpAndSettle();
      return find.widgetWithText(
        TextFormField,
        de.settingsKreisSchluesselLabel,
      );
    },
  };

  /// Saves whatever the screen holds, the way its own button does.
  Future<void> save(WidgetTester tester) async {
    final button = find
        .ancestor(
          of: find.textContaining(
            RegExp(
              '^(${de.profileSetupSubmit}|${de.saveButton}|'
              '${de.settingsAddRegionButton})\$',
            ),
          ),
          matching: find.byType(FilledButton),
        )
        .last;
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  String? stored(_Recording controller) =>
      controller.created?.regionKey ??
      controller.saved?.regionKey ??
      controller.added?.value;

  String fieldText(WidgetTester tester, Finder field) =>
      tester.widget<TextFormField>(field).controller!.text;

  Future<void> pick(WidgetTester tester, String name) async {
    final tile = find.widgetWithText(ListTile, name);
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }

  for (final MapEntry(key: screen, value: open) in screens.entries) {
    group(screen, () {
      testWidgets('offers both Harburgs and the one in Schwaben, each placed', (
        tester,
      ) async {
        final field = await open(tester);
        await tester.enterText(field, 'Harburg');
        await tester.pumpAndSettle();

        expect(find.text('Hamburg-Harburg'), findsOneWidget);
        expect(find.text('→ Hamburg (02000)'), findsOneWidget);
        expect(find.text('Kreis Harburg'), findsOneWidget);
        expect(find.text('Niedersachsen (03353)'), findsOneWidget);
        expect(find.text('Stadt Harburg (Schwaben)'), findsOneWidget);
        expect(
          find.text('→ Kreis Donau-Ries · Bayern (09779)'),
          findsOneWidget,
        );
      });

      testWidgets('a picked place fills in its key, and that is stored', (
        tester,
      ) async {
        final field = await open(tester);
        await tester.enterText(field, 'Harburg');
        await tester.pumpAndSettle();
        await pick(tester, 'Hamburg-Harburg');

        expect(fieldText(tester, field), '02000');
        expect(find.text('Kreis Harburg'), findsNothing, reason: 'list gone');
        expect(find.text('Stadt Hamburg · Hamburg'), findsOneWidget);

        final controller = await _recorded(tester);
        await save(tester);
        expect(stored(controller), '02000');
      });

      testWidgets('a Berlin Ortsteil fills in Berlin', (tester) async {
        final field = await open(tester);
        await tester.enterText(field, 'Adlershof');
        await tester.pumpAndSettle();
        expect(find.text('→ Berlin (11000)'), findsOneWidget);
        await pick(tester, 'Berl. - Adlershof');
        expect(fieldText(tester, field), '11000');
      });

      testWidgets('a name saved without picking a place asks for one', (
        tester,
      ) async {
        final field = await open(tester);
        await tester.enterText(field, 'Harburg');
        await tester.pumpAndSettle();
        final controller = await _recorded(tester);
        await save(tester);
        expect(stored(controller), isNull);
        expect(find.text(de.regionKeyPickSuggestion), findsOneWidget);

        // Picking one answers it, also where a form keeps its errors
        // until it is checked again.
        await pick(tester, 'Hamburg-Harburg');
        expect(find.text(de.regionKeyPickSuggestion), findsNothing);
        await save(tester);
        expect(stored(controller), '02000');
      });

      testWidgets('says so when no place has the name', (tester) async {
        final field = await open(tester);
        await tester.enterText(field, 'Xyzzy');
        await tester.pumpAndSettle();
        expect(find.text(de.regionSearchNone), findsOneWidget);
      });

      testWidgets('reads each suggestion out with where it leads', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final field = await open(tester);
        await tester.enterText(field, 'Harburg');
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel(
            RegExp('Hamburg-Harburg\\s+gehört zu Hamburg, Schlüssel 02000'),
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(
            RegExp('Kreis Harburg\\s+Niedersachsen, Schlüssel 03353'),
          ),
          findsOneWidget,
        );
        handle.dispose();
      });

      testWidgets('the suggestions meet the accessibility guidelines', (
        tester,
      ) async {
        final field = await open(tester);
        await tester.enterText(field, 'Harburg');
        await tester.pumpAndSettle();
        await expectAccessible(tester);
      });

      testWidgets('the suggestions fit a telephone at twice the font size', (
        tester,
      ) async {
        useLargeText(tester);
        await tester.binding.setSurfaceSize(const Size(360, 780));
        final field = await open(tester);
        await tester.binding.setSurfaceSize(const Size(360, 780));
        await tester.pumpAndSettle();
        await tester.enterText(field, 'Harburg');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await pick(tester, 'Hamburg-Harburg');
        expect(fieldText(tester, field), '02000');
        expect(tester.takeException(), isNull);
      });

      // ---- what the key is, and where to look it up ----

      Future<void> unfoldInfo(WidgetTester tester) async {
        final button = find.text(de.regionKeyInfoButton);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      testWidgets('the info says what the key is, and opens nothing', (
        tester,
      ) async {
        await open(tester);
        expect(find.text(de.regionKeyInfoBody), findsNothing);

        await unfoldInfo(tester);
        expect(find.text(de.regionKeyInfoBody), findsOneWidget);
        expect(find.textContaining('Hamburg 02000, Berlin 11000'), findsOne);
        expect(
          find.text('statistikportal.de/de/gemeindeverzeichnis'),
          findsOneWidget,
        );
        expect(opened, isEmpty, reason: 'only a tap on the link opens it');
      });

      testWidgets('a tap on the link opens the official register', (
        tester,
      ) async {
        await open(tester);
        await unfoldInfo(tester);
        final link = find.text('statistikportal.de/de/gemeindeverzeichnis');
        await tester.ensureVisible(link);
        await tester.pumpAndSettle();
        await tester.tap(link);
        await tester.pumpAndSettle();

        // The literal, not RegionKeyInfo.register: a changed link should
        // make this test say so.
        expect(opened, [
          Uri.parse('https://www.statistikportal.de/de/gemeindeverzeichnis'),
        ]);
        expect(find.textContaining('ließ sich nicht öffnen'), findsNothing);
      });

      testWidgets('a browser that does not open names the address', (
        tester,
      ) async {
        browserOpens = false;
        await open(tester);
        await unfoldInfo(tester);
        final link = find.text('statistikportal.de/de/gemeindeverzeichnis');
        await tester.ensureVisible(link);
        await tester.pumpAndSettle();
        await tester.tap(link);
        await tester.pumpAndSettle();
        expect(
          find.text(
            de.regionKeyRegisterOpenFailed(
              'statistikportal.de/de/gemeindeverzeichnis',
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets('the info meets the guidelines and fits a telephone', (
        tester,
      ) async {
        useLargeText(tester);
        await open(tester);
        await tester.binding.setSurfaceSize(const Size(360, 780));
        await tester.pumpAndSettle();
        await unfoldInfo(tester);
        expect(tester.takeException(), isNull);
        await tester.binding.setSurfaceSize(const Size(500, 1400));
        await tester.pumpAndSettle();
        await expectAccessible(tester);
      });
    });
  }

  testWidgets('"Weitere Orte" names a picked place after it, if unnamed', (
    tester,
  ) async {
    final field = await screens['"Weitere Orte"']!(tester);
    await tester.enterText(field, 'Harburg');
    await tester.pumpAndSettle();
    await pick(tester, 'Hamburg-Harburg');
    final controller = await _recorded(tester);
    await save(tester);
    expect(controller.added?.value, '02000');
    expect(controller.added?.label, 'Hamburg-Harburg');
  });

  testWidgets('"Weitere Orte" keeps a name the household gave', (
    tester,
  ) async {
    final field = await screens['"Weitere Orte"']!(tester);
    await tester.enterText(
      find.widgetWithText(TextField, de.settingsRegionLabel),
      'Oma',
    );
    await tester.enterText(field, 'Harburg');
    await tester.pumpAndSettle();
    await pick(tester, 'Kreis Harburg');
    final controller = await _recorded(tester);
    await save(tester);
    expect(controller.added?.value, '03353');
    expect(controller.added?.label, 'Oma');
  });
}

/// The controller the screen under test writes to.
Future<_Recording> _recorded(WidgetTester tester) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
  return container.read(householdProfileProvider.notifier) as _Recording;
}
