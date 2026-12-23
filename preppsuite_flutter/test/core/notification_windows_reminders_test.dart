import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:preppsuite_flutter/core/notification_capabilities.dart';
import 'package:preppsuite_flutter/core/notification_service.dart';
import 'package:preppsuite_flutter/features/inventory/application/expiry_reminder_planner.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_providers.dart';
import 'package:preppsuite_flutter/features/inventory/presentation/expiry_reminder_scheduler.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart';

/// The Windows toast scheduler as the plugin drives it (#343).
///
/// What `flutter_local_notifications_windows` 3.1.1 does in
/// `src/ffi_api.cpp`, and what a Windows machine confirmed on 2026-12-04:
/// `scheduleNotification` adds a toast with the id as its tag and never
/// replaces one already under it; `cancelNotification` removes the first
/// toast with the tag and stops; `getPendingNotifications` lists each
/// toast by tag alone, so in Dart every entry has no payload, title or
/// body.
class _WindowsToasts extends Fake
    with MockPlatformInterfaceMixin
    implements FlutterLocalNotificationsWindows {
  /// The scheduled toasts' tags, in the order Windows lists them.
  final scheduled = <int>[];

  @override
  Future<bool> initialize({
    required WindowsInitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
  }) async => true;

  @override
  Future<void> zonedSchedule({
    required int id,
    String? title,
    String? body,
    required TZDateTime scheduledDate,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
    WindowsNotificationDetails? notificationDetails,
  }) async => scheduled.add(id);

  @override
  Future<void> cancel({required int id}) async {
    final index = scheduled.indexOf(id);
    if (index >= 0) scheduled.removeAt(index);
  }

  @override
  Future<List<PendingNotificationRequest>>
  pendingNotificationRequests() async => [
    for (final id in scheduled)
      PendingNotificationRequest(id, null, null, null),
  ];
}

const _warningDayId = 90408;
const _backupReminderId = 90409;
const _chargeReminderId = 90407;
const _reviewReminderId = 90410;

ExpiryReminder _expiry(int id) => ExpiryReminder(
  id: id,
  itemClientId: 'item-$id',
  itemName: 'Reis',
  expirationDate: DateTime(2027, 3, 1),
  leadDays: 30,
  fireAt: DateTime.now().add(const Duration(days: 30)),
);

void main() {
  group('which pending reminders are the planned ones', () {
    test('by payload where the platform keeps it', () {
      final pending = [
        const PendingNotificationRequest(1, 't', 'b', 'expiry:a'),
        const PendingNotificationRequest(2, 't', 'b', 'refill:b'),
        const PendingNotificationRequest(3, 't', 'b', 'charge-item:c'),
        const PendingNotificationRequest(4, 't', 'b', 'document-deadline:d'),
        const PendingNotificationRequest(
          _warningDayId,
          't',
          'b',
          NotificationService.warningDayPayload,
        ),
        const PendingNotificationRequest(
          _backupReminderId,
          't',
          'b',
          NotificationService.backupReminderPayload,
        ),
        const PendingNotificationRequest(5, 't', 'b', null),
      ];
      expect(
        NotificationService.plannedReminderIds(pending, payloadsKept: true),
        [1, 2, 3, 4],
      );
    });

    test('on Windows every one but the single reminders, each time '
        'it is listed', () {
      // Before #343 nothing matched here: the payload is null on every
      // entry, so no prefix fit and nothing was cancelled.
      final pending = [
        for (final id in [7, 8, 7, 9, 8, 7])
          PendingNotificationRequest(id, null, null, null),
        const PendingNotificationRequest(_warningDayId, null, null, null),
        const PendingNotificationRequest(_backupReminderId, null, null, null),
        const PendingNotificationRequest(_chargeReminderId, null, null, null),
        const PendingNotificationRequest(_reviewReminderId, null, null, null),
        // A running blackout's (#444).
        for (final id in NotificationService.outageReminderIds)
          PendingNotificationRequest(id, null, null, null),
      ];
      expect(
        NotificationService.plannedReminderIds(pending, payloadsKept: false),
        [7, 8, 7, 9, 8, 7],
      );
    });
  });

  group('the platforms', () {
    test('only Windows lists pending reminders without their payload', () {
      for (final platform in TargetPlatform.values) {
        expect(
          pendingNotificationsKeepPayloadOn(platform),
          platform != TargetPlatform.windows,
          reason: '$platform',
        );
      }
    });

    test('only Windows keeps a second reminder under the same id', () {
      for (final platform in TargetPlatform.values) {
        expect(
          schedulingReplacesSameIdOn(platform),
          platform != TargetPlatform.windows,
          reason: '$platform',
        );
      }
    });
  });

  group('on Windows', () {
    late _WindowsToasts toasts;

    setUp(() {
      // A fresh scheduler per test. There is nothing to put back: in a
      // test no platform implementation was registered before.
      toasts = _WindowsToasts();
      FlutterLocalNotificationsPlatform.instance = toasts;
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
    });

    final service = NotificationService.instance;
    Future<void> start(List<ExpiryReminder> reminders) async {
      // What the expiry scheduler does once per start.
      await service.cancelReminders();
      await service.scheduleExpiryReminders(
        reminders,
        title: (_) => 'Läuft ab',
        body: (_) => 'Reis',
      );
    }

    test('three starts leave one set of reminders, not three', () async {
      // The ids differ from run to run: `Object.hash` is seeded anew.
      await start([_expiry(11), _expiry(12)]);
      await start([_expiry(21), _expiry(22)]);
      await start([_expiry(31), _expiry(32)]);
      expect(toasts.scheduled, [31, 32]);
    });

    test('the pile an earlier version left is cleared at the next start, '
        'and the single reminders stay', () async {
      toasts.scheduled.addAll([
        for (var start = 0; start < 20; start++) ...[100 + start, 200 + start],
        _warningDayId,
        _backupReminderId,
      ]);
      await start([_expiry(1)]);
      expect(toasts.scheduled, [_warningDayId, _backupReminderId, 1]);
    });

    test('switching reminders off cancels all of them', () async {
      await start([_expiry(1), _expiry(2), _expiry(3)]);
      await service.cancelReminders();
      expect(toasts.scheduled, isEmpty);
    });

    test(
      'a fixed-id reminder scheduled at every start is pending once',
      () async {
        final fireAt = DateTime.now().add(const Duration(days: 60));
        for (var start = 0; start < 3; start++) {
          await service.scheduleWarningDayReminder(
            fireAt: fireAt,
            title: 'Warntag',
            body: 'Probealarm',
          );
          await service.scheduleBackupReminder(
            fireAt: fireAt,
            title: 'Sicherung',
            body: 'Wieder sichern',
          );
          await service.scheduleChargeReminder(
            fireAt: fireAt,
            title: 'Akkus',
            body: 'Prüfen',
          );
          await service.scheduleReviewReminder(
            fireAt: fireAt,
            title: 'Durchsicht',
            body: 'Durchgehen',
          );
        }
        expect(
          toasts.scheduled..sort(),
          [
            _chargeReminderId,
            _warningDayId,
            _backupReminderId,
            _reviewReminderId,
          ],
        );
      },
    );

    test('a blackout planned at every start is pending once, and gone when '
        'the power is back (#444)', () async {
      final at = DateTime.now().add(const Duration(hours: 4));
      for (var start = 0; start < 3; start++) {
        await service.scheduleOutageNotices([
          for (final id in NotificationService.outageReminderIds)
            OutageNotice(id: id, at: at, title: 'Kühlschrank', body: 'Um'),
        ]);
      }
      expect(toasts.scheduled..sort(), NotificationService.outageReminderIds);
      await service.cancelOutageNotices();
      expect(toasts.scheduled, isEmpty);
    });

    test('cancelling a fixed-id reminder takes off every copy an earlier '
        'version piled up', () async {
      toasts.scheduled.addAll([
        _warningDayId,
        _warningDayId,
        _warningDayId,
        _backupReminderId,
        _backupReminderId,
        _chargeReminderId,
        _chargeReminderId,
      ]);
      await service.cancelWarningDayReminder();
      await service.cancelBackupReminder();
      await service.cancelChargeReminder();
      expect(toasts.scheduled, isEmpty);
    });
  });

  testWidgets('with notifications switched off, a start on Windows clears '
      'the pile of every kind', (tester) async {
    // Switching off cancelled one copy of each single reminder, and while
    // notifications stay off their own schedulers never look again. The
    // inventory's scheduler does, at every start.
    SharedPreferences.setMockInitialValues({'notificationsEnabled': false});
    final toasts = _WindowsToasts();
    FlutterLocalNotificationsPlatform.instance = toasts;
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    toasts.scheduled.addAll([
      for (var start = 0; start < 4; start++) ...[
        300 + start,
        _warningDayId,
        _backupReminderId,
        _chargeReminderId,
      ],
    ]);

    final inventory = StreamController<List<InventoryItem>>.broadcast();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          inventoryItemsProvider('home').overrideWith((_) => inventory.stream),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: ExpiryReminderScheduler(householdId: 'home'),
          ),
        ),
      ),
    );
    inventory.add(const []);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(toasts.scheduled, isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    await inventory.close();
    debugDefaultTargetPlatformOverride = null;
  });
}
