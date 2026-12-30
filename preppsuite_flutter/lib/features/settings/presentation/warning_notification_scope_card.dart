import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../model/categories.dart';
import '../../../model/household_profile.dart';
import '../../household/application/german_states.dart';
import '../../household/application/household_providers.dart';
import '../../warnings/application/dwd_areas_provider.dart';
import '../../warnings/application/warning_freshness.dart';
import '../../warnings/application/warning_notification_scope.dart';
import '../../warnings/application/warning_notification_scope_provider.dart';
import '../../warnings/application/warning_severity_l10n.dart';
import 'additional_regions_card.dart' show warningRegionTitle;
import 'followed_places_screen.dart';

/// Which warnings ring: for the own city only or for the whole Land, for
/// the followed places as well or not, and from which level up (#546).
///
/// Shown with the notifications off, too, like the reminders' choices:
/// hidden, nobody would learn that there is one.
class WarningNotificationScopeCard extends ConsumerWidget {
  const WarningNotificationScopeCard({
    super.key,
    required this.profile,
    required this.l10n,
  });

  /// The household as the page was opened. Its places may have changed on
  /// "Meine Warnorte" since, so they are read again (#368).
  final HouseholdProfile profile;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profile = ref.watch(householdProfileProvider).value ?? this.profile;
    final scope = ref.watch(warningNotificationScopeProvider);
    final enabled = ref.watch(notificationsEnabledProvider);
    void choose(WarningNotificationScope chosen) =>
        ref.read(warningNotificationScopeProvider.notifier).choose(chosen);

    final filter = profile.warningFilter;
    final german = filter.countryCode == 'DE';
    final district = german ? filter.ownKreisSchluessel : null;
    final state = district == null
        ? null
        : germanStateForKreisSchluessel(district);
    final place = district == null
        ? null
        : ref.watch(dwdAreasProvider).value?.describeDistrict(district)?.name ??
              district;
    // "No warning is in force" is not to be read off a device that has not
    // asked, or not lately (#138).
    final status = ref.watch(warningPollStatusProvider).value;
    final current =
        status != null &&
        warningFreshness(
              status,
              countryCode: profile.countryCode,
              now: DateTime.now(),
            ).freshness ==
            WarningFreshness.current;
    final followed = german
        ? filter.extraRegions.where((region) => region.isPlaced).toList()
        : const [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Inset(
              child: Text(
                l10n.warningNotifyTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 4),
            _Inset(
              child: Text(
                enabled ? l10n.warningNotifyIntro : l10n.warningNotifyOff,
                style: theme.textTheme.bodySmall,
              ),
            ),
            if (german && district == null) ...[
              const SizedBox(height: 12),
              _Inset(child: Text(l10n.warningNotifyNoDistrict)),
              const SizedBox(height: 8),
              _Inset(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FollowedPlacesScreen(profile: profile),
                    ),
                  ),
                  icon: const Icon(Icons.location_on_outlined),
                  label: Text(l10n.followedPlacesOpen),
                ),
              ),
            ],
            // In Berlin and Hamburg the city is the Land, and there is
            // nothing to choose between.
            if (district != null &&
                state != null &&
                !WarningNotificationScope.districtIsItsState(district)) ...[
              const SizedBox(height: 4),
              RadioGroup<bool>(
                groupValue: scope.ownState,
                onChanged: (ownState) =>
                    choose(scope.copyWith(ownState: ownState)),
                child: Column(
                  children: [
                    RadioListTile<bool>(
                      value: false,
                      title: Text(l10n.warningNotifyDistrictOnly(place!)),
                      subtitle: Text(
                        l10n.warningNotifyDistrictOnlyHint,
                      ),
                    ),
                    RadioListTile<bool>(
                      value: true,
                      title: Text(
                        l10n.warningNotifyDistrictAndState(place, state.nameDe),
                      ),
                      subtitle: Text(
                        l10n.warningNotifyDistrictAndStateHint,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            // Without a place of one's own the followed ones are all there
            // is, and leaving them out would leave nothing.
            if (district != null && followed.isNotEmpty)
              SwitchListTile(
                title: Text(l10n.warningNotifyFollowed),
                subtitle: Text(
                  [
                    for (final region in followed)
                      region.label ?? warningRegionTitle(ref, region),
                  ].join(', '),
                ),
                value: scope.followedPlaces,
                onChanged: (value) =>
                    choose(scope.copyWith(followedPlaces: value)),
              ),
            const SizedBox(height: 16),
            _Inset(
              child: DropdownButtonFormField<WarningSeverity>(
                key: ValueKey(scope.minimum),
                initialValue: scope.minimum,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.warningNotifyLevel,
                  helperText: l10n.warningNotifyLevelHint(
                    l10n.warningSeverityModerate,
                  ),
                  helperMaxLines: 3,
                ),
                items: [
                  for (final level in WarningNotificationScope.levels)
                    DropdownMenuItem(
                      value: level,
                      child: Text(localizeWarningSeverity(l10n, level)),
                    ),
                ],
                onChanged: (level) => choose(scope.copyWith(minimum: level)),
              ),
            ),
            // From the lowest level up there is nothing to make an
            // exception from.
            if (district != null && scope.minimum != WarningSeverity.minor) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                title: Text(l10n.warningNotifyOwnHazards(place!)),
                subtitle: Text(l10n.warningNotifyOwnHazardsHint),
                value: scope.ownHazards,
                onChanged: (value) => choose(scope.copyWith(ownHazards: value)),
              ),
            ],
            if (ref.watch(ringingWarningsProvider(filter)).value case final now?
                when current) ...[
              const SizedBox(height: 12),
              _Inset(
                child: Text(
                  l10n.warningNotifyNow(now.running, now.ringing),
                ),
              ),
            ],
            if (german) ...[
              const SizedBox(height: 12),
              _Inset(
                child: Text(
                  l10n.warningNotifyNationwide,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Inset extends StatelessWidget {
  const _Inset({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: child,
  );
}
