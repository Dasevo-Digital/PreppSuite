import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/household/application/review_here.dart';
import 'package:preppsuite_flutter/features/household/application/review_items.dart';
import 'package:preppsuite_flutter/features/preparedness/application/preparedness_hub_store.dart';
import 'package:preppsuite_flutter/features/preparedness/application/resilience_plan.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';

/// What is due in the review, against a fixed clock (#486).
void main() {
  const householdId = 'household-1';
  const profile = HouseholdProfile(
    id: householdId,
    name: 'Familie',
    countryCode: 'DE',
    regionKey: '03101',
    personCount: 2,
    children: 1,
  );

  HouseholdPlan plan({
    DateTime? updatedAt,
    String? phone = '0170 1',
    String? near = 'Ecke',
    String? notes,
  }) => HouseholdPlan(
    clientId: householdId,
    householdId: householdId,
    contactName: 'Tante',
    contactPhone: phone,
    meetingPointNear: near,
    notes: notes,
    updatedAt: updatedAt ?? DateTime(2025, 3, 1, 12),
    dirty: false,
  );

  HouseholdMember card(String id, {DateTime? updatedAt}) => HouseholdMember(
    clientId: id,
    householdId: householdId,
    name: id,
    sortOrder: 0,
    updatedAt: updatedAt ?? DateTime(2025, 3, 1, 12),
    dirty: false,
  );

  ReviewConfirmation row(String subject, String state, DateTime at) =>
      ReviewConfirmation(
        clientId: '$householdId/$subject',
        householdId: householdId,
        subject: subject,
        state: state,
        confirmedAt: at,
        updatedAt: at,
        dirty: false,
      );

  Review review({
    required DateTime today,
    DateTime? since,
    int everyDays = 365,
    HouseholdProfile? of,
    HouseholdPlan? withPlan,
    bool noPlan = false,
    List<HouseholdMember> members = const [],
    List<ReviewConfirmation> confirmations = const [],
    ReviewHere? here,
    PreparednessHubData hub = const PreparednessHubData(),
  }) {
    final start = since ?? DateTime(2025, 3, 1);
    return Review(
      items: reviewItems(
        profile: of ?? profile,
        plan: noPlan ? null : withPlan ?? plan(),
        members: members,
        confirmations: confirmations,
        here: (here ?? const ReviewHere()).copyWith(since: start),
        hub: hub,
      ),
      everyDays: everyDays,
      since: start,
      today: today,
    );
  }

  ReviewItem itemOf(Review review, String subject) =>
      review.items.singleWhere((item) => item.subject == subject);

  /// Everything as it stands in [before], confirmed on [at].
  ({List<ReviewConfirmation> rows, ReviewHere here}) allConfirmed(
    Review before,
    DateTime at,
  ) => (
    rows: [
      for (final item in before.items)
        if (item.kind != ReviewKind.people &&
            item.kind != ReviewKind.region &&
            item.kind != ReviewKind.task)
          row(item.subject, item.state, at),
    ],
    here: ReviewHere(
      confirmed: {
        for (final item in before.items)
          if (item.kind == ReviewKind.people || item.kind == ReviewKind.region)
            item.subject: (state: item.state, at: at),
      },
    ),
  );

  test('364 days after it was gone through it is not due, 365 it is', () {
    final confirmedAt = DateTime(2025, 6, 10, 21, 45);
    final all = allConfirmed(
      review(today: confirmedAt, members: [card('a')]),
      confirmedAt,
    );
    Review on(DateTime day) => review(
      today: day,
      members: [card('a')],
      confirmations: all.rows,
      here: all.here,
    );

    final before = on(DateTime(2026, 6, 9, 23, 59));
    expect(before.dueOn, DateTime(2026, 6, 10));
    expect(before.isDue, isFalse);
    expect(before.open, isEmpty);

    // Not at a quarter to ten in the evening: from the morning on.
    final due = on(DateTime(2026, 6, 10, 0, 1));
    expect(due.isDue, isTrue);
    expect(due.open, hasLength(due.items.length));
  });

  test('the days are counted across the change to summer time', () {
    // 2026-03-29 has 23 hours in Germany; ninety days are ninety dates.
    final confirmedAt = DateTime(2026, 1, 10, 23, 30);
    final all = allConfirmed(review(today: confirmedAt), confirmedAt);
    final later = review(
      today: DateTime(2026, 4, 9),
      everyDays: 90,
      confirmations: all.rows,
      here: all.here,
    );
    expect(later.dueOn, DateTime(2026, 4, 10));
    expect(later.isDue, isFalse);
  });

  test('a household from years ago is not reminded on its first day', () {
    final updated = DateTime(2023, 5, 1);
    final first = review(
      today: DateTime(2026, 12, 23),
      since: DateTime(2026, 12, 23, 18),
      withPlan: plan(updatedAt: updated),
      members: [card('a', updatedAt: updated)],
      hub: PreparednessHubData(
        resilience: const ResiliencePlan(
          maintenanceEveryDays: {'waterFilter': 90},
        ),
        maintenance: {'water_filter': DateTime(2024)},
      ),
    );
    expect(first.isDue, isFalse);
    expect(first.open, isEmpty);
    expect(first.dueOn, DateTime(2027, 1, 22));
  });

  test('before this device has counted at all, today is the start', () {
    final first = Review(
      items: const [ReviewItem(kind: ReviewKind.region, subject: 'region')],
      everyDays: 90,
      since: null,
      today: DateTime(2026, 12, 23),
    );
    expect(first.isDue, isFalse);
    expect(first.dueOn, DateTime(2027, 3, 23));
  });

  test('never reminding means nothing is ever due', () {
    final off = review(today: DateTime(2030), everyDays: 0);
    expect(off.dueOn, isNull);
    expect(off.isDue, isFalse);
    expect(off.open, isEmpty);
    expect(off.fireAt(DateTime(2030)), isNull);
  });

  group('a confirmation counts for what it was given for', () {
    test('and no longer once the card is changed', () {
      final old = card('a', updatedAt: DateTime(2025, 1, 5));
      final confirmed = row(
        ReviewSubject.member('a'),
        memberReviewState(old),
        DateTime(2025, 6, 1),
      );
      final before = itemOf(
        review(
          today: DateTime(2025, 7, 1),
          members: [old],
          confirmations: [confirmed],
        ),
        'member:a',
      );
      expect(before.asOf, DateTime(2025, 6, 1));

      // Changed on another device before the confirmation was given here:
      // the new number is what nobody has confirmed, however late the
      // confirmation of the old one is. The change itself is the date.
      final changed = card('a', updatedAt: DateTime(2025, 5, 20));
      final after = itemOf(
        review(
          today: DateTime(2025, 7, 1),
          members: [changed],
          confirmations: [confirmed],
        ),
        'member:a',
      );
      expect(after.confirmedAt, isNull);
      expect(after.asOf, DateTime(2025, 5, 20));
    });

    test('and one part of the plan does not speak for the others', () {
      final before = plan(updatedAt: DateTime(2025, 1, 5));
      final states = review(today: DateTime(2025, 2), withPlan: before);
      final confirmations = [
        for (final subject in [
          ReviewSubject.contact,
          ReviewSubject.meetingPoints,
        ])
          row(subject, itemOf(states, subject).state, DateTime(2025, 6, 1)),
      ];
      // A new number for the contact; the plan is one row and all of it
      // carries the new date.
      final after = review(
        today: DateTime(2025, 9),
        withPlan: plan(updatedAt: DateTime(2025, 8, 1), phone: '0170 2'),
        confirmations: confirmations,
      );
      expect(itemOf(after, 'contact').asOf, DateTime(2025, 8, 1));
      expect(itemOf(after, 'contact').confirmedAt, isNull);
      expect(itemOf(after, 'meetingPoints').asOf, DateTime(2025, 6, 1));
    });

    test('a region renamed is the same region, another one is not', () {
      const oma = WarningRegion(
        kind: WarningRegionKind.kreis,
        value: '09162',
        label: 'Oma',
      );
      final state = itemOf(
        review(
          today: DateTime(2025, 6),
          of: profile.copyWith(extraRegions: const [oma]),
        ),
        'region',
      ).state;
      final here = ReviewHere(
        confirmed: {'region': (state: state, at: DateTime(2025, 6))},
      );
      ReviewItem with_(List<WarningRegion> regions) => itemOf(
        review(
          today: DateTime(2025, 7),
          of: profile.copyWith(extraRegions: regions),
          here: here,
        ),
        'region',
      );

      expect(
        with_(const [
          WarningRegion(
            kind: WarningRegionKind.kreis,
            value: '09162',
            label: 'Großeltern',
          ),
        ]).confirmedAt,
        isNotNull,
      );
      expect(with_(const []).confirmedAt, isNull);
    });
  });

  group('stopping and carrying on', () {
    final today = DateTime(2026, 6, 10);
    final members = [card('a'), card('b')];

    test('what was answered is not asked again, the rest is', () {
      final due = review(today: today, members: members);
      expect(due.isDue, isTrue);

      final answered = [
        row('member:a', itemOf(due, 'member:a').state, today),
      ];
      // The same evening, and three weeks on.
      for (final day in [today, DateTime(2026, 7, 1)]) {
        final open = review(
          today: day,
          members: members,
          confirmations: answered,
        ).open.map((item) => item.subject);
        expect(open, isNot(contains('member:a')));
        expect(open, contains('member:b'));
        expect(open, contains('contact'));
      }
    });

    test('a round begun early is carried on although nothing is due', () {
      // A year has not passed; somebody went through half of it anyway.
      final day = DateTime(2025, 5, 1);
      final before = review(today: day, members: members);
      expect(before.isDue, isFalse);
      expect(before.open, isEmpty);

      final begun = review(
        today: day,
        members: members,
        confirmations: [
          row('member:a', itemOf(before, 'member:a').state, day),
        ],
      );
      expect(begun.isDue, isFalse);
      expect(begun.open.map((item) => item.subject), contains('member:b'));
    });

    test('ticking the kit off in the hub or printing begins no round', () {
      final day = DateTime(2025, 5, 1);
      final states = review(today: day);
      final after = review(
        today: day,
        confirmations: [
          row(
            ReviewSubject.printed,
            itemOf(states, ReviewSubject.printout).state,
            day,
          ),
        ],
        hub: PreparednessHubData(maintenance: {'kit': day}),
      );
      expect(after.open, isEmpty);
    });

    test('a card edited last week is not asked about', () {
      final due = review(
        today: today,
        members: [
          card('a', updatedAt: DateTime(2026, 6, 3)),
          card('b'),
        ],
      );
      final open = due.open.map((item) => item.subject);
      expect(open, isNot(contains('member:a')));
      expect(open, contains('member:b'));
    });
  });

  group('the checks of the hub', () {
    test('are taken over with the rhythm they have, and only those', () {
      final due = review(
        today: DateTime(2025, 9, 1),
        hub: PreparednessHubData(
          resilience: const ResiliencePlan(
            maintenanceEveryDays: {'waterFilter': 90, 'radio': 0},
          ),
          maintenance: {'water_filter': DateTime(2025, 6, 3, 20)},
        ),
      );
      expect(
        due.items.where((item) => item.kind == ReviewKind.task).single.task,
        'waterFilter',
      );
      // 90 days from June 3 are September 1, and nothing else is asked
      // because of it.
      expect(due.isDue, isTrue);
      expect(due.open.single.task, 'waterFilter');
    });

    test('the kit is one card with the hub rhythm, not two', () {
      final hub = PreparednessHubData(
        resilience: const ResiliencePlan(maintenanceEveryDays: {'kit': 90}),
        maintenance: {'kit': DateTime(2025, 6, 3)},
      );
      final after = review(today: DateTime(2025, 9, 1), hub: hub);
      expect(
        after.items.where((item) => item.subject.contains('kit')),
        hasLength(1),
      );
      expect(after.open.single.kind, ReviewKind.kit);
    });
  });

  group('the printout', () {
    test('is current until the plan changes', () {
      final printedAt = DateTime(2025, 4, 1);
      final state = printoutState(plan: plan(), members: null);
      final confirmations = [row(ReviewSubject.printed, state, printedAt)];

      final before = itemOf(
        review(today: DateTime(2025, 5), confirmations: confirmations),
        ReviewSubject.printout,
      );
      expect(before.printedAt, printedAt);
      expect(before.outdated, isFalse);

      final after = itemOf(
        review(
          today: DateTime(2025, 5),
          withPlan: plan(updatedAt: DateTime(2025, 4, 20)),
          confirmations: confirmations,
        ),
        ReviewSubject.printout,
      );
      expect(after.printedAt, printedAt);
      expect(after.outdated, isTrue);
    });

    test('of the plan alone is not outdated by a card', () {
      final confirmations = [
        row(
          ReviewSubject.printed,
          printoutState(plan: plan(), members: null),
          DateTime(2025, 4),
        ),
      ];
      final item = itemOf(
        review(
          today: DateTime(2025, 5),
          members: [card('a', updatedAt: DateTime(2025, 4, 20))],
          confirmations: confirmations,
        ),
        ReviewSubject.printout,
      );
      expect(item.outdated, isFalse);
    });

    test('is not asked for where there is nothing to print', () {
      final empty = review(today: DateTime(2025, 5), noPlan: true);
      expect(
        empty.items.map((item) => item.kind),
        isNot(contains(ReviewKind.printout)),
      );
    });
  });

  test('something with an end of its own is due on that day', () {
    // What a vaccination or a consent will hang in (#469, #364).
    final due = Review(
      items: [
        ReviewItem(
          kind: ReviewKind.task,
          subject: 'x',
          dueOn: DateTime(2026, 2, 3),
        ),
      ],
      everyDays: 365,
      since: DateTime(2025),
      today: DateTime(2026, 2, 3),
    );
    expect(due.isDue, isTrue);
    expect(due.open, hasLength(1));
  });

  group('the notification', () {
    test('comes on the morning of the day', () {
      final next = review(today: DateTime(2025, 7));
      expect(next.dueOn, DateTime(2026, 3, 1));
      expect(
        next.fireAt(DateTime(2025, 7)),
        DateTime(2026, 3, 1, 10),
      );
    });

    test('and again every thirty days, not every morning', () {
      final late = review(today: DateTime(2026, 3, 1));
      expect(
        late.fireAt(DateTime(2026, 3, 1, 12)),
        DateTime(2026, 3, 31, 10),
      );
      expect(
        late.fireAt(DateTime(2026, 3, 30)),
        DateTime(2026, 3, 31, 10),
      );
      expect(
        late.fireAt(DateTime(2026, 4, 5)),
        DateTime(2026, 4, 30, 10),
      );
    });
  });

  test('what this device keeps survives a round trip and rubbish', () {
    final here = ReviewHere(
      since: DateTime(2025, 1, 2, 3),
      confirmed: {'region': (state: 'DE|03101', at: DateTime(2025, 6))},
    );
    final back = ReviewHere.decode(here.encode());
    expect(back.since, here.since);
    expect(back.confirmed, here.confirmed);
    expect(ReviewHere.decode('{"since":3,"confirmed":[1]}').since, isNull);
    expect(ReviewHere.decode('nonsense').confirmed, isEmpty);
  });
}
