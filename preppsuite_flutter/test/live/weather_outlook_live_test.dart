import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/warnings/application/weather_outlook.dart';
import 'package:preppsuite_flutter/features/warnings/application/weather_outlook_client.dart';

/// Asks the DWD for the outlook of every area.
///
/// Skipped unless `PREPPSUITE_TEST_NETWORK` is set.
void main() {
  test(
    'every area has an outlook of today with a text in it',
    () async {
      final client = WeatherOutlookClient();
      addTearDown(client.close);
      final now = DateTime.now().toUtc();
      for (final area in outlookAreas) {
        final outlook = await client.fetch(area.file, now: now);
        stdout.writeln(
          '${area.name}: ${outlook.issued}, '
          '${outlook.shortRange.text?.length} und '
          '${outlook.mediumRange.text?.length} Zeichen',
        );
        expect(outlook.isStale(now), isFalse, reason: area.name);
        expect(outlook.etag, isNotNull);
        expect(outlook.shortRange.until.isAfter(now), isTrue);
        expect(
          outlook.mediumRange.until.isAfter(outlook.shortRange.until),
          isTrue,
        );
      }

      final first = await client.fetch(outlookAreas.first.file, now: now);
      final later = now.add(const Duration(minutes: 1));
      final again = await client.fetch(
        outlookAreas.first.file,
        now: later,
        kept: first,
      );
      expect(again.checkedAt, later);
    },
    timeout: const Timeout(Duration(minutes: 2)),
    skip: Platform.environment['PREPPSUITE_TEST_NETWORK'] == null
        ? 'set PREPPSUITE_TEST_NETWORK=1 to ask the DWD'
        : null,
  );
}
