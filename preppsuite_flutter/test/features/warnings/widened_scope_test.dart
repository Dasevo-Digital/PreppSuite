import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/notification_service.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_announcer.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_notification_scope.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_notification_scope_provider.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_service.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_providers.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/categories.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Choosing more warnings does not ring for those that are in the app
/// already (#557).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const profile = HouseholdProfile(
    id: 'h',
    name: 'Test',
    countryCode: 'DE',
    regionKey: '03101',
  );
  const usual = WarningNotificationScope();
  const store = WarningNotificationScopeStore();
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        householdProfileProvider.overrideWith(_Profile.new),
      ],
    );
    container.listen(warningNotificationScopeProvider, (_, _) {});
    await container.read(householdProfileProvider.future);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> keep(String id, String severity) => db.upsertWarning(
    WarningsCompanion.insert(
      source: 'meteoalarm',
      externalId: id,
      countryCode: 'DE',
      regionKey: const Value('03101'),
      severity: severity,
      eventType: 'Sturm',
      headline: 'Sturm',
      effective: DateTime.utc(2026, 12, 30, 8),
      sent: DateTime.utc(2026, 12, 30, 8),
      updatedAt: DateTime.utc(2026, 12, 30, 8),
    ),
  );

  Future<List<String>> announced() async {
    final notifications = _Notifications();
    await announcePendingWarnings(
      service: WarningPollService(database: db),
      filter: profile.warningFilter,
      notifications: notifications,
    );
    return [for (final w in notifications.shown) w.externalId]..sort();
  }

  Future<void> choose(WarningNotificationScope scope) =>
      container.read(warningNotificationScopeProvider.notifier).choose(scope);

  test('only what comes in later rings', () async {
    await keep('known', 'minor');
    await choose(usual.copyWith(minimum: WarningSeverity.minor));
    expect((await store.load()).minimum, WarningSeverity.minor);
    expect(await announced(), isEmpty);

    await keep('new', 'minor');
    expect(await announced(), ['new']);
  });

  test('what was about to ring still does', () async {
    await keep('due', 'severe');
    await keep('known', 'minor');
    await choose(usual.copyWith(minimum: WarningSeverity.minor));
    expect(await announced(), ['due']);
  });

  test('two choices in a row are kept in their order', () async {
    await keep('minor', 'minor');
    await keep('severe', 'severe');
    final first = choose(usual.copyWith(minimum: WarningSeverity.extreme));
    final second = choose(usual.copyWith(minimum: WarningSeverity.moderate));
    await Future.wait([first, second]);
    expect(await store.load(), usual);
    expect(await announced(), isEmpty);
  });

  test(
    'a database that does not answer costs the quiet, not the choice',
    () async {
      await db.customStatement('DROP TABLE warnings');
      await choose(usual.copyWith(minimum: WarningSeverity.extreme));
      expect((await store.load()).minimum, WarningSeverity.extreme);
    },
  );
}

class _Profile extends HouseholdProfileController {
  @override
  Future<HouseholdProfile?> build() async => const HouseholdProfile(
    id: 'h',
    name: 'Test',
    countryCode: 'DE',
    regionKey: '03101',
  );
}

class _Notifications implements NotificationService {
  final shown = <Warning>[];

  @override
  Future<bool> systemAllowsNotifications() async => true;

  @override
  Future<void> showLocalWarning(
    Warning warning, {
    String language = 'de',
  }) async => shown.add(warning);

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
