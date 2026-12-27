import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/emergency_points/application/official_registers.dart';

/// Against the real authorities. Skipped unless PREPPSUITE_TEST_NETWORK is
/// set. What no fixture shows: whether the addresses, the fields and the
/// coordinate systems are still the ones they publish.
void main() {
  final reason = Platform.environment['PREPPSUITE_TEST_NETWORK'] == null
      ? 'set PREPPSUITE_TEST_NETWORK=1 to ask the authorities'
      : null;

  Future<OfficialList> ask(OfficialRegister register) async {
    final list = await fetchOfficialRegister(register);
    stdout.writeln(
      '${register.name}: ${list.places.length} places, as of ${list.asOf}, '
      '${list.places.where((p) => p.note != null).length} with a remark',
    );
    return list;
  }

  test('Switzerland: every point, and the ones around Bern', () async {
    // 2,959 on 2026-12-27.
    final list = await ask(OfficialRegister.swissMeetingPoints);
    expect(list.places.length, inInclusiveRange(2500, 4000));
    expect(list.publishedAt, isNotNull);
    expect(list.places.where((p) => p.address == null).length, lessThan(30));
    final bern = list.near(46.948, 7.447, 5000);
    stdout.writeln('${bern.first.name}, ${bern.first.address}');
    expect(bern.length, greaterThan(5));
  }, skip: reason);

  test('Norway: every shelter, and the ones in Oslo', () async {
    // 554 on 2026-12-27.
    final list = await ask(OfficialRegister.norwegianShelters);
    expect(list.places.length, inInclusiveRange(400, 800));
    expect(list.publishedAt, isNotNull);
    expect(list.places.where((p) => p.capacity == null).length, lessThan(30));
    final oslo = list.near(59.913, 10.739, 5000);
    stdout.writeln('${oslo.first.address}, ${oslo.first.capacity}');
    expect(oslo.length, greaterThan(20));
  }, skip: reason);
}
