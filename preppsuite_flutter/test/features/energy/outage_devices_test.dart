import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:preppsuite_flutter/core/notification_service.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_devices.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_food_safety.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_steps.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_store.dart';
import 'package:preppsuite_flutter/features/energy/presentation/outage_screen.dart';

/// The household's own battery devices on the blackout clock (#488).
void main() {
  final start = DateTime.utc(2026, 12, 23, 19, 40);
  OutageClock clock([DateTime? at]) =>
      OutageClock(startedAt: at ?? start, freezerFill: FreezerFill.half);

  OutageDevice device({
    String id = 'd1',
    Duration runtime = const Duration(hours: 8),
    int spares = 0,
    Duration lead = Duration.zero,
    DateTime? swappedAt,
    int swaps = 0,
  }) => OutageDevice(
    id: id,
    label: 'Kasten im Flur',
    runtime: runtime,
    spares: spares,
    nextStep: 'Zur Wache fahren',
    phone: '0531 1234',
    lead: lead,
    swappedAt: swappedAt,
    swaps: swaps,
  );

  group('how long', () {
    test('the first battery runs from the start of the blackout', () {
      final run = OutageDeviceRun(device(), clock());
      expect(run.endsAt, start.add(const Duration(hours: 8)));
      expect(run.sparesLeft, 0);
      expect(
        run.isOver(start.add(const Duration(hours: 7, minutes: 59))),
        isFalse,
      );
      expect(run.isOver(start.add(const Duration(hours: 8))), isTrue);
    });

    test('a corrected start moves the end with it', () {
      final earlier = start.subtract(const Duration(hours: 3));
      expect(
        OutageDeviceRun(device(), clock(earlier)).endsAt,
        start.add(const Duration(hours: 5)),
      );
    });

    test('spare batteries add up, and a changed one starts anew', () {
      final before = OutageDeviceRun(device(spares: 2), clock());
      expect(before.sparesLeft, 2);
      expect(before.lastEndsAt, start.add(const Duration(hours: 24)));

      final changed = start.add(const Duration(hours: 7));
      final after = OutageDeviceRun(
        device(spares: 2, swappedAt: changed, swaps: 1),
        clock(),
      );
      expect(after.endsAt, changed.add(const Duration(hours: 8)));
      expect(after.sparesLeft, 1);
      expect(after.lastEndsAt, changed.add(const Duration(hours: 16)));
    });

    test('a change from another blackout does not count', () {
      final run = OutageDeviceRun(
        device(
          spares: 2,
          swappedAt: start.subtract(const Duration(days: 40)),
          swaps: 2,
        ),
        clock(),
      );
      expect(run.since, start);
      expect(run.sparesLeft, 2);
    });

    test('eight hours are eight hours in the night the clocks change', () {
      // Berlin goes from 02:00 to 03:00 on 28 March 2027. Midnight there
      // plus eight hours is 09:00 on the wall, not 08:00.
      final midnight = DateTime.utc(2027, 3, 27, 23);
      final ends = OutageDeviceRun(device(), clock(midnight)).endsAt;
      expect(ends, DateTime.utc(2027, 3, 28, 7));
    });

    test('an end tomorrow says so', () async {
      await initializeDateFormatting('de');
      final evening = DateTime(2026, 12, 23, 19, 40);
      final ends = OutageDeviceRun(device(), clock(evening.toUtc())).endsAt;
      expect(outageClockTime(ends, 'de', now: evening), contains('24.12.'));
      expect(outageClockTime(ends, 'de', now: evening), contains('03:40'));
      // Past midnight the time is enough.
      expect(
        outageClockTime(ends, 'de', now: DateTime(2026, 12, 24, 1)),
        '03:40',
      );
    });
  });

  group('what is announced', () {
    List<(DateTime, bool)> notices(
      List<OutageDevice> devices, {
      DateTime? now,
    }) => [
      for (final notice in outageDeviceNotices(
        devices,
        clock(),
        now: now ?? start,
      ))
        (notice.at, notice.isEnd),
    ];
    DateTime at(int hours, [int minutes = 0]) =>
        start.add(Duration(hours: hours, minutes: minutes));

    test('the end, and before it as early as asked for', () {
      expect(notices([device()]), [(at(8), true)]);
      expect(notices([device(lead: const Duration(minutes: 60))]), [
        (at(7), false),
        (at(8), true),
      ]);
    });

    test('every battery there is, whether or not the change is noted', () {
      expect(
        notices([device(spares: 1, lead: const Duration(minutes: 30))]),
        [
          (at(7, 30), false),
          (at(8), true),
          (at(15, 30), false),
          (at(16), true),
        ],
      );
    });

    test('no warning that would come before the battery is even in', () {
      expect(
        notices([
          device(
            runtime: const Duration(minutes: 45),
            spares: 1,
            lead: const Duration(minutes: 60),
          ),
        ]),
        [(at(0, 45), true), (at(1, 30), true)],
      );
    });

    test('two devices at the same minute are one notification', () {
      expect(notices([device(), device(id: 'd2')]), [(at(8), true)]);
    });

    test('nothing for what is over', () {
      expect(notices([device()], now: at(8)), isEmpty);
      expect(
        notices([device(lead: const Duration(minutes: 60))], now: at(7, 30)),
        [(at(8), true)],
      );
    });

    test('soonest first', () {
      expect(
        notices([
          device(runtime: const Duration(hours: 9)),
          device(id: 'd2', runtime: const Duration(hours: 2)),
        ]),
        [(at(2), true), (at(9), true)],
      );
    });

    test('they fit beside the refrigerator and the freezer', () {
      expect(
        OutageStage.values.length + maxOutageDeviceNotices,
        NotificationService.outageReminderCount,
      );
    });
  });

  test('a device survives being written down', () {
    final full = device(
      spares: 3,
      lead: const Duration(minutes: 15),
      swappedAt: start,
      swaps: 1,
    );
    final back = decodeOutageDevices(encodeOutageDevices([full])).single;
    expect(back.toJson(), full.toJson());
    expect(decodeOutageDevices(null), isEmpty);
    expect(decodeOutageDevices('kaputt'), isEmpty);
    // A runtime of nought would be over before it began.
    expect(decodeOutageDevices('[{"id":"a","label":"b"}]'), isEmpty);
  });

  test('no text of the list names a kind of device or recommends one', () {
    // A general timer for whatever somebody writes down, not a medical
    // device: no example, no preset, and nothing it claims to watch.
    const words = [
      'medi',
      'beatm',
      'sauerstoff',
      'inhal',
      'insulin',
      'dialyse',
      'pumpe',
      'arzt',
      'patient',
      'oxygen',
      'ventilat',
      'pump',
      'doctor',
      'oxígeno',
      'respirador',
      'médic',
      'empfehl',
      'recommend',
      'recomend',
    ];
    for (final language in ['de', 'en', 'es']) {
      final texts = jsonDecode(
        File('lib/l10n/app_$language.arb').readAsStringSync(),
      ) as Map<String, Object?>;
      final ours = texts.entries.where(
        (e) =>
            e.key.startsWith('outageDevice') ||
            e.key == 'notificationChannelOutageDevices',
      );
      expect(ours, isNotEmpty);
      for (final MapEntry(:key, :value) in ours) {
        for (final word in words) {
          expect('$value'.toLowerCase(), isNot(contains(word)), reason: key);
        }
      }
    }
  });
}
