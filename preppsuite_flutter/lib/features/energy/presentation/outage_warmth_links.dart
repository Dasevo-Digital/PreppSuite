import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../checklists/application/built_in_templates.dart';
import '../../first_aid/application/first_aid_guides.dart';
import '../../first_aid/presentation/first_aid_guide_screen.dart';
import 'outage_link.dart';

/// From a blackout to the cold that comes with it (#483).
///
/// The clock counts the refrigerator. In winter the heating is off as
/// well, and what people then light indoors is what kills: a barbecue or
/// a camping stove. So the clock names that in one sentence and leads to
/// the two places that say more, the first aid guide on carbon monoxide
/// and the list for a home without heating. Both work offline.
///
/// The list is the household's own row, so it is offered only with a
/// [householdId] and only while the household still has it.
class OutageWarmthLinks extends StatelessWidget {
  const OutageWarmthLinks({super.key, this.householdId});

  final String? householdId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final guide = firstAidGuide(l10n.localeName, 'carbon-monoxide');
    final household = householdId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.outageWarmthTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(l10n.outageWarmthBody),
        const SizedBox(height: 8),
        if (guide != null)
          OutageLink(
            icon: Icons.medical_services_outlined,
            title: guide.title,
            subtitle: l10n.firstAidTitle,
            open: (_) => FirstAidGuideScreen(guideId: guide.id),
          ),
        if (household != null)
          OutageListLink(
            householdId: household,
            templateId: heatingOutTemplateId,
          ),
      ],
    );
  }
}
