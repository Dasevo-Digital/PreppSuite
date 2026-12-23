/// "Still right?": the household's own details, one card each, and when
/// they are next to be gone through (#486).
///
/// Food carries a date; a telephone number, a medicine list and the
/// clothes in the emergency kit do not, and what is written down once is
/// believed until the day it is needed. So each of them has a day it was
/// last known to be right: the day it was confirmed, or the day it was
/// changed, since whoever types something in has looked at it.
///
/// Plain Dart over plain values, so the calendar can be tested.
library;

import 'dart:convert';

import 'package:cryptography/dart.dart';

import '../../../core/calendar_days.dart';
import '../../../local_db/database.dart';
import '../../../model/household_profile.dart';
import '../../preparedness/application/preparedness_hub_store.dart';
import '../../preparedness/application/resilience_plan.dart';
import 'review_here.dart';

enum ReviewKind {
  /// How many live here, and who has a card.
  people,

  /// One emergency card, of a person or an animal.
  member,

  /// Whom everybody rings.
  contact,
  meetingPoints,

  /// Which places warnings are asked for.
  region,
  kit,

  /// The copy on paper.
  printout,

  /// A check the hub keeps the rhythm of.
  task,
}

/// The parts that are one per household.
abstract final class ReviewSubject {
  static const people = 'people';
  static const contact = 'contact';
  static const meetingPoints = 'meetingPoints';
  static const region = 'region';
  static const kit = 'kit';
  static const printout = 'printout';

  /// Not a card: when the plan was last printed, and what was on it.
  static const printed = 'printed';

  static String member(String clientId) => 'member:$clientId';
  static String task(String task) => 'hub:$task';
}

/// The task in the hub that the kit's card stands for. One of the hub's
/// checks and one of the plan's parts: gone through once, ticked in both.
const _kitTask = 'kit';

/// One card of the review.
class ReviewItem {
  const ReviewItem({
    required this.kind,
    required this.subject,
    this.state = '',
    this.confirmedAt,
    this.changedAt,
    this.everyDays,
    this.dueOn,
    this.member,
    this.task,
    this.printedAt,
    this.outdated = false,
    this.isEmpty = false,
  });

  final ReviewKind kind;

  /// What a confirmation of it is filed under.
  final String subject;

  /// What stands there now. A confirmation counts for this and nothing
  /// else.
  final String state;

  /// When somebody last found [state] right; null when nobody has. A
  /// confirmation of an earlier state is not one, and is not in here.
  final DateTime? confirmedAt;

  /// When it was last changed, where the app knows.
  final DateTime? changedAt;

  /// A rhythm of its own, in days, instead of the household's.
  final int? everyDays;

  /// A day of its own, for something that runs out on a date rather than
  /// after a while: a vaccination (#469), a consent with an end (#364).
  /// Nothing sets it yet.
  final DateTime? dueOn;

  /// The card, for [ReviewKind.member].
  final HouseholdMember? member;

  /// The hub's name for it, for [ReviewKind.task].
  final String? task;

  /// Nothing was ever written down here.
  final bool isEmpty;

  /// For [ReviewKind.printout]: when it was printed, and whether what it
  /// shows has been changed since.
  final DateTime? printedAt;
  final bool outdated;

  /// When it was last known to be right; null when nobody can say.
  DateTime? get asOf => confirmedAt ?? changedAt;

  /// Gone through with the others, once a year, rather than on a day of
  /// its own.
  bool get isShared => everyDays == null && dueOn == null;
}

/// Everything there is to go through, in the order it is asked.
List<ReviewItem> reviewItems({
  required HouseholdProfile profile,
  required HouseholdPlan? plan,
  required List<HouseholdMember> members,
  required List<ReviewConfirmation> confirmations,
  required ReviewHere here,
  required PreparednessHubData hub,
}) {
  final stored = {for (final row in confirmations) row.subject: row};
  DateTime? confirmed(String subject, String state) {
    final row = stored[subject];
    return row != null && row.state == state ? row.confirmedAt.toLocal() : null;
  }

  DateTime? confirmedHere(String subject, String state) {
    final entry = here.confirmed[subject];
    return entry != null && entry.state == state ? entry.at : null;
  }

  int? rhythm(String task) =>
      switch (hub.resilience.maintenanceEveryDays[task]) {
        final days? when days > 0 => days,
        _ => null,
      };
  DateTime? checked(String task) => hub.maintenance[maintenanceCheckKey(task)];

  final planChanged = plan?.updatedAt.toLocal();
  final peopleState = [
    profile.personCount,
    profile.children,
    profile.dogs,
    profile.cats,
  ].join('/');
  final contactState = _digest([plan?.contactName, plan?.contactPhone]);
  final meetingState = _digest([plan?.meetingPointNear, plan?.meetingPointFar]);
  // Without the names given to the places: renaming one changes nothing
  // about which warnings arrive.
  final regionState = [
    profile.countryCode,
    profile.regionKey ?? '',
    ...[
      for (final region in profile.extraRegions)
        '${region.kind.name}:${region.value}',
    ]..sort(),
  ].join('|');
  final kitState = _digest([plan?.kitLocation]);

  final printed = stored[ReviewSubject.printed];
  final prints = _printStates(plan, members);
  final printIsCurrent = printed != null && prints.contains(printed.state);
  final printState = prints.last;

  return [
    ReviewItem(
      kind: ReviewKind.people,
      subject: ReviewSubject.people,
      state: peopleState,
      confirmedAt: confirmedHere(ReviewSubject.people, peopleState),
    ),
    for (final member in members)
      ReviewItem(
        kind: ReviewKind.member,
        subject: ReviewSubject.member(member.clientId),
        state: memberReviewState(member),
        confirmedAt: confirmed(
          ReviewSubject.member(member.clientId),
          memberReviewState(member),
        ),
        changedAt: member.updatedAt.toLocal(),
        member: member,
      ),
    ReviewItem(
      kind: ReviewKind.contact,
      subject: ReviewSubject.contact,
      state: contactState,
      confirmedAt: confirmed(ReviewSubject.contact, contactState),
      changedAt: planChanged,
      isEmpty: _blank([plan?.contactName, plan?.contactPhone]),
    ),
    ReviewItem(
      kind: ReviewKind.meetingPoints,
      subject: ReviewSubject.meetingPoints,
      state: meetingState,
      confirmedAt: confirmed(ReviewSubject.meetingPoints, meetingState),
      changedAt: planChanged,
      isEmpty: _blank([plan?.meetingPointNear, plan?.meetingPointFar]),
    ),
    ReviewItem(
      kind: ReviewKind.region,
      subject: ReviewSubject.region,
      state: regionState,
      confirmedAt: confirmedHere(ReviewSubject.region, regionState),
    ),
    ReviewItem(
      kind: ReviewKind.kit,
      subject: ReviewSubject.kit,
      state: kitState,
      // Ticked off in the hub is gone through as well.
      confirmedAt: _later(
        confirmed(ReviewSubject.kit, kitState),
        checked(_kitTask),
      ),
      changedAt: planChanged,
      everyDays: rhythm(_kitTask),
      isEmpty: _blank([plan?.kitLocation]),
    ),
    // Nothing to print, nothing to ask.
    if (plan != null || members.isNotEmpty)
      ReviewItem(
        kind: ReviewKind.printout,
        subject: ReviewSubject.printout,
        state: printState,
        confirmedAt: _later(
          confirmed(ReviewSubject.printout, printState),
          printIsCurrent ? printed.confirmedAt.toLocal() : null,
        ),
        changedAt: printed?.confirmedAt.toLocal(),
        printedAt: printed?.confirmedAt.toLocal(),
        outdated: printed != null && !printIsCurrent,
      ),
    for (final task
        in hub.resilience.maintenanceEveryDays.keys.toList()..sort())
      if (task != _kitTask && rhythm(task) != null)
        ReviewItem(
          kind: ReviewKind.task,
          subject: ReviewSubject.task(task),
          confirmedAt: checked(task),
          everyDays: rhythm(task),
          task: task,
        ),
  ];
}

/// The version of an emergency card, which is all a confirmation of it
/// needs to name.
String memberReviewState(HouseholdMember member) => _version(member.updatedAt);

/// What a printout of the plan shows, with the cards or without.
String printoutState({
  required HouseholdPlan? plan,
  required List<HouseholdMember>? members,
}) => _digest([
  plan == null ? null : _version(plan.updatedAt),
  if (members != null)
    ...[
      for (final member in members)
        '${member.clientId}@${memberReviewState(member)}',
    ]..sort(),
]);

/// Every kind of printout that would be current now: the plan alone, the
/// cards alone, both. The last is what a confirmation is for.
List<String> _printStates(
  HouseholdPlan? plan,
  List<HouseholdMember> members,
) => [
  printoutState(plan: plan, members: null),
  printoutState(plan: null, members: members),
  printoutState(plan: plan, members: members),
];

String _version(DateTime at) =>
    '${at.toUtc().millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond}';

/// A short name for what some fields hold. One plan row carries several
/// parts, and only its fields tell which of them a change was about.
String _digest(List<String?> fields) => const DartSha256()
    .hashSync(utf8.encode(jsonEncode([for (final f in fields) f?.trim()])))
    .bytes
    .take(8)
    .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
    .join();

bool _blank(List<String?> fields) =>
    fields.every((field) => field == null || field.trim().isEmpty);

DateTime? _later(DateTime? a, DateTime? b) {
  if (a == null) return b;
  if (b == null) return a;
  return b.isAfter(a) ? b : a;
}

/// No reminder in the first weeks, whatever the dates say. A household
/// that has had its plan for three years meets this for the first time
/// with an update, and has missed nothing.
const reviewGraceDays = 30;

/// How long one time through may take. What was confirmed within these
/// days belongs to it and is not asked again; what was not is what
/// "carry on" means.
const reviewRunDays = 30;

/// Once due, the notification comes again after this many days rather
/// than every morning.
const reviewRepeatDays = 30;

/// The review as it stands on one day.
class Review {
  Review({
    required this.items,
    required this.everyDays,
    required this.since,
    required DateTime today,
  }) : today = DateTime(today.year, today.month, today.day);

  final List<ReviewItem> items;

  /// How often, in days; 0 is never.
  final int everyDays;

  /// When this device started counting; null before it has, which is as
  /// good as today.
  final DateTime? since;
  final DateTime today;

  DateTime? _dueDay(ReviewItem item) {
    if (everyDays == 0) return null;
    final start = since ?? today;
    final own = item.dueOn?.toLocal();
    final from = (item.asOf ?? start).toLocal();
    final due = own != null
        ? DateTime(own.year, own.month, own.day)
        : DateTime(
            from.year,
            from.month,
            from.day + (item.everyDays ?? everyDays),
          );
    final local = start.toLocal();
    final earliest = DateTime(
      local.year,
      local.month,
      local.day + reviewGraceDays,
    );
    return due.isBefore(earliest) ? earliest : due;
  }

  /// The day the next of [items] is due; null with the reminder off.
  DateTime? get dueOn {
    DateTime? first;
    for (final item in items) {
      final due = _dueDay(item);
      if (due != null && (first == null || due.isBefore(first))) first = due;
    }
    return first;
  }

  bool _reached(DateTime? due) => due != null && !due.isAfter(today);

  bool get isDue => _reached(dueOn);

  /// Whether [item] was gone through this time round.
  bool isDone(ReviewItem item) {
    bool recent(DateTime? at) =>
        at != null && calendarDaysBetween(at.toLocal(), today) < reviewRunDays;
    return recent(item.confirmedAt) ||
        // A card is changed on its own. A plan is saved whole, and says
        // nothing about which of its parts were looked at.
        (item.kind == ReviewKind.member && recent(item.changedAt));
  }

  /// Whether [item] was answered in the review lately. The kit can also be
  /// ticked in the hub and the plan be printed any day; neither is a round
  /// begun.
  bool _beganRound(ReviewItem item) =>
      item.confirmedAt != null &&
      item.kind != ReviewKind.kit &&
      item.kind != ReviewKind.printout &&
      isDone(item);

  /// What is left to go through: everything the household shares once one
  /// of it is due or the round has begun, and beside it whatever has a
  /// day of its own that has come.
  ///
  /// Together, because the dates lie apart. Asked one by one as each
  /// turned a year old, eight cards would have been eight reminders.
  List<ReviewItem> get open {
    final shared = items.where((item) => item.isShared);
    final round =
        shared.any((item) => _reached(_dueDay(item))) ||
        shared.any(_beganRound);
    return [
      for (final item in items)
        if (item.isShared ? round && !isDone(item) : _reached(_dueDay(item)))
          item,
    ];
  }

  /// When to send the reminder, seen from [now]: the morning of the day
  /// something is due, and every [reviewRepeatDays] from there while it
  /// stays undone.
  DateTime? fireAt(DateTime now) {
    final due = dueOn;
    if (due == null) return null;
    var at = DateTime(due.year, due.month, due.day, 10);
    if (at.isAfter(now)) return at;
    final rounds = calendarDaysBetween(due, now) ~/ reviewRepeatDays;
    for (var round = rounds; !at.isAfter(now); round++) {
      at = DateTime(
        due.year,
        due.month,
        due.day + round * reviewRepeatDays,
        10,
      );
    }
    return at;
  }
}
