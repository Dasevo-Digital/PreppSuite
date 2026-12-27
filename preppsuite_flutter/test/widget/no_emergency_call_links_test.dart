import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/checklists/application/built_in_templates.dart';
import 'package:preppsuite_flutter/features/checklists/application/checklist_providers.dart';
import 'package:preppsuite_flutter/features/checklists/presentation/checklist_detail_screen.dart';
import 'package:preppsuite_flutter/features/energy/presentation/outage_call_links.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:preppsuite_flutter/features/maps/presentation/nearby_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoMap extends OfflineMapController {
  @override
  Future<OfflineMapState> build() async => const OfflineMapState();
}

/// "Notruf geht nicht" (#527): from the blackout clock to the list, and
/// from both to the nearest hospital, police and fire station.
void main() {
  late AppDatabase db;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  ChecklistTemplate list(String clientId) {
    final shipped = builtInTemplates.singleWhere((t) => t.clientId == clientId);
    return ChecklistTemplate(
      clientId: clientId,
      householdId: 'h',
      title: shipped.title,
      category: shipped.category.name,
      kind: shipped.kind.name,
      isBuiltIn: true,
      updatedAt: DateTime.utc(2024),
      dirty: false,
    );
  }

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    List<ChecklistTemplate> lists = const [],
    String language = 'de',
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          offlineMapProvider.overrideWith(_NoMap.new),
          checklistTemplatesProvider(
            'h',
          ).overrideWith((ref) => Stream.value(lists)),
          for (final id in [noEmergencyCallTemplateId, fireTemplateId])
            checklistItemsProvider(
              id,
            ).overrideWith((ref) => Stream.value(const [])),
          inventoryItemsProvider(
            'h',
          ).overrideWith((ref) => Stream.value(const [])),
        ],
        child: MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Widget clock({String? householdId = 'h'}) => Scaffold(
    body: SingleChildScrollView(
      child: OutageCallLinks(householdId: householdId),
    ),
  );

  NearbyScreen opened(WidgetTester tester) =>
      tester.widget<NearbyScreen>(find.byType(NearbyScreen));

  testWidgets("the blackout clock leads to the list, in the reader's "
      'language', (tester) async {
    await show(
      tester,
      clock(),
      lists: [list(noEmergencyCallTemplateId)],
      language: 'en',
    );

    await tester.tap(find.text('Emergency number down: how to get help'));
    await tester.pumpAndSettle();
    expect(find.byType(ChecklistDetailScreen), findsOneWidget);
  });

  testWidgets('and to the nearest places, even without a household', (
    tester,
  ) async {
    await show(tester, clock(householdId: null));
    expect(find.textContaining('Notruf geht nicht'), findsNothing);

    await tester.tap(find.text('Nächste Wache oder Klinik'));
    await tester.pumpAndSettle();
    expect(opened(tester).help, isTrue);
  });

  testWidgets('the list has the way there above its first line', (
    tester,
  ) async {
    await show(
      tester,
      ChecklistDetailScreen(
        template: list(noEmergencyCallTemplateId),
        householdId: 'h',
      ),
    );

    await tester.tap(find.text('Nächste Wache oder Klinik'));
    await tester.pumpAndSettle();
    expect(opened(tester).help, isTrue);
    expect(find.text('Keine Karte heruntergeladen'), findsOneWidget);
  });

  testWidgets('another list has not', (tester) async {
    await show(
      tester,
      ChecklistDetailScreen(template: list(fireTemplateId), householdId: 'h'),
    );
    expect(find.text('Nächste Wache oder Klinik'), findsNothing);
  });
}
