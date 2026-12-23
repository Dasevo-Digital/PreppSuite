import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/app_ui.dart';
import '../../../core/error_text.dart';
import '../../../core/feel.dart';
import '../../../core/notification_capabilities.dart';
import '../../../core/notifications_provider.dart';
import '../../../core/phone_call.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../local_db/database.dart';
import '../../../model/household_profile.dart';
import '../../preparedness/presentation/resilience_plan_panel.dart';
import '../../settings/presentation/additional_regions_card.dart';
import '../../settings/presentation/followed_places_screen.dart';
import '../../settings/presentation/my_region_card.dart';
import '../../sharing/presentation/folder_encryption_section.dart';
import '../application/household_member_controller.dart';
import '../application/household_plan_controller.dart';
import '../application/household_providers.dart';
import '../application/review_items.dart';
import '../application/review_providers.dart';
import 'emergency_card_form_screen.dart';
import 'emergency_cards_screen.dart';
import 'household_overview_screen.dart';
import 'household_plan_screen.dart';

/// "Still right?" -- where the review stands, and the way into it (#486).
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key, required this.householdId});

  final String householdId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final review = ref.watch(reviewProvider(householdId));

    void start(List<ReviewItem> items) => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReviewRunScreen(
          householdId: householdId,
          subjects: [for (final item in items) item.subject],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.reviewTitle)),
      body: review == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Text(l10n.reviewIntro, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      review.isDue
                          ? Icons.event_available_outlined
                          : Icons.event_outlined,
                      color: review.isDue
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        reviewStatusText(l10n, review),
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (review.open case final open when open.isNotEmpty) ...[
                  FilledButton.icon(
                    onPressed: () => start(open),
                    icon: const Icon(Icons.checklist_outlined),
                    label: Text(l10n.reviewGoOpen(open.length)),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => start(review.items),
                    child: Text(l10n.reviewGoAll),
                  ),
                ] else
                  FilledButton.icon(
                    onPressed: () => start(review.items),
                    icon: const Icon(Icons.checklist_outlined),
                    label: Text(l10n.reviewGoAll),
                  ),
                const SizedBox(height: 16),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final item in review.items)
                        ListTile(
                          leading: IconBadge(_icon(item)),
                          title: Text(_title(l10n, item)),
                          subtitle: Text(reviewDatesText(l10n, item)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => start([item]),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const _ReminderChoice(),
                if (ref.watch(folderEncryptedProvider).value == false) ...[
                  const SizedBox(height: 16),
                  Text(
                    l10n.reviewPlainFolder,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
    );
  }
}

/// How often to be reminded, and what stands in its way.
class _ReminderChoice extends ConsumerWidget {
  const _ReminderChoice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final days = ref.watch(reviewReminderDaysProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.reviewReminderTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final interval in selectableReviewReminderDays)
              ChoiceChip(
                label: Text(switch (interval) {
                  0 => l10n.reviewReminderNever,
                  90 => l10n.reviewReminderQuarterly,
                  180 => l10n.reviewReminderHalfYearly,
                  365 => l10n.reviewReminderYearly,
                  _ => l10n.reviewReminderTwoYearly,
                }),
                selected: days == interval,
                onSelected: (_) => ref
                    .read(reviewReminderDaysProvider.notifier)
                    .setDays(interval),
              ),
          ],
        ),
        if (days != 0) ...[
          const SizedBox(height: 8),
          Text(
            !supportsScheduledNotifications
                ? l10n.reviewReminderUnsupported
                : ref.watch(notificationsEnabledProvider)
                ? l10n.reviewReminderHint
                : l10n.reviewReminderDisabled,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

/// Where the review stands, in one line.
String reviewStatusText(AppLocalizations l10n, Review review) =>
    switch (review.dueOn) {
      _ when review.isDue => l10n.reviewDue,
      final day? => l10n.reviewNext(_date(l10n, day)),
      null => l10n.reviewNoReminder,
    };

/// When [item] was last changed and last confirmed, as far as the app
/// knows.
String reviewDatesText(AppLocalizations l10n, ReviewItem item) {
  final changed = item.kind == ReviewKind.printout ? null : item.changedAt;
  return [
    if (item.kind == ReviewKind.printout)
      if (item.printedAt case final at?) l10n.reviewPrintedOn(_date(l10n, at)),
    if (changed != null) l10n.reviewChangedOn(_date(l10n, changed)),
    if (item.confirmedAt case final at?)
      l10n.reviewConfirmedOn(_date(l10n, at))
    else if (changed == null && item.printedAt == null)
      l10n.reviewNeverConfirmed,
  ].join(' · ');
}

String _date(AppLocalizations l10n, DateTime at) =>
    DateFormat.yMMMd(l10n.localeName).format(at.toLocal());

/// The dates of a card or of the plan, for the screens that show them.
///
/// [subjects] are the parts it stands for, each with what stands there
/// now. The oldest confirmation is the one shown: a plan is as well
/// checked as its least checked part.
class ReviewDates extends ConsumerWidget {
  const ReviewDates({
    super.key,
    required this.householdId,
    required this.kinds,
    this.memberId,
  });

  final String householdId;
  final Set<ReviewKind> kinds;

  /// Which card, for [ReviewKind.member].
  final String? memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final items = [
      for (final item
          in ref.watch(reviewProvider(householdId))?.items ??
              const <ReviewItem>[])
        if (kinds.contains(item.kind) &&
            (memberId == null || item.member?.clientId == memberId))
          item,
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    final changed = [for (final item in items) ?item.changedAt];
    final confirmed = [for (final item in items) ?item.confirmedAt]..sort();
    return Text(
      [
        if (changed.isNotEmpty)
          l10n.reviewChangedOn(_date(l10n, changed.reduce(_latest))),
        if (confirmed.length == items.length)
          l10n.reviewConfirmedOn(_date(l10n, confirmed.first))
        else
          l10n.reviewNeverConfirmed,
      ].join(' · '),
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }

  static DateTime _latest(DateTime a, DateTime b) => a.isAfter(b) ? a : b;
}

IconData _icon(ReviewItem item) => switch (item.kind) {
  ReviewKind.people => Icons.groups_outlined,
  ReviewKind.member =>
    item.member?.species == null
        ? Icons.medical_information_outlined
        : Icons.pets_outlined,
  ReviewKind.contact => Icons.call_outlined,
  ReviewKind.meetingPoints => Icons.place_outlined,
  ReviewKind.region => Icons.location_on_outlined,
  ReviewKind.kit => Icons.backpack_outlined,
  ReviewKind.printout => Icons.print_outlined,
  ReviewKind.task => Icons.build_outlined,
};

String _title(AppLocalizations l10n, ReviewItem item) => switch (item.kind) {
  ReviewKind.people => l10n.reviewPeopleTitle,
  ReviewKind.member => item.member?.name ?? '',
  ReviewKind.contact => l10n.householdPlanContactName,
  ReviewKind.meetingPoints => l10n.emergencyPlanPdfMeetingPoints,
  ReviewKind.region => l10n.reviewRegionTitle,
  ReviewKind.kit => l10n.reviewKitTitle,
  ReviewKind.printout => l10n.reviewPrintTitle,
  ReviewKind.task => maintenanceTaskTitle(l10n, item.task ?? ''),
};

/// One time through, card by card.
///
/// Nothing here is a session to be saved: every answer is written as it is
/// given, and what has none is what the next time starts with. So leaving
/// needs no question, whenever it happens.
class ReviewRunScreen extends ConsumerStatefulWidget {
  const ReviewRunScreen({
    super.key,
    required this.householdId,
    required this.subjects,
  });

  final String householdId;

  /// What to ask about, fixed as the run starts: a card answered must not
  /// move the others up under somebody's thumb.
  final List<String> subjects;

  @override
  ConsumerState<ReviewRunScreen> createState() => _ReviewRunScreenState();
}

class _ReviewRunScreenState extends ConsumerState<ReviewRunScreen> {
  var _index = 0;
  var _postponed = 0;
  var _busy = false;

  void _next({bool postponed = false}) => setState(() {
    _index++;
    if (postponed) _postponed++;
  });

  Future<void> _confirm(ReviewItem item) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(reviewControllerProvider(widget.householdId))
          .confirm(item);
      if (mounted) _next();
    } catch (error) {
      Feel.failed();
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                describeError(AppLocalizations.of(context)!, error),
              ),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Opens where [item] is written down. Changed there counts as gone
  /// through; opened and left as it was does not.
  Future<void> _change(ReviewItem item, HouseholdProfile profile) async {
    final householdId = widget.householdId;
    final controller = ref.read(reviewControllerProvider(householdId));
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => switch (item.kind) {
          ReviewKind.people => Consumer(
            builder: (_, ref, _) => HouseholdOverviewScreen(
              profile: ref.watch(householdProfileProvider).value ?? profile,
            ),
          ),
          ReviewKind.member => EmergencyCardFormScreen(
            householdId: householdId,
            existing: item.member,
          ),
          ReviewKind.region => FollowedPlacesScreen(profile: profile),
          ReviewKind.contact ||
          ReviewKind.meetingPoints ||
          ReviewKind.kit ||
          ReviewKind.printout ||
          ReviewKind.task => HouseholdPlanScreen(
            householdId: householdId,
            printOnOpen: item.kind == ReviewKind.printout,
          ),
        },
      ),
    );
    if (!mounted) return;
    // Read again rather than taken from the screen's own state: that
    // follows a moment later, and what another device changes from now on
    // has not been looked at.
    final now = await controller.itemNow(
      item.subject,
      ref.read(householdProfileProvider).value ?? profile,
    );
    if (!mounted) return;
    if (now == null) {
      // The card was deleted, which is an answer too.
      _next();
    } else if (now.state != item.state || now.printedAt != item.printedAt) {
      await _confirm(now);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final review = ref.watch(reviewProvider(widget.householdId));
    final profile = ref.watch(householdProfileProvider).value;
    final total = widget.subjects.length;

    if (review == null || profile == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.reviewTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // A card deleted meanwhile, here or on another device, is passed over.
    final bySubject = {for (final item in review.items) item.subject: item};
    var index = _index;
    while (index < total && !bySubject.containsKey(widget.subjects[index])) {
      index++;
    }
    if (index != _index) _index = index;
    final item = index < total ? bySubject[widget.subjects[index]] : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reviewTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(value: total == 0 ? 1 : index / total),
        ),
      ),
      body: item == null
          ? _done(l10n, theme)
          : ListView(
              key: ValueKey(item.subject),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Text(
                  l10n.reviewProgress(index + 1, total),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            IconBadge(_icon(item)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _title(l10n, item),
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _ReviewContent(
                          item: item,
                          householdId: widget.householdId,
                          profile: profile,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          reviewDatesText(l10n, item),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      // Below the card and always in the same place: eight cards of
      // different height are eight taps on one spot.
      bottomNavigationBar: item == null
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _confirm(item),
                    icon: const Icon(Icons.check),
                    label: Text(switch (item.kind) {
                      ReviewKind.printout => l10n.reviewPrintFine,
                      ReviewKind.task => l10n.overviewChargeDone,
                      _ => l10n.reviewConfirm,
                    }),
                  ),
                  const SizedBox(height: 8),
                  if (item.kind != ReviewKind.task) ...[
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => unawaited(_change(item, profile)),
                      icon: Icon(
                        item.kind == ReviewKind.printout
                            ? Icons.print_outlined
                            : Icons.edit_outlined,
                      ),
                      label: Text(_changeLabel(l10n, item)),
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextButton(
                    onPressed: _busy ? null : () => _next(postponed: true),
                    child: Text(l10n.reviewLater),
                  ),
                ],
              ),
            ),
    );
  }

  String _changeLabel(AppLocalizations l10n, ReviewItem item) {
    if (item.kind == ReviewKind.printout) {
      return item.printedAt == null ? l10n.reviewPrint : l10n.reviewPrintAgain;
    }
    return item.isEmpty ? l10n.reviewEnter : l10n.reviewChange;
  }

  Widget _done(AppLocalizations l10n, ThemeData theme) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _postponed == 0 ? Icons.task_alt : Icons.pending_actions_outlined,
            size: 48,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            _postponed == 0
                ? l10n.reviewDoneAll
                : l10n.reviewDoneOpen(_postponed),
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.tourDone),
          ),
        ],
      ),
    ),
  );
}

/// What stands there now, and what to look at.
class _ReviewContent extends ConsumerWidget {
  const _ReviewContent({
    required this.item,
    required this.householdId,
    required this.profile,
  });

  final ReviewItem item;
  final String householdId;
  final HouseholdProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final plan = ref.watch(householdPlanProvider(householdId)).value;

    final (hint, facts) = switch (item.kind) {
      ReviewKind.people => (
        l10n.reviewPeopleHint,
        _people(l10n, ref),
      ),
      ReviewKind.member => (l10n.reviewCardHint, _member(l10n)),
      ReviewKind.contact => (
        l10n.reviewContactHint,
        _contact(context, l10n, plan),
      ),
      ReviewKind.meetingPoints => (
        l10n.reviewMeetingHint,
        _facts(l10n, [plan?.meetingPointNear, plan?.meetingPointFar]),
      ),
      ReviewKind.region => (
        l10n.reviewRegionHint,
        [
          Text(ownRegionTitle(ref, profile, l10n)),
          for (final region in profile.extraRegions)
            Text(
              [
                ?region.label,
                warningRegionTitle(ref, region),
              ].join(' · '),
            ),
        ],
      ),
      ReviewKind.kit => (
        l10n.reviewKitHint,
        _facts(l10n, [plan?.kitLocation]),
      ),
      ReviewKind.printout => (
        item.printedAt == null ? l10n.reviewPrintedNever : null,
        [
          if (item.outdated)
            Text(
              l10n.reviewPrintOutdated,
              style: TextStyle(color: theme.colorScheme.error),
            ),
        ],
      ),
      ReviewKind.task => (l10n.reviewTaskHint, const <Widget>[]),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final fact in facts)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: fact),
        if (hint != null) ...[
          if (facts.isNotEmpty) const SizedBox(height: 8),
          Text(
            hint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _facts(AppLocalizations l10n, List<String?> values) {
    final entered = [
      for (final value in values)
        if (value != null && value.trim().isNotEmpty) Text(value.trim()),
    ];
    return entered.isEmpty ? [Text(l10n.householdPlanEmpty)] : entered;
  }

  List<Widget> _people(AppLocalizations l10n, WidgetRef ref) {
    final members =
        ref.watch(householdMembersProvider(householdId)).value ??
        const <HouseholdMember>[];
    return [
      Text(
        [
          l10n.supplyCalculatorAdults(profile.personCount),
          if (profile.children > 0)
            l10n.supplyCalculatorChildren(profile.children),
          if (profile.dogs > 0) l10n.supplyCalculatorDogs(profile.dogs),
          if (profile.cats > 0) l10n.supplyCalculatorCats(profile.cats),
        ].join(', '),
      ),
      Text(
        members.isEmpty
            ? l10n.emergencyCardsEmpty
            : l10n.reviewPeopleCards(
                [for (final member in members) member.name].join(', '),
              ),
      ),
    ];
  }

  List<Widget> _member(AppLocalizations l10n) {
    final member = item.member;
    if (member == null) return const [];
    return [
      if (emergencyCardIsNameOnly(member))
        Text(l10n.reviewCardNameOnly)
      else
        EmergencyCardDetails(
          member: member,
          householdId: householdId,
          padding: const EdgeInsets.only(bottom: 8),
        ),
    ];
  }

  List<Widget> _contact(
    BuildContext context,
    AppLocalizations l10n,
    HouseholdPlan? plan,
  ) {
    final phone = plan?.contactPhone?.trim() ?? '';
    return [
      ..._facts(l10n, [plan?.contactName, plan?.contactPhone]),
      if (phone.isNotEmpty)
        OutlinedButton.icon(
          onPressed: () => callNumber(context, phone),
          icon: const Icon(Icons.call_outlined),
          label: Text(l10n.reviewContactCall),
        ),
    ];
  }
}
