import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/app_database_providers.dart';
import '../../../core/calendar_day.dart';
import '../../../core/settings_arrival.dart';
import '../../../local_db/database.dart';
import '../../../local_db/tables/review_confirmations_table.dart';
import '../../../model/household_profile.dart';
import '../../preparedness/application/preparedness_hub_store.dart';
import '../../preparedness/application/resilience_plan.dart';
import 'household_member_controller.dart';
import 'household_plan_controller.dart';
import 'household_providers.dart';
import 'review_here.dart';
import 'review_items.dart';

const _reviewReminderDaysKey = 'reviewReminderDays';

/// The rhythms offered, in days; 0 is never. None shorter than a quarter:
/// a round may take [reviewRunDays], and has to be over before the next.
const selectableReviewReminderDays = [0, 90, 180, 365, 730];
const defaultReviewReminderDays = 365;

/// How often the household goes through its details (#486). The
/// household's and not this device's, like the lead times of the stock.
class ReviewReminderDaysController extends Notifier<int> {
  @override
  int build() {
    ref.listen(
      settingsArrivalProvider,
      (_, _) => unawaited(_load(arrived: true)),
    );
    unawaited(_load());
    return defaultReviewReminderDays;
  }

  Future<void> _load({bool arrived = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getInt(_reviewReminderDaysKey);
    if (!ref.mounted || (stored == null && !arrived)) return;
    state = selectableReviewReminderDays.contains(stored)
        ? stored!
        : defaultReviewReminderDays;
  }

  Future<void> setDays(int days) async {
    if (!selectableReviewReminderDays.contains(days)) return;
    state = days;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_reviewReminderDaysKey, days);
  }
}

final reviewReminderDaysProvider =
    NotifierProvider<ReviewReminderDaysController, int>(
      ReviewReminderDaysController.new,
    );

/// [load] now, and again after each of [changes].
Stream<T> _reread<T>(
  Future<T> Function() load,
  List<Stream<void>> changes,
) => Stream.multi((out) {
  Future<void> read() async {
    try {
      final value = await load();
      if (!out.isClosed) out.add(value);
    } on Object catch (error, stackTrace) {
      if (!out.isClosed) out.addError(error, stackTrace);
    }
  }

  final subscriptions = [
    for (final change in changes) change.listen((_) => unawaited(read())),
  ];
  out.onCancel = () {
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
  };
  unawaited(read());
});

final reviewHereProvider = StreamProvider.autoDispose<ReviewHere>((ref) {
  // Read again when a household is deleted or restored.
  ref.watch(settingsArrivalProvider);
  return _reread(const ReviewHereStore().load, [ReviewHereStore.changes]);
});

final _hubProvider = StreamProvider.autoDispose<PreparednessHubData>((ref) {
  ref.watch(settingsArrivalProvider);
  return _reread(
    const PreparednessHubStore().load,
    [PreparednessHubStore.saved],
  );
});

final reviewConfirmationsProvider = StreamProvider.autoDispose
    .family<List<ReviewConfirmation>, String>((ref, householdId) {
      return ref
          .watch(appDatabaseProvider)
          .watchReviewConfirmations(householdId);
    });

/// The review of [householdId] as it stands today; null while something
/// it is made of is still being read.
final reviewProvider = Provider.autoDispose.family<Review?, String>((
  ref,
  householdId,
) {
  final profile = ref.watch(householdProfileProvider).value;
  final plan = ref.watch(householdPlanProvider(householdId));
  final members = ref.watch(householdMembersProvider(householdId)).value;
  final confirmations = ref
      .watch(reviewConfirmationsProvider(householdId))
      .value;
  final here = ref.watch(reviewHereProvider).value;
  final hub = ref.watch(_hubProvider).value;
  final everyDays = ref.watch(reviewReminderDaysProvider);
  final today = ref.watch(calendarDayProvider);
  if (profile == null ||
      !plan.hasValue ||
      members == null ||
      confirmations == null ||
      here == null ||
      hub == null) {
    return null;
  }
  return Review(
    items: reviewItems(
      profile: profile,
      plan: plan.value,
      members: members,
      confirmations: confirmations,
      here: here,
      hub: hub,
    ),
    everyDays: everyDays,
    since: here.since,
    today: today,
  );
});

class ReviewController {
  const ReviewController({
    required AppDatabase database,
    required this.householdId,
  }) : _db = database;

  final AppDatabase _db;
  final String householdId;

  /// Records that [item] is right as it stands.
  ///
  /// Never touches the row it is about: that would be an edit, and win
  /// over the change another device made to it an hour ago.
  Future<void> confirm(ReviewItem item, {DateTime? now}) async {
    final at = now ?? DateTime.now();
    switch (item.kind) {
      case ReviewKind.people || ReviewKind.region:
        await const ReviewHereStore().confirm(item.subject, item.state, at);
      case ReviewKind.task:
        await _tickInHub(item.task!, at);
      case ReviewKind.kit:
        await _write(item.subject, item.state, at);
        await _tickInHub('kit', at);
      case ReviewKind.member ||
          ReviewKind.contact ||
          ReviewKind.meetingPoints ||
          ReviewKind.printout:
        await _write(item.subject, item.state, at);
    }
  }

  /// The card filed under [subject] as it is stored right now; null when
  /// there is none any more.
  Future<ReviewItem?> itemNow(String subject, HouseholdProfile profile) async {
    final items = reviewItems(
      profile: profile,
      plan: await _db.householdPlanOnce(householdId),
      members: await _db.householdMembersOnce(householdId),
      confirmations: await _db.reviewConfirmationsForSync(householdId),
      here: await const ReviewHereStore().load(),
      hub: await const PreparednessHubStore().load(),
    );
    return items.where((item) => item.subject == subject).firstOrNull;
  }

  /// Records that the plan was printed: with the emergency cards, without
  /// them, or -- [withPlan] false -- the cards alone.
  ///
  /// Read from the database rather than handed over, so that what is
  /// noted is what is stored. To be called by everything that prints
  /// them, once the print dialog says it did. Not by the cards for the
  /// wallet (#487): there is one record for all of it, and a card for one
  /// child would make last year's plan look like a current printout.
  Future<void> recordPrintout({
    required bool withCards,
    bool withPlan = true,
    DateTime? now,
  }) async {
    final plan = withPlan ? await _db.householdPlanOnce(householdId) : null;
    final members = withCards
        ? await _db.householdMembersOnce(householdId)
        : null;
    await _write(
      ReviewSubject.printed,
      printoutState(plan: plan, members: members),
      now ?? DateTime.now(),
    );
  }

  Future<void> _write(String subject, String state, DateTime at) =>
      _db.upsertReviewConfirmation(
        ReviewConfirmationsCompanion.insert(
          clientId: reviewConfirmationId(householdId, subject),
          householdId: householdId,
          subject: subject,
          state: state,
          confirmedAt: at.toUtc(),
          updatedAt: at.toUtc(),
        ),
      );

  Future<void> _tickInHub(String task, DateTime at) =>
      const PreparednessHubStore().update(
        (hub) => hub.copyWith(
          maintenance: {...hub.maintenance, maintenanceCheckKey(task): at},
        ),
      );
}

final reviewControllerProvider = Provider.autoDispose
    .family<ReviewController, String>(
      (ref, householdId) => ReviewController(
        database: ref.watch(appDatabaseProvider),
        householdId: householdId,
      ),
    );
