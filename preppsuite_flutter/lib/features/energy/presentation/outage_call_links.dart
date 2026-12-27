import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../checklists/application/built_in_templates.dart';
import '../../maps/presentation/nearby_screen.dart';
import 'outage_link.dart';

/// From a blackout to the emergency call that does not go through (#527).
///
/// When the power stays away, the telephones follow: the router at once,
/// the mobile network once its batteries are empty. So the clock leads to
/// the list for that, and straight to the nearest hospital, police and
/// fire station in the offline map. The second needs no household and no
/// list.
class OutageCallLinks extends StatelessWidget {
  const OutageCallLinks({super.key, this.householdId});

  final String? householdId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.outageCallTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(l10n.outageCallBody),
        const SizedBox(height: 8),
        if (householdId case final household?)
          OutageListLink(
            householdId: household,
            templateId: noEmergencyCallTemplateId,
          ),
        OutageLink(
          icon: Icons.local_hospital_outlined,
          title: l10n.nearbyHelpTitle,
          subtitle: l10n.nearbyHelpHint,
          open: (_) => const NearbyScreen.help(),
        ),
      ],
    );
  }
}
