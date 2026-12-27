import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:preppsuite_flutter/core/compass.dart';

/// Checks that Kotlin and Swift answer on the compass channel (#532).
///
/// [CompassService] takes silence for a phone without a compass, so a
/// missing registration would look like a cheap phone and nothing else.
///
/// Which way the readings point is another matter: turn the emulator with
/// `adb emu sensor set magnetic-field`, or take a phone.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('de.dasevo.preppsuite/compass');
  const here = {'latitude': 52.2689, 'longitude': 10.5268};

  testWidgets('somebody answers, with or without a sensor', (tester) async {
    expect(await channel.invokeMethod<bool>('start', here), isNotNull);
    await channel.invokeMethod<void>('stop');
    // Once more than it was started.
    await channel.invokeMethod<void>('stop');
  }, skip: !Platform.isAndroid && !Platform.isIOS);

  testWidgets(
    'where there is a sensor, it says where the phone points',
    (tester) async {
      if (await channel.invokeMethod<bool>('start', here) != true) return;
      await channel.invokeMethod<void>('stop');
      final reading = await tester.runAsync(
        () => const CompassService()
            .headings(latitude: 52.2689, longitude: 10.5268)
            .first
            .timeout(const Duration(seconds: 10)),
      );
      expect(reading!.degrees, inInclusiveRange(0, 360));
    },
    // An iPhone sends nothing before the location is allowed.
    skip: !Platform.isAndroid,
  );
}
