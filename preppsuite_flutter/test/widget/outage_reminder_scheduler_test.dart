import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/notification_service.dart';
import 'package:preppsuite_flutter/core/notifications_provider.dart';
import 'package:preppsuite_flutter/core/settings_arrival.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_devices.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_food_safety.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_store.dart';
import 'package:preppsuite_flutter/features/energy/presentation/outage_reminder_scheduler.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/energy/fake_alarm_channel.dart';

/// The notifications of a running blackout (#444).
void main() {
  const store = OutageClockStore();
  final now = DateTime.utc(2027, 1, 12, 20);

  late Map<int, Map<String, dynamic>> pending;
  late Map<int, Map<String, dynamic>> shown;
  late int calls;
  late bool refuses;

  void mock() {
    pending = {};
    shown = {};
    calls = 0;
    refuses = false;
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
          if (refuses) throw PlatformException(code: 'refused');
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

  testWidgets('what could not be planned is planned with the next change', (
    tester,
  ) async {
    mock();
    on();
    await start(tester);
    refuses = true;
    await store.save(
      OutageClock(startedAt: now, freezerFill: FreezerFill.half),
    );
    await settle(tester);
    expect(reminders(), isEmpty);

    // The same blackout once more, as an arrival from the folder brings it.
    refuses = false;
    await store.save(
      OutageClock(startedAt: now, freezerFill: FreezerFill.half),
    );
    await settle(tester);
    expect(reminders(), hasLength(3));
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

  testWidgets('an alarm goes with the blackout and with its time, also '
      'where notifications are switched off (#528)', (tester) async {
    final system = FakeAlarmChannel();
    SharedPreferences.setMockInitialValues({'notificationsEnabled': false});
    await const OutageDeviceStore().put(
      const OutageDevice(
        id: 'g1',
        label: 'Kasten im Flur',
        runtime: Duration(hours: 8),
      ),
    );
    await store.save(
      OutageClock(startedAt: now, freezerFill: FreezerFill.half),
    );
    final end = now.add(const Duration(hours: 8));
    system.alarms['a'] = end;
    await start(tester);
    expect(system.alarms.values, [end], reason: 'a start of the app');

    // Ended on another device, and heard of here with the folder.
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('outageStartedAt');
    announceSettingsArrival();
    await settle(tester);
    expect(system.alarms, isEmpty);

    await store.save(
      OutageClock(startedAt: now, freezerFill: FreezerFill.half),
    );
    await settle(tester);
    system.alarms['b'] = end;
    await store.save(
      OutageClock(
        startedAt: now.subtract(const Duration(minutes: 30)),
        freezerFill: FreezerFill.half,
      ),
    );
    await settle(tester);
    expect(system.alarms, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  group('the household\'s own devices (#488)', () {
    const devices = OutageDeviceStore();
    const first = 90423;
    const device = OutageDevice(
      id: 'g1',
      label: 'Kasten im Flur',
      runtime: Duration(hours: 8),
      spares: 1,
      nextStep: 'Zur Wache fahren',
      phone: '0531 1234',
    );

    Map<int, DateTime> own() => {
      for (final MapEntry(:key, :value) in reminders().entries)
        if (key >= first) key: value,
    };

    testWidgets('are announced ahead and at the end, without saying which', (
      tester,
    ) async {
      mock();
      on();
      await devices.put(device);
      await store.save(
        OutageClock(startedAt: now, freezerFill: FreezerFill.half),
      );
      await start(tester);
      expect(own(), {
        first: now.add(const Duration(hours: 7)),
        first + 1: now.add(const Duration(hours: 8)),
        first + 2: now.add(const Duration(hours: 15)),
        first + 3: now.add(const Duration(hours: 16)),
      });
      for (final id in own().keys) {
        // Everything Android is handed, not the title and body alone.
        final whole = '${pending[id]}';
        for (final secret in ['Kasten', 'Flur', 'Wache', '0531']) {
          expect(whole, isNot(contains(secret)));
        }
        expect(pending[id]!['title'], matches(RegExp(r'\d\d:\d\d')));
      }
      expect(
        pending[first]!['platformSpecifics']['channelId'],
        'outage-devices',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a corrected start and a changed battery move them, and '
        'what was shown about the food stays', (tester) async {
      mock();
      on();
      await devices.put(device);
      await store.save(
        OutageClock(startedAt: now, freezerFill: FreezerFill.half),
      );
      await start(tester, at: now.add(const Duration(hours: 5)));
      shown[fridge] = {'id': fridge};
      shown[first] = {'id': first};

      final swapped = now.add(const Duration(hours: 5));
      await devices.noteSwap('g1', swapped, 1);
      await settle(tester);
      expect(own().values, [
        swapped.add(const Duration(hours: 7)),
        swapped.add(const Duration(hours: 8)),
      ]);
      expect(shown, contains(fridge));
      expect(shown, isNot(contains(first)));

      // The power went only an hour ago: that change was before it.
      final later = now.add(const Duration(hours: 5, minutes: 30));
      await store.save(
        OutageClock(startedAt: later, freezerFill: FreezerFill.half),
      );
      await settle(tester);
      expect(own()[first + 1], later.add(const Duration(hours: 8)));
      expect(own(), hasLength(4));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('after a restart in the blackout they are planned again', (
      tester,
    ) async {
      mock();
      on();
      await devices.put(device);
      await store.save(
        OutageClock(startedAt: now, freezerFill: FreezerFill.half),
      );
      await start(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      pending.clear();
      await start(tester, at: now.add(const Duration(hours: 9)));
      expect(own().values, [
        now.add(const Duration(hours: 15)),
        now.add(const Duration(hours: 16)),
      ]);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('never more than the dozen that is set aside', (tester) async {
      mock();
      on();
      for (var i = 0; i < 6; i++) {
        await devices.put(
          OutageDevice(
            id: 'g$i',
            label: 'Gerät $i',
            runtime: Duration(minutes: 90 + i * 7),
            spares: 5,
          ),
        );
      }
      await store.save(
        OutageClock(startedAt: now, freezerFill: FreezerFill.half),
      );
      await start(tester);
      expect(reminders(), hasLength(NotificationService.outageReminderCount));
      expect(own().values.first, now.add(const Duration(minutes: 30)));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('power back takes them off and forgets the changed battery', (
      tester,
    ) async {
      mock();
      on();
      await devices.put(device);
      await store.save(
        OutageClock(startedAt: now, freezerFill: FreezerFill.half),
      );
      await start(tester);
      await devices.noteSwap('g1', now.add(const Duration(hours: 1)), 1);
      await settle(tester);
      await store.clear();
      await settle(tester);
      expect(pending, isEmpty);
      expect((await devices.load()).single.swappedAt, isNull);
      expect((await devices.load()).single.swaps, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });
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
    // Not folded into the pile of an evening's warnings.
    expect(running['groupKey'], 'outage-running');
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

  // Seen on a locked iPhone: "Eigene Geräte: Akkulaufzeit um s…", with the
  // time cut off, which is the one thing the title is there to say.
  test('the title of a device notification is short enough for its time', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      final time = locale.languageCode == 'en' ? '12:59 PM' : '23:59';
      for (final title in [
        l10n.outageDeviceNotice(time),
        l10n.outageDeviceNoticeOver(time),
      ]) {
        expect(title.length, lessThanOrEqualTo(28), reason: title);
      }
    }
  });
}
