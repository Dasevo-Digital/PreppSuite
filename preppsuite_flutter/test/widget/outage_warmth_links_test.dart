import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/checklists/application/built_in_templates.dart';
import 'package:preppsuite_flutter/features/checklists/application/checklist_providers.dart';
import 'package:preppsuite_flutter/features/checklists/presentation/checklist_detail_screen.dart';
import 'package:preppsuite_flutter/features/energy/presentation/outage_warmth_links.dart';
import 'package:preppsuite_flutter/features/first_aid/presentation/first_aid_guide_screen.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_providers.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// From the blackout clock to the guide on carbon monoxide and to the
/// list for a home without heating (#483).
void main() {
  late AppDatabase db;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  final heating = ChecklistTemplate(
    clientId: heatingOutTemplateId,
    householdId: 'h',
    title: 'Heizung aus im Winter',
    category: 'energy',
    kind: 'response',
    isBuiltIn: true,
    updatedAt: DateTime.utc(2024),
    dirty: false,
  );

  Future<void> show(
    WidgetTester tester, {
    String? householdId = 'h',
    List<ChecklistTemplate> lists = const [],
    String language = 'de',
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          checklistTemplatesProvider(
            'h',
          ).overrideWith((ref) => Stream.value(lists)),
          checklistItemsProvider(
            heatingOutTemplateId,
          ).overrideWith((ref) => Stream.value(const [])),
          inventoryItemsProvider(
            'h',
          ).overrideWith((ref) => Stream.value(const [])),
        ],
        child: MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: OutageWarmthLinks(householdId: householdId),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('leads to the guide on carbon monoxide', (tester) async {
    await show(tester);
    expect(find.textContaining('Nie mit Grill'), findsOneWidget);

    await tester.tap(find.text('Kohlenmonoxid (CO)'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstAidGuideScreen), findsOneWidget);
    expect(
      find.text('Sofort raus ins Freie, mit allen, die da sind.'),
      findsOneWidget,
    );
  });

  testWidgets("and to the household's list, in the reader's language", (
    tester,
  ) async {
    await show(tester, lists: [heating], language: 'es');

    await tester.tap(find.text('Sin calefacción en invierno'));
    await tester.pumpAndSettle();
    expect(find.byType(ChecklistDetailScreen), findsOneWidget);
  });

  testWidgets('offers no list the household does not have', (tester) async {
    // Deleted here, or no household at all: a row that opens nothing
    // would be worse than none. The guide is there either way.
    for (final householdId in ['h', null]) {
      await show(tester, householdId: householdId);
      expect(find.text('Heizung aus im Winter'), findsNothing);
      expect(find.text('Kohlenmonoxid (CO)'), findsOneWidget);
    }
  });
}
