import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_alarms.dart';

/// Whether the system behind the alarm button answers at all (#528).
///
/// The unit tests stand a fake in for it. This asks AlarmKit or Android's
/// package manager what it can do and which alarms there are, and stops
/// there: setting one asks the person for permission on an iPhone and
/// opens the clock app on Android, and no test can answer for them.
///
/// ```bash
/// flutter test integration_test/native_outage_alarm_test.dart -d <device>
/// ```
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the system says who would ring, and lists nothing nobody set',
    () async {
      final alarms = OutageAlarms();
      await alarms.refresh();

      if (Platform.isIOS) {
        // "Version 26.5 (Build 23F77)"
        final major = int.parse(
          RegExp(r'\d+').firstMatch(Platform.operatingSystemVersion)!.group(0)!,
        );
        expect(
          alarms.way,
          major >= 26 ? OutageAlarmWay.ours : OutageAlarmWay.none,
        );
      } else if (Platform.isAndroid) {
        // With a clock app or without: an image may come without one.
        expect(alarms.way, isNot(OutageAlarmWay.ours));
      } else {
        expect(alarms.way, OutageAlarmWay.none);
      }

      expect(alarms.isSetFor(DateTime.utc(2026, 12, 24, 2, 40)), isFalse);
      // With no blackout under way everything of ours would go: nothing does.
      await alarms.follow();
      await alarms.removeAll();
      expect(alarms.takenOff, isFalse);
    },
  );
}
