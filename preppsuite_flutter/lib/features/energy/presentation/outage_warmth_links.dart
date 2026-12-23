import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../checklists/application/built_in_template_l10n.dart';
import '../../checklists/application/built_in_templates.dart';
import '../../checklists/application/checklist_providers.dart';
import '../../checklists/presentation/checklist_detail_screen.dart';
import '../../first_aid/application/first_aid_guides.dart';
import '../../first_aid/presentation/first_aid_guide_screen.dart';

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
          _Link(
            icon: Icons.medical_services_outlined,
            title: guide.title,
            subtitle: l10n.firstAidTitle,
            open: (_) => FirstAidGuideScreen(guideId: guide.id),
          ),
        if (household != null)
          Consumer(
            builder: (context, ref, _) {
              final template = ref
                  .watch(checklistTemplatesProvider(household))
                  .value
                  ?.where((list) => list.clientId == heatingOutTemplateId)
                  .firstOrNull;
              if (template == null) return const SizedBox.shrink();
              return _Link(
                icon: Icons.checklist_rtl,
                title: template.titleIn(l10n.localeName),
                subtitle: l10n.checklistsTitle,
                open: (_) => ChecklistDetailScreen(
                  template: template,
                  householdId: household,
                ),
              );
            },
          ),
      ],
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.open,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final WidgetBuilder open;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          Navigator.of(context).push(MaterialPageRoute<void>(builder: open)),
    ),
  );
}
