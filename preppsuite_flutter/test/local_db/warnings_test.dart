import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  WarningsCompanion draft({
    required String externalId,
    DateTime? expires,
    DateTime? sent,
  }) {
    final sentAt = sent ?? DateTime.utc(2026, 8);
    return WarningsCompanion.insert(
      source: 'bbk',
      externalId: externalId,
      countryCode: 'DE',
      severity: 'minor',
      eventType: 'Test',
      headline: 'Test warning $externalId',
      effective: sentAt,
      expires: Value(expires),
      sent: sentAt,
      updatedAt: sentAt,
    );
  }

  test('watchActiveWarnings excludes expired warnings', () async {
    await db.upsertWarning(
      draft(externalId: 'a', expires: DateTime.utc(2000)),
    );
    await db.upsertWarning(
      draft(externalId: 'b', expires: DateTime.utc(2100)),
    );
    await db.upsertWarning(draft(externalId: 'c'));

    final active = await db.watchActiveWarnings().first;

    expect(active.map((w) => w.externalId), containsAll(['b', 'c']));
    expect(active.map((w) => w.externalId), isNot(contains('a')));
  });

  test('watchAllWarnings includes expired warnings', () async {
    await db.upsertWarning(
      draft(externalId: 'a', expires: DateTime.utc(2000)),
    );

    final all = await db.watchAllWarnings().first;

    expect(all.map((w) => w.externalId), contains('a'));
  });

  test('upsertWarning with the same source and externalId overwrites '
      'instead of duplicating', () async {
    await db.upsertWarning(draft(externalId: 'a'));
    await db.upsertWarning(
      WarningsCompanion.insert(
        source: 'bbk',
        externalId: 'a',
        countryCode: 'DE',
        severity: 'extreme',
        eventType: 'Updated',
        headline: 'Updated headline',
        effective: DateTime.utc(2026, 8),
        sent: DateTime.utc(2026, 8),
        updatedAt: DateTime.utc(2026, 8),
      ),
    );

    final all = await db.watchAllWarnings().first;

    expect(all, hasLength(1));
    expect(all.single.headline, 'Updated headline');
    expect(all.single.severity, 'extreme');
  });

  test('pruneExpiredWarnings removes only warnings past the retention '
      'window', () async {
    await db.upsertWarning(
      draft(externalId: 'long-expired', expires: DateTime.utc(2020)),
    );
    await db.upsertWarning(
      draft(
        externalId: 'recently-expired',
        expires: DateTime.now().subtract(const Duration(days: 1)),
      ),
    );
    await db.upsertWarning(draft(externalId: 'active'));

    await db.pruneExpiredWarnings(retention: const Duration(days: 7));

    final remaining = await db.watchAllWarnings().first;
    expect(
      remaining.map((w) => w.externalId),
      containsAll(['recently-expired', 'active']),
    );
    expect(
      remaining.map((w) => w.externalId),
      isNot(contains('long-expired')),
    );
  });

  // The app keeps every warning in the country; thirty days of other
  // people's weather was tens of thousands of rows (#301).
  test('an ended warning the household does not follow goes after a day, '
      'its own after thirty', () async {
    final now = DateTime.now();
    await db.upsertWarning(
      draft(
        externalId: 'own-ended-days-ago',
        expires: now.subtract(const Duration(days: 5)),
      ),
    );
    await db.upsertWarning(
      draft(
        externalId: 'other-ended-days-ago',
        expires: now.subtract(const Duration(days: 5)),
      ),
    );
    await db.upsertWarning(
      draft(
        externalId: 'other-ended-an-hour-ago',
        expires: now.subtract(const Duration(hours: 1)),
      ),
    );
    await db.upsertWarning(draft(externalId: 'other-in-force'));

    await db.pruneExpiredWarnings(
      isOwn: (warning) => warning.externalId.startsWith('own'),
    );

    final remaining = await db.watchAllWarnings().first;
    expect(remaining.map((w) => w.externalId).toSet(), {
      'own-ended-days-ago',
      'other-ended-an-hour-ago',
      'other-in-force',
    });
  });
}
