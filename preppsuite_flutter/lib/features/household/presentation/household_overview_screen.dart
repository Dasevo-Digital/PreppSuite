import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_ui.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../model/household_profile.dart';
import '../application/household_providers.dart';
import '../application/household_plan_controller.dart';
import '../application/review_providers.dart';
import 'household_plan_screen.dart';
import '../application/household_member_controller.dart';
import '../application/swedish_counties.dart';
import '../../possessions/application/possession_controller.dart';
import '../../possessions/presentation/possessions_screen.dart';
import '../../neighbourhood/application/neighbour_offer_controller.dart';
import '../../neighbourhood/presentation/neighbourhood_screen.dart';
import '../../settings/presentation/followed_places_screen.dart';
import 'emergency_cards_screen.dart';
import 'count_tile.dart';
import 'review_screen.dart';

/// The household's own details.
///
/// What used to be here — invite code, member list, roles, sign out — was
/// all server machinery. What is left is what the app actually needs to
/// know: who this household is, where it is, and how many people it feeds.
class HouseholdOverviewScreen extends ConsumerWidget {
  const HouseholdOverviewScreen({super.key, required this.profile});

  final HouseholdProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(profile.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                Consumer(
                  builder: (context, ref, _) {
                    final plan = ref
                        .watch(householdPlanProvider(profile.id))
                        .value;
                    return ListTile(
                      leading: const IconBadge(Icons.emergency_share_outlined),
                      title: Text(l10n.householdPlanTitle),
                      // Says whether there is one, because a plan nobody wrote
                      // is the case this screen exists to make visible.
                      subtitle: Text(
                        plan?.meetingPointNear ??
                            plan?.contactName ??
                            l10n.householdPlanEmpty,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              HouseholdPlanScreen(householdId: profile.id),
                        ),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const IconBadge(Icons.location_on_outlined),
                  title: Text(l10n.followedPlacesTitle),
                  subtitle: Text(
                    // Not a heading with a number glued in front and made
                    // lowercase: that produced „1 weitere orte" — a plural
                    // for one place, and a German noun in lower case. The
                    // count and its word belong in one translated message.
                    profile.extraRegions.isEmpty
                        ? l10n.settingsNoAdditionalRegions
                        : l10n.followedPlacesCount(profile.extraRegions.length),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FollowedPlacesScreen(profile: profile),
                    ),
                  ),
                ),
                Consumer(
                  builder: (context, ref, _) {
                    final members =
                        ref.watch(householdMembersProvider(profile.id)).value ??
                        const [];
                    return ListTile(
                      leading: const IconBadge(
                        Icons.medical_information_outlined,
                      ),
                      title: Text(l10n.emergencyCardsTitle),
                      subtitle: Text(
                        members.isEmpty
                            ? l10n.emergencyCardsEmpty
                            : l10n.emergencyCardsCount(members.length),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              EmergencyCardsScreen(householdId: profile.id),
                        ),
                      ),
                    );
                  },
                ),
                Consumer(
                  builder: (context, ref, _) {
                    final review = ref.watch(reviewProvider(profile.id));
                    return ListTile(
                      leading: const IconBadge(Icons.fact_check_outlined),
                      title: Text(l10n.reviewTitle),
                      subtitle: Text(
                        review == null ? '' : reviewStatusText(l10n, review),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ReviewScreen(householdId: profile.id),
                        ),
                      ),
                    );
                  },
                ),
                Consumer(
                  builder: (context, ref, _) {
                    final rows =
                        ref.watch(possessionsProvider(profile.id)).value ??
                        const [];
                    return ListTile(
                      leading: const IconBadge(Icons.inventory_2_outlined),
                      title: Text(l10n.possessionsTitle),
                      subtitle: Text(
                        rows.isEmpty
                            ? l10n.possessionsEntryHint
                            : l10n.possessionsCount(rows.length),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              PossessionsScreen(householdId: profile.id),
                        ),
                      ),
                    );
                  },
                ),
                Consumer(
                  builder: (context, ref, _) {
                    final rows =
                        ref.watch(neighbourOffersProvider(profile.id)).value ??
                        const [];
                    return ListTile(
                      leading: const IconBadge(Icons.diversity_3_outlined),
                      title: Text(l10n.neighbourhoodTitle),
                      subtitle: Text(
                        rows.isEmpty
                            ? l10n.neighbourhoodEntryHint
                            : l10n.neighbourhoodCount(rows.length),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              NeighbourhoodScreen(householdId: profile.id),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.home_outlined),
                  title: Text(l10n.householdNameLabel),
                  subtitle: Text(profile.name),
                ),
                ListTile(
                  leading: const Icon(Icons.public),
                  title: Text(l10n.countryLabel),
                  subtitle: Text(profile.countryCode),
                ),
                ListTile(
                  leading: const Icon(Icons.place_outlined),
                  title: Text(
                    profile.countryCode == 'SE'
                        ? l10n.swedishCountyLabel
                        : l10n.regionKeyLabel,
                  ),
                  subtitle: Text(
                    profile.countryCode == 'SE'
                        ? swedishCountyByKey(profile.regionKey)?.name ??
                              l10n.swedishCountyAll
                        : profile.regionKey ?? l10n.settingsNoRegionSet,
                  ),
                ),
                // Everyone the supply calculator has to plan for lives
                // here, and only here. The inventory screen used to keep
                // a second person count of its own.
                CountTile(
                  icon: Icons.people_outline,
                  label: l10n.householdAdultsLabel,
                  value: profile.personCount,
                  minimum: 1,
                  onChanged: (value) => _save(
                    ref,
                    profile.copyWith(personCount: value),
                  ),
                ),
                CountTile(
                  icon: Icons.child_care_outlined,
                  label: l10n.householdChildrenLabel,
                  value: profile.children,
                  onChanged: (value) =>
                      _save(ref, profile.copyWith(children: value)),
                ),
                // Direkt unter der Kinderzahl, weil genau hier die Frage
                // aufkommt -- und weil die Vorratsliste dafuer der
                // falsche Ort waere: dort kostet jede weitere graue Zeile
                // die Hoehe, in der sonst der erste Artikel steht.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    l10n.supplyCalculatorInfantNote,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                CountTile(
                  icon: Icons.pets_outlined,
                  label: l10n.householdDogsLabel,
                  value: profile.dogs,
                  onChanged: (value) =>
                      _save(ref, profile.copyWith(dogs: value)),
                ),
                CountTile(
                  icon: Icons.pets,
                  label: l10n.householdCatsLabel,
                  value: profile.cats,
                  onChanged: (value) =>
                      _save(ref, profile.copyWith(cats: value)),
                ),
                ExpansionTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(l10n.supplyCalculatorSourceTitle),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Text(
                      l10n.supplyCalculatorSourceBody,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void _save(WidgetRef ref, HouseholdProfile profile) =>
    ref.read(householdProfileProvider.notifier).save(profile);
