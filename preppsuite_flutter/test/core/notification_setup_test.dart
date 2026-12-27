import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:preppsuite_flutter/core/notification_service.dart';
import 'package:timezone/timezone.dart';

/// The Windows plugin as 4.1.0 behaves: it sets itself up on a thread of
/// its own, and until that is done everything else throws (#517).
class _SlowWindows extends Fake
    with MockPlatformInterfaceMixin
    implements FlutterLocalNotificationsWindows {
  /// One per setup, in order; the test decides when and how each ends.
  final setups = <Completer<bool>>[];
  bool _ready = false;
  final scheduled = <int>[];
  final shown = <int>[];

  void _check() {
    if (!_ready) {
      throw StateError(
        'Flutter Local Notifications must be initialized before use',
      );
    }
  }

  @override
  Future<bool> initialize({
    required WindowsInitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
  }) async {
    final setup = Completer<bool>();
    setups.add(setup);
    return _ready = await setup.future;
  }

  @override
  Future<NotificationAppLaunchDetails?>
  getNotificationAppLaunchDetails() async {
    _check();
    return const NotificationAppLaunchDetails(false);
  }

  @override
  Future<void> zonedSchedule({
    required int id,
    String? title,
    String? body,
    required TZDateTime scheduledDate,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
    WindowsNotificationDetails? notificationDetails,
  }) async {
    _check();
    scheduled.add(id);
  }

  @override
  Future<void> cancel({required int id}) async {
    _check();
    scheduled.remove(id);
  }

  @override
  Future<List<PendingNotificationRequest>> pendingNotificationRequests() async {
    _check();
    return [
      for (final id in scheduled)
        PendingNotificationRequest(id, null, null, null),
    ];
  }
}

const _chargeReminderId = 90407;
const _warningDayId = 90408;
const _backupReminderId = 90409;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fireAt = DateTime.now().add(const Duration(days: 60));

  Future<void> planBackup(NotificationService service) => service
      .scheduleBackupReminder(fireAt: fireAt, title: 'Sicherung', body: 'b');
  Future<void> planCharge(NotificationService service) =>
      service.scheduleChargeReminder(fireAt: fireAt, title: 'Akkus', body: 'b');
  Future<void> planWarningDay(NotificationService service) => service
      .scheduleWarningDayReminder(fireAt: fireAt, title: 'Warntag', body: 'b');

  group('on Windows', () {
    late _SlowWindows windows;
    late NotificationService service;

    setUp(() {
      windows = _SlowWindows();
      FlutterLocalNotificationsPlatform.instance = windows;
      service = NotificationService.fresh();
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
    });

    test('whoever asks while the plugin sets itself up waits for it', () async {
      // What the shell does at every start: the launch payload first, and
      // the schedulers right behind it.
      final all = Future.wait([
        service.takeLaunchPayload(),
        planBackup(service),
        planCharge(service),
      ]);
      await pumpEventQueue();
      final late = planWarningDay(service);
      await pumpEventQueue();
      expect(windows.scheduled, isEmpty);

      windows.setups.single.complete(true);
      await all;
      await late;
      expect(windows.scheduled..sort(), [
        _chargeReminderId,
        _warningDayId,
        _backupReminderId,
      ]);
      expect(windows.setups, hasLength(1));

      // Set up is set up: the next one asks nobody again.
      await planBackup(service);
      expect(windows.setups, hasLength(1));
    });

    for (final (how, end) in [
      (
        'throws',
        (Completer<bool> setup) => setup.completeError(StateError('refused')),
      ),
      ('answers false', (Completer<bool> setup) => setup.complete(false)),
    ]) {
      test('a setup that $how is tried again by the next call', () async {
        final first = expectLater(planBackup(service), throwsStateError);
        final second = expectLater(planCharge(service), throwsStateError);
        await pumpEventQueue();
        end(windows.setups.single);
        await first;
        await second;
        expect(windows.scheduled, isEmpty);

        final third = planWarningDay(service);
        await pumpEventQueue();
        windows.setups.last.complete(true);
        await third;
        expect(windows.scheduled, [_warningDayId]);
        expect(windows.setups, hasLength(2));
      });
    }
  });

  group('on Android', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    late Completer<void> setup;
    late List<String> calls;
    late bool channelsFail;

    setUp(() {
      setup = Completer<void>();
      calls = [];
      channelsFail = false;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        switch (call.method) {
          case 'initialize':
            await setup.future;
            return true;
          case 'getNotificationChannels':
            if (channelsFail) throw PlatformException(code: 'refused');
            return <Object?>[];
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    });

    test('the channel for extreme warnings is made once, before the first '
        'reminder', () async {
      final service = NotificationService.fresh();
      final all = Future.wait([planBackup(service), planCharge(service)]);
      await pumpEventQueue();
      expect(calls, ['initialize']);
      setup.complete();
      await all;
      expect(calls.take(3), [
        'initialize',
        'getNotificationChannels',
        'createNotificationChannel',
      ]);
      expect(
        calls.where((call) => call == 'createNotificationChannel'),
        hasLength(1),
      );
      expect(calls.where((call) => call == 'zonedSchedule'), hasLength(2));
    });

    test('a channel that cannot be made keeps no reminder back', () async {
      channelsFail = true;
      setup.complete();
      final service = NotificationService.fresh();
      await planBackup(service);
      await planCharge(service);
      expect(calls.where((call) => call == 'zonedSchedule'), hasLength(2));
      expect(calls.where((call) => call == 'initialize'), hasLength(1));
    });
  });
}
