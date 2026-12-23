import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/calendar_day.dart';
import 'package:preppsuite_flutter/features/household/application/household_member_controller.dart';
import 'package:preppsuite_flutter/features/household/application/household_plan_controller.dart';
import 'package:preppsuite_flutter/features/household/application/review_providers.dart';
import 'package:preppsuite_flutter/features/household/presentation/emergency_card_form_screen.dart';
import 'package:preppsuite_flutter/features/household/presentation/emergency_cards_screen.dart';
import 'package:preppsuite_flutter/features/household/presentation/wallet_cards_screen.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_providers.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Asking for what goes onto the cards, and keeping none of it (#487).
void main() {
  late AppDatabase db;
  late List<(Uint8List, String)> printed;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    printed = [];
    CalendarDay.now = () => DateTime(2026, 12, 23, 12);
  });
  tearDown(() {
    CalendarDay.now = DateTime.now;
    return db.close();
  });

  HouseholdMember member(
    String name, {
    int? birthYear,
    String? contacts = 'Jana Muster (Mutter) · 0151 5550101',
    String? medication,
    String? species,
  }) => HouseholdMember(
    clientId: name,
    householdId: 'h',
    name: name,
    birthYear: birthYear,
    emergencyContact: contacts,
    medication: medication,
    species: species,
    sortOrder: 0,
    updatedAt: DateTime.utc(2026),
    dirty: false,
  );

  Future<AppLocalizations> show(
    WidgetTester tester,
    List<HouseholdMember> members, {
    String language = 'de',
    Size size = const Size(700, 2600),
    Widget? home,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          reviewProvider('h').overrideWithValue(null),
          householdMembersProvider(
            'h',
          ).overrideWith((ref) => Stream.value(members)),
          householdPlanProvider('h').overrideWith((ref) => Stream.value(null)),
          inventoryItemsProvider(
            'h',
          ).overrideWith((ref) => Stream.value(const [])),
        ],
        child: MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home:
              home ??
              WalletCardsScreen(
                householdId: 'h',
                printSheet: (pdf, title) async => printed.add((pdf, title)),
              ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return AppLocalizations.of(tester.element(find.byType(Scaffold).first))!;
  }

  /// The sheet is set with the bundled font, read from the disk.
  Future<void> press(WidgetTester tester, String label) async {
    await tester.runAsync(() async {
      await tester.tap(find.text(label));
      for (var turn = 0; turn < 100; turn++) {
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        if (tester.widget<FilledButton>(find.byType(FilledButton)).onPressed !=
            null) {
          break;
        }
      }
    });
    await tester.pumpAndSettle();
  }

  testWidgets('prints, and says before that nothing typed is kept', (
    tester,
  ) async {
    final l10n = await show(tester, [member('Mia', birthYear: 2019)]);

    expect(find.text(l10n.walletCardsNotSaved), findsOneWidget);
    expect(find.text(l10n.walletCardsWearInside), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, l10n.walletCardsAddress),
      'Beispielweg 12',
    );
    await tester.enterText(
      find.widgetWithText(TextField, l10n.walletCardsBirthDate),
      '03.04.2019',
    );
    await press(tester, l10n.walletCardsPrint);

    expect(printed, hasLength(1));
    // The print job's name stands in every queue: no person in it.
    expect(printed.single.$2, l10n.walletCardsTitle);
    expect(find.text(l10n.walletCardsFailed), findsNothing);

    // Not in the settings, not in the database.
    final settings = await SharedPreferences.getInstance();
    expect(
      settings.getKeys().map(settings.get).join(' '),
      isNot(contains('Beispielweg')),
    );
    await tester.runAsync(() async {
      expect(await db.householdMembersOnce('h'), isEmpty);
    });
  });

  testWidgets('is reached from the emergency cards, once there is a person', (
    tester,
  ) async {
    const cards = EmergencyCardsScreen(householdId: 'h');
    var l10n = await show(tester, [
      member('Bello', species: 'dog'),
    ], home: cards);
    expect(find.text(l10n.walletCardsTitle), findsNothing);

    await tester.pumpWidget(const SizedBox());
    l10n = await show(tester, [member('Mia')], home: cards);
    await tester.tap(find.text(l10n.walletCardsTitle));
    await tester.pumpAndSettle();
    expect(find.byType(WalletCardsScreen), findsOneWidget);
  });

  testWidgets('without a person it says where to begin, and leads there', (
    tester,
  ) async {
    final l10n = await show(tester, const []);
    expect(find.text(l10n.walletCardsEmpty), findsOneWidget);
    await tester.tap(find.text(l10n.emergencyCardAdd));
    await tester.pumpAndSettle();
    expect(find.byType(EmergencyCardFormScreen), findsOneWidget);
  });

  testWidgets('what was typed is gone with the screen', (tester) async {
    final l10n = await show(tester, [member('Mia', birthYear: 2019)]);
    await tester.enterText(
      find.widgetWithText(TextField, l10n.walletCardsAddress),
      'Beispielweg 12',
    );
    await tester.pumpWidget(const SizedBox());
    await show(tester, [member('Mia', birthYear: 2019)]);
    expect(find.text('Beispielweg 12'), findsNothing);
  });

  testWidgets('health data is off, a small child is a child, an animal is '
      'not asked about', (tester) async {
    final l10n = await show(tester, [
      member('Mia', birthYear: 2019),
      member('Jana', birthYear: 1985),
      member('Bello', species: 'dog'),
    ]);

    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
    expect(find.text(l10n.walletCardsChild), findsNWidgets(2));
    final kinds = tester
        .widgetList<SegmentedButton<Object?>>(
          find.byWidgetPredicate((widget) => widget is SegmentedButton),
        )
        .map((button) => '${button.selected.single}')
        .toList();
    expect(kinds, ['WalletCardKind.child', 'WalletCardKind.adult']);
    expect(find.text('Bello'), findsNothing);
  });

  testWidgets('a card without a number says so', (tester) async {
    final l10n = await show(tester, [member('Mia', contacts: 'Jana')]);
    expect(find.text(l10n.walletCardsNoNumber), findsOneWidget);
  });

  testWidgets('nobody chosen, nothing to print', (tester) async {
    await show(tester, [member('Mia')]);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });

  testWidgets('what does not fit is asked about before it is printed', (
    tester,
  ) async {
    final l10n = await show(tester, [
      member(
        'Mia',
        medication: List.generate(200, (i) => 'Mittel $i 5 mg').join(', '),
      ),
    ]);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await press(tester, l10n.walletCardsPrint);

    expect(printed, isEmpty);
    expect(
      find.text(l10n.walletCardsLeftOff('Mia', l10n.emergencyCardMedication)),
      findsOneWidget,
    );
    await press(tester, l10n.walletCardsPrintAnyway);
    expect(printed, hasLength(1));
  });

  testWidgets('fits a small phone in every language', (tester) async {
    for (final language in ['de', 'en', 'es']) {
      await show(
        tester,
        [member('Maximiliane-Alexandra von Hohenstein', contacts: null)],
        language: language,
        size: const Size(320, 3000),
      );
      expect(tester.takeException(), isNull, reason: language);
    }
  });
}
