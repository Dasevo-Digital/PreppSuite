import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_alarms.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_devices.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_food_safety.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_store.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_alarm_channel.dart';

/// A real alarm clock for the end of a battery (#528).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const clocks = OutageClockStore();
  const devices = OutageDeviceStore();
  final start = DateTime.utc(2026, 12, 23, 18, 40, 27, 500);
  final lead = DateTime.utc(2026, 12, 24, 1, 40);
  final end = DateTime.utc(2026, 12, 24, 2, 40);

  const device = OutageDevice(
    id: 'g1',
    label: 'Kasten im Flur',
    runtime: Duration(hours: 8),
    spares: 1,
    nextStep: 'Zur Wache fahren',
    phone: '0531 1234',
  );

  Future<void> blackout([DateTime? at]) => clocks.save(
    OutageClock(startedAt: at ?? start, freezerFill: FreezerFill.half),
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  group('when', () {
    List<DateTime> times(OutageDevice device) => outageAlarmTimes(
      OutageDeviceRun(
        device,
        OutageClock(startedAt: start, freezerFill: FreezerFill.half),
      ),
    );

    test('at the word ahead and at the end, to the minute the screen '
        'shows', () {
      expect(times(device), [lead, end]);
    });

    test('only at the end where nobody wants a word ahead, or a battery '
        'does not last that long', () {
      const plain = OutageDevice(
        id: 'g2',
        label: 'x',
        runtime: Duration(hours: 8),
        lead: Duration.zero,
      );
      const short = OutageDevice(
        id: 'g3',
        label: 'x',
        runtime: Duration(minutes: 45),
      );
      expect(times(plain), [end]);
      expect(times(short), [DateTime.utc(2026, 12, 23, 19, 25)]);
    });

    test('a clock app that is told only the time of day rings on the right '
        'day', () {
      final at = DateTime(2026, 12, 24, 2, 40);
      expect(nextTimeOfDayIs(at, DateTime(2026, 12, 23, 20)), isTrue);
      expect(nextTimeOfDayIs(at, DateTime(2026, 12, 24, 2, 39)), isTrue);
      // The day before, it would ring a day early.
      expect(nextTimeOfDayIs(at, DateTime(2026, 12, 23, 2, 39)), isFalse);
      expect(nextTimeOfDayIs(at, DateTime(2026, 12, 21, 20)), isFalse);
      // Over already, it would ring a day late.
      expect(nextTimeOfDayIs(at, at), isFalse);
      expect(nextTimeOfDayIs(at, DateTime(2026, 12, 24, 3)), isFalse);
    });

    test(
      'nor half an hour later in the night the clocks go forward',
      () {
        final now = DateTime(2027, 3, 27, 12);
        final at = now.add(const Duration(hours: 23, minutes: 30));
        expect(at.hour, 12);
        expect(nextTimeOfDayIs(at, now), isFalse);
      },
      skip:
          DateTime(2027, 3, 27, 12).timeZoneOffset ==
              DateTime(2027, 3, 28, 12).timeZoneOffset
          ? 'no change of the clocks in this time zone'
          : false,
    );
  });

  test('the system is told a time and a neutral text, and nothing before '
      'somebody asks', () async {
    final system = FakeAlarmChannel();
    await devices.put(device);
    await blackout();
    final alarms = OutageAlarms();
    await alarms.refresh();
    await alarms.follow();
    expect(system.named('set'), isEmpty);

    expect(
      await alarms.set(end, title: 'PreppSuite: Zeit abgelaufen'),
      OutageAlarmAnswer.done,
    );
    expect(alarms.isSetFor(end), isTrue);
    expect(alarms.isSetFor(lead), isFalse);
    final local = end.toLocal();
    expect(system.named('set').single.arguments, {
      'at': end.millisecondsSinceEpoch,
      'hour': local.hour,
      'minute': local.minute,
      'title': 'PreppSuite: Zeit abgelaufen',
    });
  });

  test('the text of the alarm says no more than that a time is up', () {
    for (final (language, title) in [
      ('de', 'PreppSuite: Zeit abgelaufen'),
      ('en', 'PreppSuite: time is up'),
      ('es', 'PreppSuite: tiempo agotado'),
    ]) {
      final texts = jsonDecode(
        File('lib/l10n/app_$language.arb').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(texts['outageDeviceAlarmTitle'], title);
      expect(texts, isNot(contains('@outageDeviceAlarmTitle')));
    }
  });

  group('an alarm that is set', () {
    late FakeAlarmChannel system;
    late OutageAlarms alarms;

    setUp(() async {
      system = FakeAlarmChannel();
      await devices.put(device);
      await blackout();
      alarms = OutageAlarms();
      await alarms.set(end, title: 'x');
      expect(system.alarms.values, [end]);
    });

    test('is still known after a restart of the app, and stays', () async {
      final restarted = OutageAlarms();
      await restarted.follow();
      expect(restarted.isSetFor(end), isTrue);
      expect(restarted.takenOff, isFalse);
      expect(system.named('cancel'), isEmpty);
    });

    test('goes when the power is back', () async {
      await clocks.clear();
      await alarms.follow();
      expect(system.alarms, isEmpty);
      expect(alarms.isSetFor(end), isFalse);
      // Nothing to set again: there is no blackout.
      expect(alarms.takenOff, isFalse);
    });

    test('goes with a corrected start, and that is said until the next one '
        'is set', () async {
      await blackout(start.subtract(const Duration(hours: 2)));
      await alarms.follow();
      expect(system.alarms, isEmpty);
      expect(alarms.takenOff, isTrue);

      final earlier = end.subtract(const Duration(hours: 2));
      await alarms.set(earlier, title: 'x');
      expect(alarms.takenOff, isFalse);
      await alarms.follow();
      expect(system.alarms.values, [earlier]);
    });

    test('goes with a changed battery and with its device', () async {
      await devices.noteSwap('g1', start.add(const Duration(hours: 5)), 1);
      await alarms.follow();
      expect(system.alarms, isEmpty);
      expect(alarms.takenOff, isTrue);

      await alarms.set(
        end.add(const Duration(hours: 5)),
        title: 'x',
      );
      await alarms.follow();
      expect(system.alarms, hasLength(1));
      await devices.remove('g1');
      await alarms.follow();
      expect(system.alarms, isEmpty);
    });

    test('stays when what changes is about something else', () async {
      await clocks.saveFill(FreezerFill.full);
      await devices.put(
        const OutageDevice(
          id: 'g2',
          label: 'Noch eins',
          runtime: Duration(hours: 3),
        ),
      );
      await alarms.follow();
      expect(system.alarms.values, [end]);
    });

    test('stays while the list of devices cannot be read', () async {
      // Sealed, and this start has no key: to `load` an empty list.
      final sealed = await encryptForFolder(
        '[]',
        FolderKey(Uint8List.fromList(List.filled(32, 7))),
      );
      await (await SharedPreferences.getInstance()).setString(
        OutageDeviceStore.key,
        sealed,
      );
      expect(await devices.load(), isEmpty);
      expect(await devices.loadReadable(), isNull);
      await alarms.follow();
      expect(system.alarms.values, [end]);
    });

    test('does not count as set once the permission is taken back, though '
        'the system goes on listing it', () async {
      system.allowed = false;
      await alarms.refresh();
      expect(alarms.isSetFor(end), isFalse);
      expect(alarms.silenced, isTrue);
      // It is still there, and rings again with the permission.
      expect(system.alarms.values, [end]);
      system.allowed = true;
      await alarms.refresh();
      expect(alarms.isSetFor(end), isTrue);
      expect(alarms.silenced, isFalse);
    });

    test('goes with the blackout without permission too, or it would ring '
        'once that is given back', () async {
      system.allowed = false;
      await clocks.clear();
      await alarms.follow();
      expect(system.alarms, isEmpty);
      expect(alarms.silenced, isFalse);
    });

    test('goes at a tap, and with the household', () async {
      await alarms.set(lead, title: 'x');
      await alarms.remove(end);
      expect(system.alarms.values, [lead]);
      await OutageAlarms().removeAll();
      expect(system.alarms, isEmpty);
    });
  });

  test('without permission nothing is set, and the app says so', () async {
    final system = FakeAlarmChannel()..answer = 'notAllowed';
    final alarms = OutageAlarms();
    expect(
      await alarms.set(end, title: 'x'),
      OutageAlarmAnswer.notAllowed,
    );
    expect(system.alarms, isEmpty);
    system.answer = 'failed';
    expect(await alarms.set(end, title: 'x'), OutageAlarmAnswer.failed);
  });

  test('an iPhone before iOS 26 offers nothing', () async {
    FakeAlarmChannel(way: 'none');
    final alarms = OutageAlarms();
    await alarms.refresh();
    expect(alarms.way, OutageAlarmWay.none);
  });

  test('Android hands an alarm over and takes none back', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final system = FakeAlarmChannel(way: 'clockApp');
    await blackout();
    final alarms = OutageAlarms();
    await alarms.set(end, title: 'x');
    expect(alarms.way, OutageAlarmWay.clockApp);
    await clocks.clear();
    await alarms.follow();
    await alarms.removeAll();
    expect(system.named('cancel'), isEmpty);
    expect(system.named('list'), isEmpty);
  });

  test('a computer is not even asked', () async {
    for (final platform in [
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      final system = FakeAlarmChannel();
      final alarms = OutageAlarms();
      await alarms.follow();
      expect(alarms.way, OutageAlarmWay.none, reason: '$platform');
      expect(system.calls, isEmpty, reason: '$platform');
    }
  });
}
