import 'package:flutter/material.dart';

import '../../../core/feel.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../../../model/categories.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../core/app_theme.dart';
import '../../../core/app_ui.dart';
import '../../../core/calendar_day.dart';
import '../../../core/content_swap.dart';
import '../../../local_db/database.dart';
import '../../budget/application/missing_equipment_report.dart';
import '../../household/application/household_providers.dart';
import '../application/built_in_template_l10n.dart';
import '../application/checklist_category_l10n.dart';
import '../application/checklist_kind_l10n.dart';
import '../application/checklist_controller.dart';
import '../application/checklist_providers.dart';
import '../application/checklist_satisfaction.dart';
import '../../inventory/application/inventory_providers.dart';
import 'checklist_detail_screen.dart';
import '../../../core/error_text.dart';
import '../../../core/name_order.dart';

class ChecklistListScreen extends ConsumerWidget {
  const ChecklistListScreen({super.key, required this.householdId});

  final String householdId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final templatesAsync = ref.watch(checklistTemplatesProvider(householdId));

    // Once for the screen, not once per row. See
    // [checklistProgressByTemplate] for what it used to cost.
    final inventory =
        ref.watch(inventoryItemsProvider(householdId)).value ?? const [];
    final progress = checklistProgressByTemplate(
      items:
          ref.watch(allChecklistItemsProvider(householdId)).value ?? const [],
      inventoryById: {for (final item in inventory) item.clientId: item},
      // A linked pack in daily use is counted down to today (#272).
      now: ref.watch(calendarDayProvider),
    );

    // Two tabs rather than two headings down one list: the question
    // "what do I do now" is asked at a different moment from "what
    // should I have", and the answer to one must not be something to
    // scroll past to reach the other.
    return DefaultTabController(
      length: ChecklistKind.values.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.checklistsTitle),
          actions: [
            IconButton(
              icon: const Icon(Icons.picture_as_pdf_outlined),
              tooltip: l10n.exportPdfButton,
              onPressed: () => _exportMissingEquipmentPdf(context, ref),
            ),
          ],
          bottom: TabBar(
            tabs: [
              for (final kind in ChecklistKind.values)
                Tab(
                  icon: Icon(checklistKindIcon(kind)),
                  text: localizeChecklistKind(l10n, kind),
                ),
            ],
          ),
        ),
        body: ContentSwap(
          child: templatesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) =>
                Center(child: Text(describeError(l10n, error))),
            data: (templates) => templates.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        l10n.checklistsEmpty,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  )
                : TabBarView(
                    children: [
                      for (final kind in ChecklistKind.values)
                        _GroupedTemplateList(
                          kind: kind,
                          progress: progress,
                          templates: [
                            for (final template in templates)
                              if (ChecklistKind.fromName(template.kind) == kind)
                                template,
                          ],
                          householdId: householdId,
                          l10n: l10n,
                        ),
                    ],
                  ),
          ),
        ),
        floatingActionButton: Builder(
          // Its own context, so the button can read which tab is open —
          // a new list almost always belongs in the part that is being
          // looked at, and asking again would be asking twice.
          builder: (context) => FloatingActionButton.extended(
            onPressed: () => _showCreateTemplateDialog(
              context,
              ref,
              l10n,
              ChecklistKind.values[DefaultTabController.of(context).index],
            ),
            icon: const Icon(Icons.add),
            label: Text(l10n.createTemplateButton),
          ),
        ),
      ),
    );
  }

  Future<void> _exportMissingEquipmentPdf(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final language = Localizations.localeOf(context).languageCode;
    final householdName = ref.read(householdProfileProvider).value?.name ?? '';
    final db = ref.read(appDatabaseProvider);

    final strings = MissingEquipmentReportStrings(
      title: l10n.pdfReportTitle,
      generatedOn: l10n.pdfGeneratedOn(
        DateFormat.yMMMMd(locale).add_Hm().format(DateTime.now()),
      ),
      checklistSectionTitle: l10n.pdfChecklistSectionTitle,
      noMissingChecklistItems: l10n.pdfNoMissingChecklistItems,
      inventorySectionTitle: l10n.pdfInventorySectionTitle,
      noLowStockItems: l10n.pdfNoLowStockItems,
      columnItem: l10n.pdfColumnItem,
      columnQuantity: l10n.pdfColumnQuantity,
      columnMinQuantity: l10n.pdfColumnMinQuantity,
      columnUnit: l10n.pdfColumnUnit,
    );

    await Printing.layoutPdf(
      onLayout: (_) => const MissingEquipmentReport().build(
        db: db,
        householdId: householdId,
        householdName: householdName,
        strings: strings,
        languageCode: language,
      ),
    );
  }

  Future<void> _showCreateTemplateDialog(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    ChecklistKind initialKind,
  ) async {
    final titleController = TextEditingController();
    var category = ChecklistCategory.custom;
    var kind = initialKind;
    var saving = false;
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: Text(l10n.createTemplateTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.templateTitleLabel),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<ChecklistCategory>(
                isExpanded: true,
                initialValue: category,
                decoration: InputDecoration(labelText: l10n.categoryLabel),
                items: [
                  for (final value in ChecklistCategory.values)
                    DropdownMenuItem(
                      value: value,
                      child: Text(localizeChecklistCategory(l10n, value)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => category = value);
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<ChecklistKind>(
                isExpanded: true,
                initialValue: kind,
                decoration: InputDecoration(
                  labelText: l10n.checklistKindLabel,
                  helperText: describeChecklistKind(l10n, kind),
                  helperMaxLines: 2,
                ),
                items: [
                  for (final value in ChecklistKind.values)
                    DropdownMenuItem(
                      value: value,
                      child: Text(localizeChecklistKind(l10n, value)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => kind = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                MaterialLocalizations.of(dialogContext).cancelButtonLabel,
              ),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final title = titleController.text.trim();
                      if (title.isEmpty) return;
                      setState(() => saving = true);
                      try {
                        await ref
                            .read(checklistControllerProvider(householdId))
                            .createTemplate(
                              title: title,
                              category: category,
                              kind: kind,
                            );
                      } catch (error) {
                        // Closed only once the list is stored (#435). It
                        // was closed at once, and a list the database
                        // refused was simply not there afterwards; now
                        // the dialog stays, with what was typed in it.
                        Feel.failed();
                        if (dialogContext.mounted) {
                          setState(() => saving = false);
                        }
                        messenger
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(describeError(l10n, error)),
                            ),
                          );
                        return;
                      }
                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                      }
                    },
              child: Text(l10n.createButton),
            ),
          ],
        ),
      ),
    );
  }
}

/// The templates under their category headings.
///
/// Flat was fine with three lists. With ten it is a wall, and the whole
/// point of the built-in set is that someone can see at a glance which
/// area they have not thought about yet.
class _GroupedTemplateList extends StatelessWidget {
  const _GroupedTemplateList({
    required this.kind,
    required this.templates,
    required this.progress,
    required this.householdId,
    required this.l10n,
  });

  final ChecklistKind kind;
  final List<ChecklistTemplate> templates;

  /// Worked out once for the whole screen, keyed by template.
  final Map<String, ({int done, int total})> progress;
  final String householdId;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    if (templates.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            l10n.checklistKindEmpty,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      );
    }

    // Grouped in the enum's declaration order rather than the order rows
    // happen to come back in, so the sections do not move around when a
    // template is renamed.
    final byCategory = <ChecklistCategory, List<ChecklistTemplate>>{};
    for (final template in templates) {
      byCategory
          .putIfAbsent(
            ChecklistCategory.fromName(template.category),
            () => [],
          )
          .add(template);
    }

    // Within a section by the title as it is read, the way the inventory
    // sorts (#283): the database orders by the stored title, which is the
    // German one for a built-in list and binary for all of them, so a
    // Spanish reader got the German order and "übungen" came last.
    final language = Localizations.localeOf(context).languageCode;
    final sections = [
      for (final category in ChecklistCategory.values)
        if (byCategory[category] case final group?)
          (category, sortedByName(group, (t) => t.titleIn(language))),
    ];

    return ListView.builder(
      // One row ahead of the sections: the tab label is two words, and
      // two words are not enough to say which of the two lists somebody
      // is looking at.
      itemCount: sections.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              describeChecklistKind(l10n, kind),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }

        final (category, group) = sections[index - 1];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeading(
                localizeChecklistCategory(l10n, category),
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.xs,
                  AppSpace.lg,
                  AppSpace.xs,
                  AppSpace.sm,
                ),
              ),
              Card(
                child: Column(
                  children: [
                    for (final template in group)
                      _TemplateTile(
                        template: template,
                        progress: progress[template.clientId],
                        householdId: householdId,
                        l10n: l10n,
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TemplateTile extends ConsumerWidget {
  const _TemplateTile({
    required this.template,
    required this.progress,
    required this.householdId,
    required this.l10n,
  });

  final ChecklistTemplate template;

  /// This list's share of the screen's one pass. Null where the list has
  /// no items, which is a list with nothing to report rather than one
  /// that is nought out of nought.
  final ({int done, int total})? progress;

  final String householdId;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watches nothing. It is handed its figures and reads the controller
    // only when one of its menu items is chosen.
    final language = Localizations.localeOf(context).languageCode;
    return ListTile(
      leading: IconBadge(
        checklistCategoryIcon(ChecklistCategory.fromName(template.category)),
      ),
      title: Text(template.titleIn(language)),
      // "Vorlage" as a word in the line rather than a chip beside the
      // title. Nineteen rows said it nineteen times, each in a box of its
      // own, and the box took the title's width away; what a row has to
      // show first is how far the list has got.
      subtitle: progress == null && !template.isBuiltIn
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  [
                    if (progress case final progress?)
                      l10n.checklistProgress(progress.done, progress.total),
                    if (template.isBuiltIn) l10n.builtInBadge,
                  ].join(' · '),
                ),
                if (progress case final progress? when progress.total > 0) ...[
                  const SizedBox(height: 6),
                  ThinMeter(
                    value: progress.done / progress.total,
                    height: 4,
                  ),
                ],
              ],
            ),
      trailing: PopupMenuButton<_TemplateAction>(
        onSelected: (action) async {
          final controller = ref.read(
            checklistControllerProvider(householdId),
          );
          // Taken before the write: a deleted list takes this row with it.
          final messenger = ScaffoldMessenger.of(context);
          try {
            switch (action) {
              case _TemplateAction.duplicate:
                await controller.duplicateTemplate(
                  template,
                  languageCode: language,
                );
              case _TemplateAction.delete:
                await controller.deleteTemplate(template);
                // No dialog and no undo behind this one: it happens on a
                // menu tap and the list is simply gone -- felt once it
                // is, not before.
                Feel.removed();
            }
          } catch (error) {
            // Both were started and not waited for (#435): a refused
            // write went into the error log and nowhere else.
            Feel.failed();
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(describeError(l10n, error))),
              );
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _TemplateAction.duplicate,
            child: Text(l10n.duplicateTemplateAction),
          ),
          if (!template.isBuiltIn)
            PopupMenuItem(
              value: _TemplateAction.delete,
              child: Text(l10n.deleteTemplateAction),
            ),
        ],
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChecklistDetailScreen(
            template: template,
            householdId: householdId,
          ),
        ),
      ),
    );
  }
}

enum _TemplateAction { duplicate, delete }
