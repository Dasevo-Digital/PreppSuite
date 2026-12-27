import '../../../core/calendar_day.dart';
import '../../household/application/review_providers.dart';
import '../../household/presentation/review_screen.dart';
import '../../inventory/application/inventory_numbers.dart';

import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/progress_text.dart';
import '../../../core/portable_data.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../search/presentation/app_search_screen.dart';
import 'status_lights_row.dart';
import '../../settings/presentation/missing_data_folder_notice.dart';
import '../../../local_db/database.dart';
import '../../../model/categories.dart';
import '../../../model/household_profile.dart';
import '../../inventory/application/charge_reminder_provider.dart';
import '../../inventory/application/inventory_category_l10n.dart';
import '../../inventory/application/inventory_providers.dart';
import '../../inventory/presentation/inventory_item_form_screen.dart';
import '../../inventory/application/supply_calculator.dart';
import '../../checklists/application/checklist_providers.dart';
import '../../checklists/application/checklist_satisfaction.dart';
import '../../warnings/application/warning_coverage.dart';
import '../../warnings/application/warning_freshness.dart';
import '../../warnings/application/warning_providers.dart';
import '../../warnings/application/warning_relevance.dart';
import '../../tour/presentation/tour_offer_card.dart';
import '../application/home_overview.dart';
import '../application/shell_layout.dart';
import 'operational_briefing_card.dart';
import '../../inventory/application/device_charge.dart';
import '../../inventory/application/inventory_controller.dart';
import '../../warnings/presentation/warning_translation_sections.dart';

/// The first thing the app shows: what state this household is in.
///
/// Every card answers one question and then hands over to the screen that
/// can do something about it — this one shows and does not edit, so there
/// is never a second place where a number can be changed and drift out of
/// step with the first.
class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({
    super.key,
    required this.profile,
    required this.onNavigate,
  });

  final HouseholdProfile profile;
  final ValueChanged<ShellDestination> onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final inventory = ref.watch(inventoryItemsProvider(profile.id));
    // Counted from today, so built again when the day changes (#262).
    final today = ref.watch(calendarDayProvider);
    final items = inventory.value ?? const <InventoryItem>[];
    final overview = summarizeInventory(items, now: today);

    final cards = <Widget>[
      _AttentionCard(
        householdId: profile.id,
        overview: overview,
        items: items,
        onOpen: () => onNavigate(ShellDestination.inventory),
      ),
      _WarningCard(
        profile: profile,
        onOpen: () => onNavigate(ShellDestination.warnings),
      ),
      _ChecklistCard(
        householdId: profile.id,
        onOpen: () => onNavigate(ShellDestination.checklists),
      ),
      _ResourceCard(
        overview: overview,
        onOpen: () => onNavigate(ShellDestination.inventory),
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navOverview),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: l10n.searchTitle,
            onPressed: () => openAppSearch(context, profile, onNavigate),
          ),
          const TourButton(),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              constraints.maxWidth >= 1000 &&
              MediaQuery.textScalerOf(context).scale(16) <= 22;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // First on the first screen, above even the empty-household
              // card -- because when the data folder is missing, an empty
              // household is exactly what this screen would otherwise be
              // explaining, with the wrong explanation.
              if (portableLocation.missingChoice case final chosen?) ...[
                MissingDataFolderNotice(path: chosen),
                const SizedBox(height: 16),
              ],
              // Above the first-item card: on a new household it says
              // where things are before that card says what to do first.
              if (TourOfferCard.showsFor(ref, profile)) ...[
                TourOfferCard(profile: profile),
                const SizedBox(height: 12),
              ],
              if (items.any(hasInvalidInventoryNumbers))
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.warning_amber),
                    title: Text(l10n.inventoryInvalidNumbers),
                    onTap: () => onNavigate(ShellDestination.inventory),
                  ),
                ),
              if (inventory.hasValue && items.isEmpty) ...[
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.overviewStartTitle,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(l10n.overviewStartHint),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          icon: const Icon(Icons.add),
                          label: Text(l10n.overviewAddFirst),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => InventoryItemFormScreen(
                                householdId: profile.id,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              OperationalBriefingCard(
                profile: profile,
                onNavigate: onNavigate,
              ),
              const SizedBox(height: 12),
              // Above the cards, because it answers the question they
              // are read to work out. Not shown on a household that has
              // recorded nothing at all: there the card above already
              // says what to do first, and two grey lamps under it would
              // only repeat it in a duller voice.
              if (items.isNotEmpty) ...[
                StatusLightsRow(profile: profile, onNavigate: onNavigate),
                const SizedBox(height: 12),
              ],
              _SupplyCard(
                profile: profile,
                items: items,
                onOpen: () => onNavigate(ShellDestination.inventory),
              ),
              const SizedBox(height: 12),
              _CardColumns(cards: cards, wide: wide),
            ],
          );
        },
      ),
    );
  }
}

/// Die Karten der Übersicht, zweispaltig ab 1000 Pixeln.
///
/// Vorher ein `Wrap`. Der legt zeilenweise aus, und eine Zeile ist so hoch
/// wie ihre höchste Karte: neben der hohen "Braucht Aufmerksamkeit" liess
/// die kurze "Warnungen" darunter Leere stehen, bis die nächste Zeile
/// begann. Auf einem Haushalt ohne Warnung war das der grösste leere Fleck
/// des Bildschirms.
///
/// Zwei Spalten, die unabhängig voneinander stapeln, schliessen die Lücke,
/// ohne irgendetwas zu verschieben: die Karten wechseln sich ab, also steht
/// dieselbe links und dieselbe rechts wie zuvor. Nur rückt die untere
/// Karte jeder Spalte dicht an ihre obere heran.
///
/// Die Vorlesereihenfolge folgt jetzt den Spalten, nicht den Zeilen -- erst
/// die linke von oben nach unten, dann die rechte. Das ist die Reihenfolge,
/// in der auch ein sehender Blick eine Spalte liest; über Zeilen zu lesen
/// hat keinen Sinn mehr, sobald die Karten nicht mehr auf einer Linie
/// enden.
class _CardColumns extends StatelessWidget {
  const _CardColumns({required this.cards, required this.wide});

  final List<Widget> cards;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, card) in cards.indexed) ...[
            if (index > 0) const SizedBox(height: 12),
            card,
          ],
        ],
      );
    }

    final left = <Widget>[];
    final right = <Widget>[];
    for (final (index, card) in cards.indexed) {
      (index.isEven ? left : right).add(card);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _Stack(cards: left)),
        const SizedBox(width: 12),
        Expanded(child: _Stack(cards: right)),
      ],
    );
  }
}

class _Stack extends StatelessWidget {
  const _Stack({required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, card) in cards.indexed) ...[
        if (index > 0) const SizedBox(height: 12),
        card,
      ],
    ],
  );
}

/// A card with a heading, a body and one place it leads.
class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.icon,
    required this.title,
    required this.child,
    required this.onOpen,
    this.trailing,
    this.tone,
    this.footer,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final VoidCallback onOpen;
  final Widget? trailing;

  /// Shown under the card's own body and outside its tap target: it
  /// carries a button of its own, and a row that both navigates and acts
  /// is a row that does the wrong one.
  final Widget? footer;

  /// Colours the heading when the card is reporting a problem. Left null
  /// for the ordinary case, so that a coloured heading means something.
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        icon,
                        size: 20,
                        color: tone ?? theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: tone,
                          ),
                        ),
                      ),
                      ?trailing,
                      // The whole card is the way in, and this says so.
                      // It used to be a line "Öffnen" of its own under
                      // every card: forty pixels a card, five cards, the
                      // same word.
                      Icon(
                        Icons.chevron_right,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                        semanticLabel: AppLocalizations.of(
                          context,
                        )!.overviewOpen,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  child,
                ],
              ),
            ),
          ),
          if (footer != null) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 8, 2),
              child: footer,
            ),
          ],
        ],
      ),
    );
  }
}

/// Water and calories against ten days for this household.
class _SupplyCard extends StatelessWidget {
  const _SupplyCard({
    required this.profile,
    required this.items,
    required this.onOpen,
  });

  final HouseholdProfile profile;
  final List<InventoryItem> items;
  final VoidCallback onOpen;

  /// The BBK's own planning horizon, and the one every table in the app
  /// is written for. The inventory screen lets it be changed; here it is
  /// fixed, because an overview that answers a different question every
  /// time it is opened is not an overview.
  static const days = 10;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final household = SupplyHousehold(
      adults: profile.personCount,
      children: profile.children,
      dogs: profile.dogs,
      cats: profile.cats,
    );
    final result = inventoryNumbersOrNull(
      () => calculateSupply(
        items: items,
        days: days,
        household: household,
      ),
    );

    if (result == null) {
      return _OverviewCard(
        icon: Icons.inventory_2_outlined,
        title: l10n.overviewSupplyTitle(days),
        onOpen: onOpen,
        child: Text(l10n.inventoryInvalidNumbers),
      );
    }

    return _OverviewCard(
      icon: Icons.inventory_2_outlined,
      title: l10n.overviewSupplyTitle(days),
      onOpen: onOpen,
      child: Column(
        children: [
          _Meter(
            label: l10n.supplyCalculatorWaterLabel,
            current: result.waterCurrentLiters,
            target: result.waterTargetLiters,
            text: l10n.overviewSupplyWater(
              NumberFormat.decimalPatternDigits(
                locale: l10n.localeName,
                decimalDigits: 1,
              ).format(result.waterCurrentLiters),
              NumberFormat.decimalPatternDigits(
                locale: l10n.localeName,
                decimalDigits: 1,
              ).format(result.waterTargetLiters),
            ),
          ),
          const SizedBox(height: 12),
          _Meter(
            label: l10n.supplyCalculatorCaloriesLabel,
            current: result.caloriesCurrent.toDouble(),
            target: result.caloriesTarget.toDouble(),
            text: l10n.overviewSupplyCalories(
              result.caloriesCurrent,
              result.caloriesTarget,
            ),
          ),
        ],
      ),
    );
  }
}

/// A labelled bar. Deliberately a bar and not a ring: two of them stacked
/// compare at a glance, and the number beside it is the actual answer.
class _Meter extends StatelessWidget {
  const _Meter({
    required this.label,
    required this.current,
    required this.target,
    required this.text,
  });

  final String label;
  final double current;
  final double target;
  final String text;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final progress = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
    final short = progress < 1;

    // One gauge, so one thing to hear: without this a screen reader stops
    // three times — on the name, on the figure, and on the bar — and the
    // three only mean anything together. The bar keeps the percentage as
    // its value, which is what it adds over the figure beside it.
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(label, style: theme.textTheme.labelLarge),
              Text(
                text,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: short
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Ochre until the target is reached, as on the lamp above: green
          // on a bar that is a third full said the opposite of its number.
          LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            color: short ? theme.colorScheme.tertiary : null,
            semanticsValue: percentValue(l10n, progress),
          ),
        ],
      ),
    );
  }
}

/// What is expired, running low or about to run out.
class _AttentionCard extends ConsumerWidget {
  const _AttentionCard({
    required this.householdId,
    required this.overview,
    required this.items,
    required this.onOpen,
  });

  final String householdId;
  final InventoryOverview overview;
  final List<InventoryItem> items;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    // The equipment check belongs on this card rather than on a screen of
    // its own. "What wants doing" is one question, and it was answered in
    // two places — here for the supplies, and by a notification for the
    // power banks that arrived and was dismissed. Two answers means one of
    // them stops being read.
    final check = ref.watch(chargeCheckProvider);
    // And the devices that carry a check of their own (#179), beside the
    // household's one for everything else.
    final devices = deviceCharges(items);
    final devicesDue = devices.where((d) => d.isDue()).length;
    // The household's own details (#486): only once they are due. On
    // Linux, which cannot plan a notification, this line is the reminder.
    final reviewDue = ref.watch(reviewProvider(householdId))?.isDue ?? false;
    final wanted =
        overview.needsAttention > 0 ||
        check.isDue() ||
        devicesDue > 0 ||
        reviewDue;
    final footer = [
      if (!check.isOff) _ChargeRow(check: check),
      if (devices.isNotEmpty) _DeviceChargeRow(devices: devices),
      if (reviewDue) _ReviewRow(householdId: householdId),
    ];

    return _OverviewCard(
      icon: wanted ? Icons.error_outline : Icons.check_circle_outline,
      title: l10n.overviewAttentionTitle,
      tone: wanted ? theme.colorScheme.error : null,
      onOpen: onOpen,
      footer: footer.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: footer,
            ),
      child: overview.isEmpty
          ? Text(l10n.overviewNothingStored, style: theme.textTheme.bodyMedium)
          : Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Stat(
                  value: overview.expired,
                  label: l10n.overviewExpired,
                  emphasise: overview.expired > 0,
                ),
                _Stat(
                  value: overview.lowStock,
                  label: l10n.overviewLowStock,
                  emphasise: overview.lowStock > 0,
                ),
                _Stat(
                  value: overview.expiringSoon,
                  label: l10n.overviewExpiringSoon,
                ),
              ],
            ),
    );
  }
}

/// When the rechargeable equipment is next due, and a way to say it is
/// done.
///
/// The reminder was a notification and nothing besides: it arrived, it was
/// dismissed, and the app went on knowing nothing about whether anybody
/// had looked. So there was no such thing as overdue. Confirming it here
/// is what turns a blind interval into something that follows the shelf.
class _ChargeRow extends ConsumerWidget {
  const _ChargeRow({required this.check});

  final ChargeCheck check;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final days = check.daysUntilDue();
    final due = check.isDue();

    final detail = switch (days) {
      // Nobody has confirmed one yet. Not the same as being behind: a
      // fresh install has not missed anything.
      null => l10n.overviewChargeNeverChecked,
      0 => l10n.overviewChargeDueToday,
      final int left when left < 0 => l10n.overviewChargeOverdue(-left),
      final int left => l10n.overviewChargeNext(left),
    };

    return Row(
      children: [
        Icon(
          due ? Icons.battery_alert_outlined : Icons.battery_charging_full,
          size: 18,
          color: due ? theme.colorScheme.error : theme.colorScheme.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '${l10n.overviewChargeDue} · $detail',
            style: theme.textTheme.bodySmall,
          ),
        ),
        TextButton(
          onPressed: () => ref.read(chargeCheckProvider.notifier).markChecked(),
          child: Text(l10n.overviewChargeDone),
        ),
      ],
    );
  }
}

/// The devices with a battery check of their own, said in one line: the
/// one that is due or the number that are, or else the next one coming.
class _DeviceChargeRow extends ConsumerWidget {
  const _DeviceChargeRow({required this.devices});

  /// Most urgent first; see [deviceCharges].
  final List<DeviceCharge> devices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final due = [
      for (final device in devices)
        if (device.isDue()) device,
    ];
    final first = devices.first;
    final days = first.daysUntilDue();
    final text = due.isNotEmpty
        ? l10n.deviceChargeOverviewDue(due.length, due.first.item.name)
        : l10n.deviceChargeOverviewNext(
            first.item.name,
            days == null
                ? l10n.overviewChargeNeverChecked
                : l10n.overviewChargeNext(days),
          );

    return Row(
      children: [
        Icon(
          due.isNotEmpty
              ? Icons.battery_alert_outlined
              : Icons.battery_charging_full,
          size: 18,
          color: due.isNotEmpty
              ? theme.colorScheme.error
              : theme.colorScheme.primary,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
        // One device can be confirmed from here; several are a job for
        // the list, which the card opens.
        if (due.length == 1)
          TextButton(
            onPressed: () => ref
                .read(inventoryControllerProvider(due.single.item.householdId))
                .markCharged(due.single.item),
            child: Text(l10n.overviewChargeDone),
          ),
      ],
    );
  }
}

/// That the household's own details are due for a look, and the way there.
class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.householdId});

  final String householdId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(
          Icons.fact_check_outlined,
          size: 18,
          color: theme.colorScheme.error,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(l10n.reviewDue, style: theme.textTheme.bodySmall),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ReviewScreen(householdId: householdId),
            ),
          ),
          child: Text(l10n.reviewTitle),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    this.emphasise = false,
  });

  final int value;
  final String label;
  final bool emphasise;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colour = emphasise
        ? theme.colorScheme.error
        : theme.colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surfaceContainerHighest,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: theme.textTheme.titleLarge?.copyWith(color: colour),
          ),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

/// How many warnings concern this household right now.
///
/// "No warning" only while the feeds are current (#394). With the device
/// a day offline the card said "Zurzeit keine Warnung" under a lamp that
/// read "out of date" -- and on a household with nothing recorded the
/// lamps are not shown, so nothing on the screen said how old that was.
class _WarningCard extends ConsumerWidget {
  const _WarningCard({required this.profile, required this.onOpen});

  final HouseholdProfile profile;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final active = ref.watch(activeWarningsProvider).value ?? const [];

    // The same relevance rule the banner and the notifications use, so
    // the overview cannot claim "nothing" while the banner shows one.
    final mine = active
        .where(
          (warning) => isWarningRelevant(
            warning: warning,
            filter: profile.warningFilter,
          ),
        )
        .toList();
    final status = ref.watch(warningPollStatusProvider).value;
    final now = DateTime.now();
    final fresh = status == null
        ? null
        : warningFreshness(
            status,
            countryCode: profile.countryCode,
            now: now,
          );
    final unheard =
        mine.isEmpty &&
        fresh != null &&
        fresh.freshness != WarningFreshness.current;

    return _OverviewCard(
      icon: mine.isNotEmpty
          ? Icons.warning_amber_rounded
          : unheard
          ? Icons.cloud_off_outlined
          : Icons.notifications_none_outlined,
      title: l10n.navWarnings,
      tone: mine.isEmpty && !unheard ? null : theme.colorScheme.error,
      onOpen: onOpen,
      trailing: mine.isEmpty
          ? null
          : Chip(
              visualDensity: VisualDensity.compact,
              label: Text('${mine.length}'),
            ),
      child: mine.isNotEmpty
          ? Text(
              // The most severe, as the banner names it (#394).
              warningTitle(
                overviewWarning(
                      active: active,
                      filter: profile.warningFilter,
                      now: warningClock(
                        status,
                        countryCode: profile.countryCode,
                        now: now,
                      ),
                    ) ??
                    mine.first,
                l10n,
              ),
              style: theme.textTheme.bodyMedium,
            )
          : unheard
          ? Text(
              staleWarningsHint(l10n, fresh, now),
              style: theme.textTheme.bodyMedium,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  warningCoverage(profile.countryCode).quietCard(l10n),
                  style: theme.textTheme.bodyMedium,
                ),
                // How old "no warning" is, as the warning list says it.
                if (fresh?.at case final at?)
                  Text(
                    l10n.warningsUpdatedAt(formatWarningTime(l10n, at, now)),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
    );
  }
}

/// How much of the checklists is ticked off.
class _ChecklistCard extends ConsumerWidget {
  const _ChecklistCard({required this.householdId, required this.onOpen});

  final String householdId;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final templates =
        ref.watch(checklistTemplatesProvider(householdId)).value ?? const [];
    final items =
        ref.watch(allChecklistItemsProvider(householdId)).value ?? const [];
    final inventory =
        ref.watch(inventoryItemsProvider(householdId)).value ?? const [];
    final inventoryById = {for (final item in inventory) item.clientId: item};
    final today = ref.watch(calendarDayProvider);
    final effectiveItems = [
      for (final item in items)
        isChecklistItemSatisfied(item, inventoryById, now: today)
            ? item.copyWith(isChecked: true)
            : item,
    ];
    final overview = summarizeChecklists(
      templates: templates,
      items: effectiveItems,
    );

    return _OverviewCard(
      icon: Icons.checklist_outlined,
      // Der Titel der Sache und nicht die Beschriftung der Navigation:
      // `navChecklists` ist bewusst auf „Listen" gekuerzt, weil es in
      // einen Platz der unteren Leiste passen muss. Eine Karte hat die
      // Breite fuer das ganze Wort.
      title: l10n.checklistsTitle,
      onOpen: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Meter(
            label: l10n.overviewChecklistLists(
              overview.listsComplete,
              overview.lists,
            ),
            current: overview.done.toDouble(),
            target: overview.total.toDouble(),
            text: l10n.checklistProgress(overview.done, overview.total),
          ),
        ],
      ),
    );
  }
}

/// What is in the stores, by category.
class _ResourceCard extends StatelessWidget {
  const _ResourceCard({required this.overview, required this.onOpen});

  final InventoryOverview overview;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return _OverviewCard(
      icon: Icons.category_outlined,
      title: l10n.overviewResourcesTitle,
      onOpen: onOpen,
      trailing: Text(
        l10n.overviewItemCount(overview.total),
        style: theme.textTheme.labelMedium,
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final category in InventoryItemCategory.values)
            _CategoryChip(
              category: category,
              count: overview.countByCategory[category] ?? 0,
            ),
        ],
      ),
    );
  }
}

/// One category with its count. Shown even at zero — an empty category is
/// the thing worth noticing.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category, required this.count});

  final InventoryItemCategory category;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final empty = count == 0;

    // `outline` is the token for borders and sits below the contrast a
    // label needs — at 12pt it measures 4.33:1 against the chip, under the
    // 4.5:1 WCAG asks for. `onSurfaceVariant` is the muted *text* token and
    // still reads as the quieter of the two states.
    return Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(
        categoryIcon(category),
        size: 16,
        color: empty ? theme.colorScheme.onSurfaceVariant : null,
      ),
      label: Text('${localizeCategory(l10n, category)} · $count'),
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: empty ? theme.colorScheme.onSurfaceVariant : null,
      ),
    );
  }
}
