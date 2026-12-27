import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Nothing at run time shows that these are missing: the list of pending
/// notifications looks right and the alarm is set, and on the day it comes
/// due nobody is there to receive it (#331).
void main() {
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();

  test('scheduled reminders have somebody to receive them', () {
    expect(
      manifest,
      contains(
        'com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver',
      ),
    );
  });

  test('and they come back after a restart', () {
    expect(
      manifest,
      contains(
        'com.dexterous.flutterlocalnotifications'
        '.ScheduledNotificationBootReceiver',
      ),
    );
    expect(manifest, contains('android.intent.action.BOOT_COMPLETED'));
    expect(manifest, contains('android.intent.action.MY_PACKAGE_REPLACED'));
    expect(manifest, contains('android.permission.RECEIVE_BOOT_COMPLETED'));
  });

  test('a clock app can be found and handed an alarm (#528)', () {
    // Without the first Android refuses the hand-over, without the second
    // no clock app is seen and the button never appears.
    expect(
      manifest,
      contains(
        '<uses-permission '
        'android:name="com.android.alarm.permission.SET_ALARM"/>',
      ),
    );
    final queries = manifest.substring(manifest.indexOf('<queries>'));
    expect(queries, contains('android.intent.action.SET_ALARM'));
  });
}
