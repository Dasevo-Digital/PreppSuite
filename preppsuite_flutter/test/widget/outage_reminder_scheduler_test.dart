import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/notification_service.dart';
import 'package:preppsuite_flutter/core/notifications_provider.dart';
import 'package:preppsuite_flutter/core/settings_arrival.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_food_safety.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_store.dart';
import 'package:preppsuite_flutter/features/energy/presentation/outage_reminder_scheduler.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The notifications of a running blackout (#444).
void main() {
  const store = OutageClockStore();
  final now = DateTime.utc(2027, 1, 12, 20);

  late Map<int, Map<String, dynamic>> pending;
  late Map<int, Map<String, dynamic>> shown;
  late int calls;

  void mock() {
    pending = {};
    shown = {};
    calls = 0;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'initialize':
          return true;
        case 'pendingNotificationRequests':
          return pending.values.toList();
        case 'zonedSchedule':
          final a = Map<String, dynamic>.from(call.arguments as Map);
          pending[a['id'] as int] = a;
          calls++;
          return null;
        case 'show':
          final a = Map<String, dynamic>.from(call.arguments as Map);
          shown[a['id'] as int] = a;
          return null;
        case 'cancel':
          final id = (call.arguments as Map)['id'];
          pending.remove(id);
          shown.remove(id);
          return null;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> start(WidgetTester tester, {DateTime? at}) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: OutageReminderScheduler(now: () => at ?? now)),
        ),
      ),
    );
    await settle(tester);
  }

  /// The planned reminders, without Android's running notification.
  Map<int, DateTime> reminders() => {
    for (final MapEntry(:key, :value) in pending.entries)
      if (NotificationService.outageReminderIds.contains(key))
        key: DateTime.parse(
          value['scheduledDateTimeISO8601'] as String,
        ).toUtc(),
  };

  const fridge = 90420;
  const freezer = 90421;
  const thawed = 90422;

  void on([Map<String, Object> more = const {}]) =>
      SharedPreferences.setMockInitialValues({
        'notificationsEnabled': true,
        ...more,
      });

  testWidgets('starting the clock plans what it counts down to', (
    tester,
  ) async {
    mock();
    on();
    await start(tester);
    expect(pending, isEmpty);

    await store.save(
      OutageClock(startedAt: now, freezerFill: FreezerFill.half),
    );
    await settle(tester);
    expect(reminders(), {
      fridge: now.add(const Duration(hours: 4)),
      freezer: now.add(const Duration(hours: 24)),
      thawed: now.add(const Duration(hours: 26)),
    });

    // The freezer is full after all.
    await store.saveFill(FreezerFill.full);
    await settle(tester);
    expect(reminders()[freezer], now.add(const Duration(hours: 48)));
    expect(reminders()[thawed], now.add(const Duration(hours: 50)));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('power back takes all of them off, shown ones too', (
    tester,
  ) async {
    mock();
    on();
    await store.save(
      OutageClock(startedAt: now, freezerFill: FreezerFill.half),
    );
    await start(tester);
    expect(reminders(), hasLength(3));
    // The first has come up meanwhile.
    shown[fridge] = pending.remove(fridge)!;

    await store.clear();
    await settle(tester);
    expect(pending, isEmpty);
    expect(shown, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a blackout that ended while the app was closed leaves '
      'nothing behind', (tester) async {
    mock();
    on();
    pending[freezer] = {
      'id': freezer,
      'title': 'Gefriergerät',
      'body': 'um',
      'payload': NotificationService.outagePayload,
    };
    await start(tester);
    expect(pending, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a corrected start moves them, and what is over is not '
      'announced late', (tester) async {
    mock();
    on();
    await store.save(
      OutageClock(startedAt: now, freezerFill: FreezerFill.half),
    );
    await start(tester);

    // Off since the afternoon: the refrigerator is over already.
    await store.save(
      OutageClock(
        startedAt: now.subtract(const Duration(hours: 5)),
        freezerFill: FreezerFill.half,
      ),
    );
    await settle(tester);
    expect(reminders(), {
      freezer: now.add(const Duration(hours: 19)),
      thawed: now.add(const Duration(hours: 21)),
    });
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a restart in the middle leaves what was shown and plans the '
      'rest once', (tester) async {
    mock();
    on();
    await store.save(
      OutageClock(startedAt: now, freezerFill: FreezerFill.half),
    );
    await start(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    shown[fridge] = pending.remove(fridge)!;

    await start(tester, at: now.add(const Duration(hours: 6)));
    expect(shown, contains(fridge));
    expect(reminders(), {
      freezer: now.add(const Duration(hours: 24)),
      thawed: now.add(const Duration(hours: 26)),
    });

    // Arrivals that change nothing about the blackout plan nothing.
    final before = calls;
    announceSettingsArrival();
    await settle(tester);
    expect(calls, before);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a blackout started or ended on another device counts here', (
    tester,
  ) async {
    mock();
    on();
    await start(tester);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('outageStartedAt', now.toIso8601String());
    announceSettingsArrival();
    await settle(tester);
    expect(reminders(), hasLength(3));

    await prefs.remove('outageStartedAt');
    announceSettingsArrival();
    await settle(tester);
    expect(pending, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('switched off, nothing is planned; switched off later, all of '
      'it goes', (tester) async {
    mock();
    SharedPreferences.setMockInitialValues({'notificationsEnabled': false});
    await store.save(
      OutageClock(startedAt: now, freezerFill: FreezerFill.half),
    );
    await start(tester);
    expect(pending, isEmpty);
    expect(shown, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());

    mock();
    on({'outageStartedAt': now.toIso8601String()});
    await start(tester);
    expect(reminders(), hasLength(3));
    final context = tester.element(find.byType(OutageReminderScheduler));
    await ProviderScope.containerOf(context)
        .read(notificationsEnabledProvider.notifier)
        .setEnabled(false);
    await settle(tester);
    expect(pending, isEmpty);
    expect(shown, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the texts say since when, and leave the stock out', (
    tester,
  ) async {
    mock();
    on();
    await store.save(
      OutageClock(startedAt: now, freezerFill: FreezerFill.half),
    );
    await start(tester);
    // An Android alarm that needs no permission can come late: the text
    // is right then as well, because it names the time.
    expect(pending[fridge]!['title'], contains('4 Stunden'));
    expect(pending[freezer]!['title'], contains('24 Stunden'));
    for (final id in [fridge, freezer, thawed]) {
      expect(pending[id]!['body'], matches(RegExp(r'\d\d:\d\d')));
      expect(
        '${pending[id]!['title']} ${pending[id]!['body']}'.toLowerCase(),
        isNot(anyOf(contains('medi'), contains('insulin'))),
      );
      expect(pending[id]!['payload'], NotificationService.outagePayload);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Android keeps a silent countdown up that takes itself down', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    mock();
    on();
    await store.save(
      OutageClock(startedAt: now, freezerFill: FreezerFill.half),
    );
    await start(tester, at: now.add(const Duration(hours: 1)));
    final running = shown[90440]!['platformSpecifics'] as Map;
    expect(running['ongoing'], isTrue);
    expect(running['usesChronometer'], isTrue);
    expect(running['chronometerCountDown'], isTrue);
    expect(
      running['when'],
      now.add(const Duration(hours: 4)).millisecondsSinceEpoch,
    );
    expect(running['timeoutAfter'], const Duration(hours: 3).inMilliseconds);
    expect(running['importance'], Importance.low.value);
    // The freezer's follows on its own, with the app closed.
    final next = pending[90441]!;
    expect(
      DateTime.parse(next['scheduledDateTimeISO8601'] as String).toUtc(),
      now.add(const Duration(hours: 4)),
    );

    await store.clear();
    await settle(tester);
    expect(shown, isEmpty);
    expect(pending, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('and no other system does', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    mock();
    IOSFlutterLocalNotificationsPlugin.registerWith();
    on();
    await store.save(
      OutageClock(startedAt: now, freezerFill: FreezerFill.half),
    );
    await start(tester);
    expect(shown, isEmpty);
    expect(pending.keys, [fridge, freezer, thawed]);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });
}
