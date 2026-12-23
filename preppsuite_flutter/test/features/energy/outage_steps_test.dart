import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_food_safety.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_steps.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_store.dart';

/// Which instants of a blackout are worth a notification (#444).
void main() {
  final start = DateTime.utc(2026, 12, 23, 18, 30);
  OutageClock clock(FreezerFill fill) =>
      OutageClock(startedAt: start, freezerFill: fill);

  test('the steps are the ones the clock on the screen shows', () {
    for (final fill in FreezerFill.values) {
      final steps = outageSteps(clock(fill));
      final statuses = coldStoreStatuses(
        startedAt: start,
        now: start,
        freezerFill: fill,
      );
      expect(steps.map((step) => step.stage), OutageStage.values);
      expect(steps[0].endsAt, windowEndsAt(start, statuses[0]));
      expect(steps[1].endsAt, windowEndsAt(start, statuses[1]));
      expect(
        steps[2].endsAt,
        windowEndsAt(start, statuses[1]).add(statuses[1].grace),
      );
    }
  });

  test('4 hours, 48 hours and two more for a full freezer', () {
    expect(outageSteps(clock(FreezerFill.full)).map((step) => step.endsAt), [
      DateTime.utc(2026, 12, 23, 22, 30),
      DateTime.utc(2026, 12, 25, 18, 30),
      DateTime.utc(2026, 12, 25, 20, 30),
    ]);
  });

  test('24 hours for a half full one', () {
    expect(
      outageSteps(clock(FreezerFill.half))[1].endsAt,
      DateTime.utc(2026, 12, 24, 18, 30),
    );
  });

  test('only what is still to come is planned, to the minute', () {
    List<OutageStage> ahead(DateTime now) => [
      for (final step in outageStepsAhead(clock(FreezerFill.half), now))
        step.stage,
    ];
    expect(ahead(start), OutageStage.values);
    expect(
      ahead(DateTime.utc(2026, 12, 23, 22, 29)),
      OutageStage.values,
    );
    expect(ahead(DateTime.utc(2026, 12, 23, 22, 30)), [
      OutageStage.freezer,
      OutageStage.thawed,
    ]);
    expect(ahead(DateTime.utc(2026, 12, 24, 20, 30)), isEmpty);
  });

  test('each step begins where the one before it ends', () {
    final steps = outageSteps(clock(FreezerFill.full));
    expect(steps[0].from, start);
    expect(steps[1].from, steps[0].endsAt);
    expect(steps[2].from, steps[1].endsAt);
  });

  test('hours are hours: the clocks going forward move nothing', () {
    // Instants in UTC, whatever the wall says: four hours of cold are
    // four hours, also in the night to the 28th of March 2027.
    final night = DateTime(2027, 3, 28);
    final steps = outageSteps(
      OutageClock(startedAt: night.toUtc(), freezerFill: FreezerFill.half),
    );
    expect(steps[0].endsAt.difference(night), const Duration(hours: 4));
    expect(steps[0].endsAt.isUtc, isTrue);
  });
}
