import 'package:flutter/material.dart';

import '../../../core/feel.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../core/calendar_day.dart';
import '../../../core/content_swap.dart';
import '../../../local_db/database.dart';
import '../application/built_in_template_l10n.dart';
import '../application/built_in_templates.dart' show noEmergencyCallTemplateId;
import '../application/checklist_controller.dart';
import '../application/checklist_providers.dart';
import '../application/checklist_satisfaction.dart';
import '../../inventory/application/inventory_providers.dart';
import '../../inventory/application/stock_today.dart';
import '../../inventory/presentation/supply_groups_screen.dart';
import '../../maps/presentation/nearby_screen.dart';
import '../../../model/categories.dart';
import '../../../core/error_text.dart';

class ChecklistDetailScreen extends ConsumerStatefulWidget {
  const ChecklistDetailScreen({
    super.key,
    required this.template,
    required this.householdId,
  });

  final ChecklistTemplate template;
  final String householdId;

  @override
  ConsumerState<ChecklistDetailScreen> createState() =>
      _ChecklistDetailScreenState();
}

class _ChecklistDetailScreenState extends ConsumerState<ChecklistDetailScreen> {
  final _newItemController = TextEditingController();

  @override
  void dispose() {
    _newItemController.dispose();
    super.dispose();
  }

  Future<void> _addItem() async {
    final title = _newItemController.text.trim();
    if (title.isEmpty) return;
    // Emptied at once, so that Enter pressed twice is one line, and given
    // back when the line was not stored rather than lost with the write --
    // unless something new has been typed meanwhile.
    _newItemController.clear();
    final stored = await _write(
      () => ref
          .read(checklistControllerProvider(widget.householdId))
          .addItem(templateClientId: widget.template.clientId, title: title),
    );
    if (!stored && mounted && _newItemController.text.isEmpty) {
      _newItemController.text = title;
    }
  }

  /// Runs a write somebody asked for, and says so when it fails (#435).
  ///
  /// Adding and ticking were started and not waited for, linking and
  /// deleting waited for with nothing to catch them: a database that
  /// refused the line put it into the error log, and the list went on as
  /// if it were stored. The messenger is taken before the write, because
  /// the screen may have been closed by the time it fails, and the
  /// message belongs on whatever is showing then.
  Future<bool> _write(Future<void> Function() write) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await write();
      return true;
    } catch (error) {
      Feel.failed();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(describeError(l10n, error))));
      return false;
    }
  }

  /// A list about food: the BLE's groups per person, which the
  /// supply-groups screen sets against the household's own stores (#31).
  bool get _food =>
      ChecklistCategory.values.asNameMap()[widget.template.category] ==
      ChecklistCategory.food;

  /// What this list leads to, above its first line.
  Widget? get _link => widget.template.clientId == noEmergencyCallTemplateId
      ? const _EmergencyPlacesLink()
      : _food
      ? _SupplyGroupsLink(householdId: widget.householdId)
      : null;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final link = _link;
    final itemsAsync = ref.watch(
      checklistItemsProvider(widget.template.clientId),
    );
    final controller = ref.read(
      checklistControllerProvider(widget.householdId),
    );
    final inventory =
        ref.watch(inventoryItemsProvider(widget.householdId)).value ?? const [];
    final inventoryById = {for (final item in inventory) item.clientId: item};
    final language = Localizations.localeOf(context).languageCode;
    // The line under an item and its tick say the same thing: what is on
    // the shelf today, which for a pack in daily use is less than its
    // count (#272), and follows the day.
    final today = ref.watch(calendarDayProvider);

    return Scaffold(
      appBar: AppBar(title: Text(widget.template.titleIn(language))),
      body: Column(
        children: [
          Expanded(
            child: ContentSwap(
              child: itemsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) =>
                    Center(child: Text(describeError(l10n, error))),
                data: (items) => ListView.builder(
                  itemCount: items.length + (link == null ? 0 : 1),
                  itemBuilder: (context, index) {
                    if (link != null) {
                      if (index == 0) return link;
                      index -= 1;
                    }
                    final item = items[index];
                    final linked = inventoryById[item.linkedInventoryItemId];
                    final complete = isChecklistItemSatisfied(
                      item,
                      inventoryById,
                      now: today,
                    );
                    final supplied = complete && !item.isChecked;
                    return CheckboxListTile(
                      value: complete,
                      onChanged: supplied
                          ? null
                          : (_) async {
                              // Packing a Notgepäck is one hand on the
                              // phone and one in a cupboard. Felt once the
                              // tick is stored, not before.
                              if (await _write(
                                () => controller.toggleItem(item),
                              )) {
                                Feel.chose();
                              }
                            },
                      title: Text(
                        item.titleIn(language),
                        style: complete
                            ? const TextStyle(
                                decoration: TextDecoration.lineThrough,
                              )
                            : null,
                      ),
                      subtitle: linked == null
                          ? null
                          : Text(
                              l10n.checklistLinkedStock(
                                linked.name,
                                _amount(l10n, stockToday(linked, now: today)),
                                linked.unit,
                              ),
                            ),
                      secondary: PopupMenuButton<_ItemAction>(
                        tooltip: l10n.moreActions,
                        onSelected: (action) async {
                          switch (action) {
                            case _ItemAction.link:
                              final id = await _chooseInventoryItem(
                                context,
                                inventory,
                                item.linkedInventoryItemId,
                                l10n,
                              );
                              if (id != null && mounted) {
                                await _write(
                                  () => controller.linkInventoryItem(
                                    item,
                                    id == _unlinkStock ? null : id,
                                  ),
                                );
                              }
                              break;
                            case _ItemAction.delete:
                              await _write(() => controller.deleteItem(item));
                              break;
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: _ItemAction.link,
                            child: Text(l10n.checklistLinkStockAction),
                          ),
                          PopupMenuItem(
                            value: _ItemAction.delete,
                            child: Text(
                              l10n.deleteItemAction(item.titleIn(language)),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newItemController,
                      decoration: InputDecoration(
                        hintText: l10n.addChecklistItemHint,
                        border: const OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _addItem(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _addItem,
                    child: Text(l10n.addButton),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// "29,3" in German and "29.3" in English, and "30" rather than the
  /// "30.0" a double prints by itself.
  static String _amount(AppLocalizations l10n, double value) =>
      NumberFormat.decimalPattern(l10n.localeName).format(value);

  Future<String?> _chooseInventoryItem(
    BuildContext context,
    List<InventoryItem> items,
    String? selected,
    AppLocalizations l10n,
  ) {
    return showDialog<String?>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.checklistLinkStockTitle),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, _unlinkStock),
            child: ListTile(
              leading: const Icon(Icons.link_off),
              title: Text(l10n.checklistUnlinkStockAction),
              contentPadding: EdgeInsets.zero,
            ),
          ),
          for (final item in items)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, item.clientId),
              child: ListTile(
                leading: Icon(
                  item.clientId == selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                ),
                title: Text(item.name),
                subtitle: Text(
                  '${_amount(l10n, stockToday(item))} ${item.unit}'.trim(),
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.checklistNoStockToLink),
            ),
        ],
      ),
    );
  }
}

enum _ItemAction { link, delete }

const _unlinkStock = '__unlink__';

/// From "Notruf geht nicht" to the nearest hospital, police and fire
/// station in the offline map (#527).
///
/// The one step of that list the app can do itself, and it needs no
/// network, which is why somebody is reading the list.
class _EmergencyPlacesLink extends StatelessWidget {
  const _EmergencyPlacesLink();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: ListTile(
        leading: const Icon(Icons.local_hospital_outlined),
        title: Text(l10n.nearbyHelpTitle),
        subtitle: Text(l10n.nearbyHelpHint),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const NearbyScreen.help()),
        ),
      ),
    );
  }
}

/// Where a food list's amounts meet the stores (#31).
///
/// The list says "3,5 kg Getreide pro Person für 10 Tage" and can only be
/// ticked. The supply-groups screen holds the same BLE groups against what
/// the household has tagged, scaled to its own people and days -- the
/// answer the tick box cannot give. A link rather than a copy: two places
/// working the groups out would be two answers.
class _SupplyGroupsLink extends StatelessWidget {
  const _SupplyGroupsLink({required this.householdId});

  final String householdId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: ListTile(
        leading: const Icon(Icons.donut_small_outlined),
        title: Text(l10n.supplyGroupsTitle),
        subtitle: Text(l10n.checklistFoodGroupsHint),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SupplyGroupsScreen(householdId: householdId),
          ),
        ),
      ),
    );
  }
}
