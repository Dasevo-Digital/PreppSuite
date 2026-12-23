import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/checklists/application/built_in_templates.dart';
import 'package:preppsuite_flutter/features/checklists/application/checklist_providers.dart';
import 'package:preppsuite_flutter/features/checklists/presentation/checklist_detail_screen.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_providers.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_providers.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_sync_controller.dart';
import 'package:preppsuite_flutter/features/warnings/presentation/warning_list_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_warning_sync.dart';

const _household = HouseholdProfile(
  id: 'h',
  name: 'Haushalt',
  countryCode: 'DE',
  regionKey: '053340000000',
  personCount: 2,
);

class _Profile extends HouseholdProfileController {
  @override
  Future<HouseholdProfile?> build() async => _household;
}

/// What the app adds to a warning about the tap water (#485): how far the
/// household's own water lasts, and, only where the authority says to boil
/// it, what that means in the kitchen and the bathroom.
void main() {
  const whatToDo = 'Was jetzt zu tun ist';
  late AppDatabase db;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  InventoryItem water(double liters) => InventoryItem(
    clientId: 'w',
    householdId: 'h',
    name: 'Trinkwasser',
    category: 'water',
    quantity: liters,
    unit: 'l',
    storageLocation: 'Keller',
    updatedAt: DateTime.utc(2026),
    dirty: false,
  );

  final list = ChecklistTemplate(
    clientId: boilWaterTemplateId,
    householdId: 'h',
    title: 'Abkochgebot: was mit Leitungswasser geht',
    category: 'water',
    kind: 'response',
    isBuiltIn: true,
    updatedAt: DateTime.utc(2024),
    dirty: false,
  );

  Future<void> show(
    WidgetTester tester, {
    required String title,
    String? instruction,
    String? messageType,
    List<InventoryItem> items = const [],
  }) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final warning = Warning(
      source: 'bbk',
      externalId: 'w1',
      countryCode: 'DE',
      regionKey: '053340000000',
      severity: 'severe',
      eventType: title,
      headline: title,
      instruction: instruction,
      messageType: messageType,
      effective: DateTime.utc(2026),
      sent: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      notified: false,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // The screen keeps the poll alive; this one fetches nothing.
          warningSyncControllerProvider.overrideWith2(FakeWarningSync.new),
          appDatabaseProvider.overrideWithValue(db),
          householdProfileProvider.overrideWith(_Profile.new),
          allWarningsProvider.overrideWith((ref) => Stream.value([warning])),
          inventoryItemsProvider(
            'h',
          ).overrideWith((ref) => Stream.value(items)),
          checklistTemplatesProvider(
            'h',
          ).overrideWith((ref) => Stream.value([list])),
          allChecklistItemsProvider(
            'h',
          ).overrideWith((ref) => Stream.value([])),
          checklistItemsProvider(
            boilWaterTemplateId,
          ).overrideWith((ref) => Stream.value([])),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: WarningListScreen(
            profile: _household,
            now: DateTime.utc(2026, 5, 4),
          ),
        ),
      ),
    );
    for (var turn = 0; turn < 8; turn++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.tap(find.byType(ExpansionTile).first);
    for (var turn = 0; turn < 12; turn++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('a boil water notice leads to its list and to our own water', (
    tester,
  ) async {
    await show(
      tester,
      title: 'Trinkwasserverunreinigung',
      instruction: 'Trinken Sie Leitungswasser nur abgekocht.',
      // Two adults at four litres a day: forty litres is ten days.
      items: [water(40)],
    );

    expect(find.text('Eigener Trinkwasservorrat: 10 Tage'), findsOneWidget);
    await tester.tap(find.text(whatToDo));
    await tester.pumpAndSettle();
    expect(find.byType(ChecklistDetailScreen), findsOneWidget);
    expect(find.text(list.title), findsOneWidget);
  });

  testWidgets('water nobody may use gets the figure and no list', (
    tester,
  ) async {
    await show(
      tester,
      title: 'Vogelsbergkreis meldet: Warnung Trinkwasserunfall',
      instruction: 'Leitungswasser nicht verwenden, auch nicht abgekocht.',
      items: [water(40)],
    );

    expect(find.text('Eigener Trinkwasservorrat: 10 Tage'), findsOneWidget);
    expect(find.text(whatToDo), findsNothing);
  });

  testWidgets('no water recorded says why there is no figure', (tester) async {
    await show(tester, title: 'Abkochgebot Musterdorf');

    expect(
      find.text(
        'Wie weit der eigene Vorrat reicht, ist noch offen: '
        'noch nichts im Bestand erfasst.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('neither once it is over, nor under any other warning', (
    tester,
  ) async {
    for (final (title, type) in [
      ('Abkochgebot Musterdorf', 'Cancel'),
      ('Glatteis', null),
    ]) {
      await show(
        tester,
        title: title,
        messageType: type,
        items: [water(40)],
      );
      expect(find.textContaining('Trinkwasservorrat'), findsNothing);
      expect(find.text(whatToDo), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
