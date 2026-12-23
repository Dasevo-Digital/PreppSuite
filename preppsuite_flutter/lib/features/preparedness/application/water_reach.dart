import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../local_db/database.dart';
import '../../../model/household_profile.dart';
import '../../energy/application/energy_store.dart';
import '../../inventory/application/inventory_providers.dart';
import '../../inventory/application/supply_calculator.dart';
import 'autonomy_overview.dart';
import 'preparedness_hub_store.dart';

/// How long the household's own drinking water lasts, for the places that
/// answer a warning: the situation map and the details of a drinking water
/// warning (#485). The same figure as in the crisis hub, from the same
/// calculation.
AutonomyReach waterReach({
  required List<InventoryItem> items,
  required HouseholdProfile profile,
  required AutonomySnapshot entered,
}) => autonomyReaches(
  items: items,
  household: SupplyHousehold(
    adults: profile.personCount,
    children: profile.children,
    dogs: profile.dogs,
    cats: profile.cats,
  ),
  energy: const EnergyPlan(),
  entered: entered,
).firstWhere((reach) => reach.resource == AutonomyResource.water);

/// The figure the household typed in itself, for water that is recorded in
/// crates rather than litres. A drinking water warning is exactly when it
/// matters.
final _enteredReachProvider = FutureProvider.autoDispose<AutonomySnapshot>(
  (ref) async => (await const PreparednessHubStore().load()).autonomy,
);

/// Null until both the stock and the typed figure are there. "Nothing
/// recorded" and "still loading" must not look alike: on a drinking water
/// warning the first reads as "you have no water".
final waterReachProvider = Provider.autoDispose
    .family<AutonomyReach?, HouseholdProfile>((ref, profile) {
      final items = ref.watch(inventoryItemsProvider(profile.id)).value;
      final entered = ref.watch(_enteredReachProvider).value;
      if (items == null || entered == null) return null;
      return waterReach(items: items, profile: profile, entered: entered);
    });

/// [reach] in one sentence, with the reason where there is no figure.
String waterReachText(AppLocalizations l10n, AutonomyReach reach) =>
    switch (reach.days) {
      final days? => l10n.mapWaterStock(l10n.hubAutonomyDays(days)),
      _ => l10n.mapWaterStockUnknown(switch (reach.gap) {
        AutonomyGap.nothingRecorded => l10n.hubGapNothingRecorded,
        AutonomyGap.invalidNumbers => l10n.inventoryInvalidNumbers,
        _ => l10n.hubGapNoLiters,
      }),
    };
