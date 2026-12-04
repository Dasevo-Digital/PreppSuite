import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/checklists/application/checklist_providers.dart';
import 'package:preppsuite_flutter/features/checklists/presentation/checklist_detail_screen.dart';
import 'package:preppsuite_flutter/features/checklists/presentation/checklist_list_screen.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_providers.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A checklist write the database refuses is said on the screen (#435).
///
/// Adding a line, ticking it, and creating, copying or deleting a list
/// were started and not waited for. A database that refused them -- a
/// full disk, a file taken away underneath -- put the failure into the
/// error log, and the screen went on as if it were stored.
void main() {
  const householdId = 'h';
  late AppDatabase db;
  late AppLocalizations l10n;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  /// Every write to [table] from here on is refused, as SQLite refuses
  /// one: with an exception from the database itself.
  Future<void> refuseWrites(WidgetTester tester, String table) async {
    await tester.runAsync(() async {
      for (final write in ['INSERT', 'UPDATE']) {
        await db.customStatement(
          'CREATE TRIGGER refuse_${table}_$write BEFORE $write ON $table '
          "BEGIN SELECT RAISE(ABORT, 'refused'); END",
        );
      }
    });
  }

  /// A test of a screen, taken down at its end: the write reads through a
  /// drift stream, whose clean-up runs on the next turn of the clock.
  void testScreen(String description, WidgetTesterCallback body) {
    testWidgets(description, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    });
  }

  /// Lets the real database work behind a tap finish, then the
  /// animations.
  Future<void> settle(WidgetTester tester) async {
    for (var round = 0; round < 10; round++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  final template = ChecklistTemplate(
    clientId: 't',
    householdId: householdId,
    title: 'Garten',
    category: 'custom',
    kind: 'preparation',
    isBuiltIn: false,
    updatedAt: DateTime.utc(2026),
    dirty: false,
  );

  group('a list', () {
    final candles = ChecklistItem(
      clientId: 'kerzen',
      householdId: householdId,
      templateClientId: 't',
      title: 'Kerzen',
      isChecked: false,
      sortOrder: 0,
      updatedAt: DateTime.utc(2026),
      dirty: false,
    );

    Future<void> open(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            checklistItemsProvider(
              't',
            ).overrideWith((ref) => Stream.value([candles])),
            inventoryItemsProvider(
              householdId,
            ).overrideWith((ref) => Stream.value(const [])),
          ],
          child: MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ChecklistDetailScreen(
              template: template,
              householdId: householdId,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      l10n = AppLocalizations.of(
        tester.element(find.byType(ChecklistDetailScreen)),
      )!;
    }

    testScreen('a line that is not stored is said so, and kept to type', (
      tester,
    ) async {
      await refuseWrites(tester, 'checklist_items');
      await open(tester);

      await tester.enterText(find.byType(TextField), 'Streichhölzer');
      await tester.tap(find.text(l10n.addButton));
      await settle(tester);

      expect(find.text(l10n.errorDatabase), findsOneWidget);
      expect(find.text('Streichhölzer'), findsOneWidget);
      final lines = await tester.runAsync(
        () => db.watchChecklistItems('t').first,
      );
      expect(lines, isEmpty);
    });

    testScreen('a tick that is not stored is said so', (tester) async {
      await refuseWrites(tester, 'checklist_items');
      await open(tester);

      await tester.tap(find.text('Kerzen'));
      await settle(tester);

      expect(find.text(l10n.errorDatabase), findsOneWidget);
      final line = tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'Kerzen'),
      );
      expect(line.value, isFalse);
    });
  });

  group('the lists', () {
    Future<void> open(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            checklistTemplatesProvider(
              householdId,
            ).overrideWith((ref) => Stream.value([template])),
            allChecklistItemsProvider(
              householdId,
            ).overrideWith((ref) => Stream.value(const [])),
            inventoryItemsProvider(
              householdId,
            ).overrideWith((ref) => Stream.value(const [])),
          ],
          child: MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ChecklistListScreen(householdId: householdId),
          ),
        ),
      );
      await tester.pumpAndSettle();
      l10n = AppLocalizations.of(
        tester.element(find.byType(ChecklistListScreen)),
      )!;
    }

    Future<void> choose(WidgetTester tester, String action) async {
      final menu = MaterialLocalizations.of(
        tester.element(find.byType(ChecklistListScreen)),
      ).showMenuTooltip;
      await tester.tap(find.byTooltip(menu));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await settle(tester);
    }

    testScreen('a new list that is not stored keeps its dialog open', (
      tester,
    ) async {
      await refuseWrites(tester, 'checklist_templates');
      await open(tester);

      await tester.tap(find.text(l10n.createTemplateButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Keller');
      await tester.tap(find.text(l10n.createButton));
      await settle(tester);

      expect(find.text(l10n.errorDatabase), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Keller'), findsOneWidget);
    });

    testScreen('a copy that is not stored is said so', (tester) async {
      await refuseWrites(tester, 'checklist_templates');
      await open(tester);

      await choose(tester, l10n.duplicateTemplateAction);

      expect(find.text(l10n.errorDatabase), findsOneWidget);
    });

    testScreen('a list the database will not delete is said so', (
      tester,
    ) async {
      await refuseWrites(tester, 'checklist_templates');
      await open(tester);

      await choose(tester, l10n.deleteTemplateAction);

      expect(find.text(l10n.errorDatabase), findsOneWidget);
    });
  });
}
