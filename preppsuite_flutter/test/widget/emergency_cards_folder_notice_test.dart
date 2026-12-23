import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/household/application/household_member_controller.dart';
import 'package:preppsuite_flutter/features/household/application/review_providers.dart';
import 'package:preppsuite_flutter/features/household/presentation/emergency_cards_screen.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_providers.dart';
import 'package:preppsuite_flutter/features/sharing/presentation/folder_encryption_section.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the emergency cards say about the shared folder (#428).
///
/// They said the cards "travel through the shared folder to every
/// device" and asked for the folder to be encrypted first. Since #428 a
/// folder in the clear does not carry them at all, and somebody looking
/// for a card on the other device has to be told that here.
void main() {
  const householdId = 'h';
  late AppDatabase db;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  final lena = HouseholdMember(
    clientId: 'lena',
    householdId: householdId,
    name: 'Lena',
    allergies: 'Penicillin',
    sortOrder: 0,
    updatedAt: DateTime.utc(2026),
    dirty: false,
  );

  Future<AppLocalizations> show(WidgetTester tester, {bool? sealed}) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          reviewProvider(householdId).overrideWithValue(null),
          inventoryItemsProvider(
            householdId,
          ).overrideWith((ref) => Stream.value(const [])),
          householdMembersProvider(
            householdId,
          ).overrideWith((ref) => Stream.value([lena])),
          folderEncryptedProvider.overrideWith((ref) async => sealed),
        ],
        child: const MaterialApp(
          locale: Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: EmergencyCardsScreen(householdId: householdId),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return AppLocalizations.of(tester.element(find.byType(Scaffold).first))!;
  }

  testWidgets('a folder in the clear: the cards stay on this device', (
    tester,
  ) async {
    final l10n = await show(tester, sealed: false);

    expect(find.text(l10n.emergencyCardsHealthWarning), findsOneWidget);
    expect(find.textContaining('bleiben auf diesem Gerät'), findsOneWidget);
    expect(find.textContaining('auf jedes Gerät'), findsNothing);
  });

  testWidgets('a sealed folder: they travel, sealed', (tester) async {
    final l10n = await show(tester, sealed: true);

    expect(find.text(l10n.emergencyCardsHealthEncrypted), findsOneWidget);
    expect(find.text(l10n.emergencyCardsHealthWarning), findsNothing);
  });

  testWidgets('no folder: nothing leaves the device, nothing to say', (
    tester,
  ) async {
    final l10n = await show(tester);

    expect(find.text(l10n.emergencyCardsHealthWarning), findsNothing);
    expect(find.text(l10n.emergencyCardsHealthEncrypted), findsNothing);
  });
}
