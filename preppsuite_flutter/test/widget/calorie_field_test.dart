import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/app_database_providers.dart';
import 'package:preppsuite_flutter/features/inventory/presentation/inventory_item_form_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The calorie field, on the basis a label actually prints.
///
/// Per 100 g, so the whole numbers off a packet go straight in. The
/// fractions live in the arithmetic instead — 400 g is four fifths of the
/// basis — which is why the column is still a real and why the field must
/// take a decimal at all. It once read its own contents with
/// `int.tryParse` and no comma handling, so neither "2,13" nor "2.13" was
/// accepted: it asked for a figure it would not take.
void main() {
  late AppDatabase db;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester, InventoryItem item) async {
    await tester.binding.setSurfaceSize(const Size(600, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: InventoryItemFormScreen(householdId: 'h', existing: item),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  InventoryItem bread({double? calories}) => InventoryItem(
    clientId: 'bread',
    householdId: 'h',
    name: 'Vollkornbrot',
    category: 'food',
    quantity: 400,
    unit: 'g',
    storageLocation: 'Keller',
    calories: calories,
    updatedAt: DateTime.utc(2026, 9, 21),
    dirty: false,
  );

  Finder calorieField(WidgetTester tester) {
    final l10n = AppLocalizations.of(
      tester.element(find.byType(InventoryItemFormScreen)),
    )!;
    return find.widgetWithText(
      TextFormField,
      l10n.caloriesPer100Label('100 g'),
    );
  }

  testWidgets('the field is named after the unit the household typed', (
    tester,
  ) async {
    await open(tester, bread());
    expect(calorieField(tester), findsOneWidget);
  });

  testWidgets('a decimal with a comma is accepted', (tester) async {
    await open(tester, bread());
    await tester.enterText(calorieField(tester), '2,13');
    await tester.pumpAndSettle();

    final form = tester.state<FormState>(find.byType(Form));
    expect(form.validate(), isTrue);
  });

  testWidgets('and so is one with a point', (tester) async {
    await open(tester, bread());
    await tester.enterText(calorieField(tester), '2.13');
    await tester.pumpAndSettle();

    expect(tester.state<FormState>(find.byType(Form)).validate(), isTrue);
  });

  testWidgets('the number reported as rejected goes in', (tester) async {
    // 1,26 — the figure from the report. Neither spelling was taken.
    for (final typed in ['1,26', '1.26']) {
      await open(tester, bread());
      await tester.enterText(calorieField(tester), typed);
      await tester.pumpAndSettle();
      expect(
        tester.state<FormState>(find.byType(Form)).validate(),
        isTrue,
        reason: typed,
      );
    }
  });

  testWidgets('something that is not a number is still refused', (
    tester,
  ) async {
    await open(tester, bread());
    await tester.enterText(calorieField(tester), 'zwei Komma eins');
    await tester.pumpAndSettle();

    expect(tester.state<FormState>(find.byType(Form)).validate(), isFalse);
  });

  // "1.500" in German is fifteen hundred to the reader and 1.5 to a field
  // that takes a decimal point; neither is guessed (#323).
  testWidgets('a thousands point is refused with a hint', (tester) async {
    await open(tester, bread());
    final l10n = AppLocalizations.of(
      tester.element(find.byType(InventoryItemFormScreen)),
    )!;
    for (final field in [
      find.widgetWithText(TextFormField, l10n.quantityLabel),
      calorieField(tester),
    ]) {
      await tester.enterText(field, '1.500');
      await tester.pumpAndSettle();

      expect(tester.state<FormState>(find.byType(Form)).validate(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text(l10n.numberThousandsPoint), findsOneWidget);

      await tester.enterText(field, '1500');
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the line underneath works the label out over the stock', (
    tester,
  ) async {
    // The whole reason the field can be trusted: 400 g at 213 kcal per
    // 100 g is 852, and it says so where a wrong basis would be obvious.
    await open(tester, bread());
    await tester.enterText(calorieField(tester), '213');
    await tester.pumpAndSettle();

    expect(find.textContaining('852'), findsOneWidget);
  });

  testWidgets('a stored fraction comes back as one', (tester) async {
    await open(tester, bread(calories: 2.13));
    await tester.pumpAndSettle();

    // With the decimal comma the German form is read in (#279).
    expect(find.text('2,13'), findsOneWidget);
    // Written so before the form listens: opening it is not an edit, and
    // leaving it asks nothing.
    final guard = tester.widget<PopScope<Object?>>(
      find.byWidgetPredicate((widget) => widget is PopScope),
    );
    expect(guard.canPop, isTrue);
  });

  testWidgets('a unit that is not a measure is refused for food', (
    tester,
  ) async {
    // The rule the whole basis rests on: per 100 g only becomes a total
    // if the stock can be said in grams. "Dose" cannot.
    await open(tester, bread().copyWith(unit: 'Dose'));
    expect(tester.state<FormState>(find.byType(Form)).validate(), isFalse);
  });

  testWidgets('but a medicine keeps counting in tablets', (tester) async {
    // Where forcing grams would destroy a working calculation: the
    // medicine reach divides tablets by a daily dose.
    await open(
      tester,
      InventoryItem(
        clientId: 'pills',
        householdId: 'h',
        name: 'Ramipril',
        category: 'medical',
        quantity: 60,
        unit: 'Tablette',
        storageLocation: 'Hausapotheke',
        dailyDose: 2,
        updatedAt: DateTime.utc(2026, 9, 22),
        dirty: false,
      ),
    );

    expect(tester.state<FormState>(find.byType(Form)).validate(), isTrue);
  });

  group('what 100 g cannot hold is refused (#402)', () {
    Finder gramsField(
      WidgetTester tester,
      String Function(AppLocalizations) of,
    ) {
      final l10n = AppLocalizations.of(
        tester.element(find.byType(InventoryItemFormScreen)),
      )!;
      return find.widgetWithText(
        TextFormField,
        l10n.nutritionPer100Label(of(l10n), '100 g'),
      );
    }

    bool validate(WidgetTester tester) =>
        tester.state<FormState>(find.byType(Form)).validate();

    testWidgets('more than 900 kcal per 100 g', (tester) async {
      // The whole package in the per-100 field, the common slip on Open
      // Food Facts: 400 g at 1250 would count 5000 kcal.
      await open(tester, bread());
      await tester.enterText(calorieField(tester), '1250');
      await tester.pumpAndSettle();
      expect(validate(tester), isFalse);

      await tester.enterText(calorieField(tester), '900');
      await tester.pumpAndSettle();
      expect(validate(tester), isTrue);
    });

    testWidgets('a nutrient heavier than 100 g', (tester) async {
      await open(tester, bread());
      await tester.enterText(gramsField(tester, (l) => l.fatLabel), '160');
      await tester.pumpAndSettle();
      expect(validate(tester), isFalse);

      await tester.enterText(gramsField(tester, (l) => l.fatLabel), '100');
      await tester.pumpAndSettle();
      expect(validate(tester), isTrue);
    });

    testWidgets('nutrients heavier than 100 g together', (tester) async {
      await open(tester, bread());
      await tester.enterText(gramsField(tester, (l) => l.fatLabel), '50');
      await tester.enterText(
        gramsField(tester, (l) => l.carbohydrateLabel),
        '60',
      );
      await tester.pumpAndSettle();
      expect(validate(tester), isFalse);

      await tester.enterText(
        gramsField(tester, (l) => l.carbohydrateLabel),
        '45,5',
      );
      await tester.pumpAndSettle();
      expect(validate(tester), isTrue);
    });
  });
}
