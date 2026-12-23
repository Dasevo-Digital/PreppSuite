import 'outage_food_safety.dart';
import 'outage_store.dart';

/// What a running blackout counts down to, one after the other (#444).
enum OutageStage {
  /// The refrigerator's four hours: its perishables are discarded.
  refrigerator,

  /// The freezer's window: from here on its contents thaw.
  freezer,

  /// The two hours after that: what has thawed is discarded.
  thawed,
}

/// One stretch of a blackout, as instants in UTC. Hours of cold are hours
/// whatever the clocks do in between, so nothing here is wall-clock time.
class OutageStep {
  const OutageStep({
    required this.stage,
    required this.from,
    required this.endsAt,
    required this.window,
  });

  final OutageStage stage;
  final DateTime from;
  final DateTime endsAt;

  /// How long the store is said to hold, for the text; of
  /// [OutageStage.thawed] the grace.
  final Duration window;
}

/// The three ends the screen counts down to, from the same rules
/// (`outage_food_safety.dart`): a notification must never name another
/// hour than the clock it belongs to.
List<OutageStep> outageSteps(OutageClock clock) {
  final start = clock.startedAt.toUtc();
  final [refrigerator, freezer] = coldStoreStatuses(
    startedAt: start,
    now: start,
    freezerFill: clock.freezerFill,
  );
  final fridgeEnd = windowEndsAt(start, refrigerator);
  final freezerEnd = windowEndsAt(start, freezer);
  return [
    OutageStep(
      stage: OutageStage.refrigerator,
      from: start,
      endsAt: fridgeEnd,
      window: refrigerator.window,
    ),
    OutageStep(
      stage: OutageStage.freezer,
      from: fridgeEnd,
      endsAt: freezerEnd,
      window: freezer.window,
    ),
    OutageStep(
      stage: OutageStage.thawed,
      from: freezerEnd,
      endsAt: freezerEnd.add(freezer.grace),
      window: freezer.grace,
    ),
  ];
}

/// The [outageSteps] still to end at [now]. One that is over is not
/// announced late: somebody who sets the start back to this morning is
/// looking at the clock as they do.
List<OutageStep> outageStepsAhead(OutageClock clock, DateTime now) => [
  for (final step in outageSteps(clock))
    if (step.endsAt.isAfter(now)) step,
];
