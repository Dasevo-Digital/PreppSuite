import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/portable_data.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/household/application/left_households.dart';
import 'package:preppsuite_flutter/features/household/presentation/setup_choice_screen.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/household_file.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'accessibility.dart';

class _NoProfile extends HouseholdProfileController {
  @override
  Future<HouseholdProfile?> build() async => null;

  @override
  Future<HouseholdProfile> create({
    required String name,
    required String countryCode,
    String? regionKey,
    int personCount = 1,
    int children = 0,
    int dogs = 0,
    int cats = 0,
  }) async => HouseholdProfile(
    id: 'household-1',
    name: name,
    countryCode: countryCode,
    regionKey: regionKey,
    personCount: personCount,
    children: children,
    dogs: dogs,
    cats: cats,
  );

  @override
  Future<void> adopt(HouseholdProfile profile) async => adopted = profile;

  /// The profile handed over with an id of its own.
  HouseholdProfile? adopted;

  @override
  Future<void> forget() async {}
}

/// The first question the app asks, and the one it never used to.
///
/// Setting up was a single form written when one household meant one
/// device. On the second device that form quietly makes a *second*
/// household: a new id, and because every table is partitioned by it, the
/// two can never merge. Everything here exists to stop somebody walking
/// into that.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<_NoProfile> show(
    WidgetTester tester, {
    List<LeftHousehold> left = const [],
  }) async {
    final controller = _NoProfile();
    await tester.binding.setSurfaceSize(const Size(500, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          householdProfileProvider.overrideWith(() => controller),
          leftHouseholdsProvider.overrideWith((_) async => left),
        ],
        child: const MaterialApp(
          locale: Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SetupChoiceScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  // A folder in the clear takes no health data (#428), and the form says
  // so before a card is typed in on a device that joins one.
  group('joining a folder', () {
    final l10n = lookupAppLocalizations(const Locale('de'));
    HouseholdFile file({bool sealed = false}) => HouseholdFile(
      householdId: 'household-1',
      name: 'Familie Weber',
      countryCode: 'DE',
      createdAt: DateTime.utc(2026),
      vault: sealed ? VaultParameters.testing : null,
      check: sealed ? 'check' : null,
    );
    const note = 'Notfallkarten und Medikamente in Gebrauch';

    test('an empty folder, founded in the clear, says what stays out', () {
      final intro = folderSetupIntro(l10n, null);
      expect(intro, startsWith(l10n.setupFolderEmpty));
      expect(intro, contains(note));
    });

    test('a folder in the clear says it too', () {
      final intro = folderSetupIntro(l10n, file());
      expect(intro, contains('Familie Weber'));
      expect(intro, contains(note));
    });

    test('a sealed folder carries them, and says nothing of it', () {
      expect(folderSetupIntro(l10n, file(sealed: true)), isNot(contains(note)));
    });
  });

  testWidgets('joining is offered before creating is done', (tester) async {
    await show(tester);

    expect(find.text('Neuen Haushalt anlegen'), findsOneWidget);
    expect(find.text('Gemeinsamen Ordner wählen'), findsOneWidget);
    expect(find.text('Von einem anderen Gerät übernehmen'), findsOneWidget);
  });

  testWidgets('a data folder out of reach comes before the question (#496)', (
    tester,
  ) async {
    // A folder of its own that names a place which is not there.
    final workspace = Directory.systemTemp.createTempSync('setup');
    addTearDown(() => workspace.deleteSync(recursive: true));
    addTearDown(resetPortableData);
    Directory('${workspace.path}/einstellungen.json').createSync();
    await tester.runAsync(
      () => startPortableData(
        environment: {portableEnvironmentVariable: workspace.path},
        installationDirectory: () async => workspace,
      ),
    );

    await show(tester);

    expect(find.text('Der gewählte Datenordner fehlt'), findsOneWidget);
    expect(find.textContaining(workspace.path), findsOneWidget);
  });

  group('entries without a profile (#480)', () {
    final left = [
      LeftHousehold(
        id: 'left-1',
        entries: 42,
        lastChange: DateTime.utc(2026, 12, 20, 12),
      ),
      LeftHousehold(
        id: 'left-2',
        entries: 1,
        lastChange: DateTime.utc(2025, 1, 2, 12),
      ),
    ];

    testWidgets('are offered before anything else', (tester) async {
      await show(tester, left: left);

      final offers = find.text('Haushalt auf diesem Gerät übernehmen');
      expect(offers, findsNWidgets(2));
      expect(find.textContaining('noch 42 Einträge'), findsOneWidget);
      expect(find.textContaining('20. Dez. 2026'), findsOneWidget);
      expect(find.textContaining('noch 1 Eintrag'), findsOneWidget);
      expect(
        tester.getTopLeft(find.textContaining('noch 42 Einträge')).dy,
        lessThan(tester.getTopLeft(find.textContaining('noch 1 Eintrag')).dy),
      );
      // A new household is still to be had, but "no data of its own yet"
      // is not true here.
      expect(find.text('Neuen Haushalt anlegen'), findsOneWidget);
      expect(
        find.textContaining(
          'noch keine eigenen Daten',
          skipOffstage: false,
        ),
        findsNothing,
      );
      await expectAccessible(tester);
    });

    testWidgets('come back under the id they carry', (tester) async {
      final controller = await show(tester, left: left);

      await tester.tap(find.textContaining('noch 42 Einträge'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Die Einträge sind noch da'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Haushalt übernehmen'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Haushalt übernehmen'));
      await tester.pumpAndSettle();

      expect(controller.adopted?.id, 'left-1');
      expect(controller.adopted?.name, 'Wiederhergestellter Haushalt');
      expect(find.text('Name des Haushalts'), findsNothing);
      expect(
        find.text('Haushalt mit 42 Einträgen übernommen.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('it says why two households cannot be merged later', (
    tester,
  ) async {
    await show(tester);

    // The whole point of the screen: somebody who starts a second
    // household here has no way back, and has to be told before, not
    // after.
    expect(
      find.textContaining('nie wieder vereinigen'),
      findsOneWidget,
    );
    // Below the fold since the restore route joined the list, so the
    // list has to be taken there -- it is still the last word on the
    // screen, which is where a footnote belongs.
    await tester.scrollUntilVisible(
      find.textContaining('noch keine eigenen Daten'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('noch keine eigenen Daten'),
      findsOneWidget,
    );
  });

  testWidgets('the new-household route still leads to the old form', (
    tester,
  ) async {
    await show(tester);

    await tester.tap(find.text('Neuen Haushalt anlegen'));
    await tester.pumpAndSettle();

    expect(find.text('Name des Haushalts'), findsOneWidget);
  });

  testWidgets('the scan route asks for this device first', (tester) async {
    await show(tester);

    await tester.tap(find.text('Von einem anderen Gerät übernehmen'));
    await tester.pumpAndSettle();

    // The form first and the camera afterwards: the other way round
    // leaves somebody filling in fields while the host's invitation
    // times out behind them.
    expect(find.text('Name des Haushalts'), findsOneWidget);
    expect(find.text('Weiter zum Abfilmen'), findsOneWidget);
  });

  testWidgets('a finished setup leaves the form behind', (tester) async {
    // The regression this pins: the gate below swaps itself for the app
    // as soon as a profile exists, but these routes are *pushed* on top
    // of it. Nothing used to pop them, so the last thing somebody saw
    // after a successful setup was the form they had just filled in —
    // which reads exactly like it did not work.
    await show(tester);
    await tester.tap(find.text('Neuen Haushalt anlegen'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Zuhause');
    await tester.tap(find.text("Los geht's"));
    await tester.pumpAndSettle();

    expect(find.text('Name des Haushalts'), findsNothing);
    expect(find.text('Neuen Haushalt anlegen'), findsOneWidget);
  });

  testWidgets('is accessible', (tester) async {
    await show(tester);
    await expectAccessible(tester);
  });

  testWidgets('survives a doubled system font size', (tester) async {
    useLargeText(tester);
    await show(tester);

    expect(find.text('Haushalt einrichten'), findsOneWidget);
  });
}
