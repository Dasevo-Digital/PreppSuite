import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../checklists/application/built_in_template_l10n.dart';
import '../../checklists/application/checklist_providers.dart';
import '../../checklists/presentation/checklist_detail_screen.dart';

/// A row under the blackout clock that leads to another part of the app.
class OutageLink extends StatelessWidget {
  const OutageLink({
    super.key,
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

/// The way to one of the household's built-in lists, while it has it: a
/// row that opens nothing would be worse than none.
class OutageListLink extends ConsumerWidget {
  const OutageListLink({
    super.key,
    required this.householdId,
    required this.templateId,
  });

  final String householdId;
  final String templateId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final template = ref
        .watch(checklistTemplatesProvider(householdId))
        .value
        ?.where((list) => list.clientId == templateId)
        .firstOrNull;
    if (template == null) return const SizedBox.shrink();
    return OutageLink(
      icon: Icons.checklist_rtl,
      title: template.titleIn(l10n.localeName),
      subtitle: l10n.checklistsTitle,
      open: (_) => ChecklistDetailScreen(
        template: template,
        householdId: householdId,
      ),
    );
  }
}
