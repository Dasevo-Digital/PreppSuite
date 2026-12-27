import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_alarms.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_devices.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_food_safety.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_store.dart';
import 'package:preppsuite_flutter/features/energy/presentation/outage_devices_section.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/energy/fake_alarm_channel.dart';

/// "Set alarm" beside a device on the blackout clock (#528).
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final start = DateTime(2026, 12, 23, 19, 40);
  const device = OutageDevice(
    id: 'g1',
    label: 'Kasten im Flur',
    runtime: Duration(hours: 8),
  );

  Future<void> section(
    WidgetTester tester, {
    DateTime? now,
    bool running = true,
    OutageDevice device = device,
  }) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: OutageDevicesSection(
              key: UniqueKey(),
              devices: [device],
              clock: running
                  ? OutageClock(
                      startedAt: start.toUtc(),
                      freezerFill: FreezerFill.half,
                    )
                  : null,
              now: now ?? DateTime(2026, 12, 24, 0, 10),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final buttons = find.textContaining(RegExp(r'^Wecker auf .* stellen$'));
  final iPhone = TargetPlatformVariant.only(TargetPlatform.iOS);
  final android = TargetPlatformVariant.only(TargetPlatform.android);

  testWidgets('an iPhone sets the alarm for the word ahead, shows it and '
      'takes it off', (tester) async {
    final system = FakeAlarmChannel();
    await section(tester);
    expect(find.textContaining('klingelt auch bei Stumm'), findsOneWidget);
    // Nobody is asked for permission by looking at the screen.
    expect(system.named('set'), isEmpty);

    // The battery lasts until 03:40, and an hour before is asked for.
    await tester.tap(find.text('Wecker auf 02:40 stellen'));
    await tester.pumpAndSettle();
    expect(system.alarms.values, [DateTime(2026, 12, 24, 2, 40).toUtc()]);
    expect(find.text('Wecker gestellt auf 02:40'), findsOneWidget);
    expect(buttons, findsNothing);

    await tester.tap(find.text('Wecker entfernen'));
    await tester.pumpAndSettle();
    expect(system.alarms, isEmpty);
    expect(find.text('Wecker auf 02:40 stellen'), findsOneWidget);
  }, variant: iPhone);

  testWidgets('after the word ahead comes the end, and after the end '
      'nothing', (tester) async {
    FakeAlarmChannel();
    await section(tester, now: DateTime(2026, 12, 24, 3));
    expect(find.text('Wecker auf 03:40 stellen'), findsOneWidget);
    await section(tester, now: DateTime(2026, 12, 24, 4));
    expect(buttons, findsNothing);
  }, variant: iPhone);

  testWidgets('refused, it says so and leads to the settings', (tester) async {
    final system = FakeAlarmChannel()..answer = 'notAllowed';
    await section(tester);
    await tester.tap(buttons);
    await tester.pumpAndSettle();
    expect(find.textContaining('darf hier keine Wecker'), findsOneWidget);
    expect(find.textContaining('Wecker gestellt'), findsNothing);
    await tester.tap(find.text('Einstellungen öffnen'));
    await tester.pumpAndSettle();
    expect(system.named('openSettings'), hasLength(1));
  }, variant: iPhone);

  testWidgets('an alarm that may no longer ring is not shown as set', (
    tester,
  ) async {
    final system = FakeAlarmChannel();
    await section(tester);
    await tester.tap(buttons);
    await tester.pumpAndSettle();
    expect(find.textContaining('Wecker gestellt'), findsOneWidget);

    // Taken back in the settings, from which the person then returns.
    system.allowed = false;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.textContaining('Wecker gestellt'), findsNothing);
    expect(find.textContaining('darf hier keine Wecker'), findsOneWidget);
    expect(buttons, findsOneWidget);
  }, variant: iPhone);

  testWidgets('an alarm taken off because the time changed is not missed '
      'in silence', (tester) async {
    FakeAlarmChannel();
    const clocks = OutageClockStore();
    await const OutageDeviceStore().put(device);
    await section(tester);
    await tester.tap(buttons);
    await tester.pumpAndSettle();
    await clocks.save(
      OutageClock(
        startedAt: start.toUtc().subtract(const Duration(minutes: 90)),
        freezerFill: FreezerFill.half,
      ),
    );
    await OutageAlarms.instance.follow();
    await tester.pumpAndSettle();
    expect(find.textContaining('ist der Wecker entfernt'), findsOneWidget);

    await clocks.clear();
    await OutageAlarms.instance.follow();
    await tester.pumpAndSettle();
    expect(find.textContaining('ist der Wecker entfernt'), findsNothing);
  }, variant: iPhone);

  testWidgets('before iOS 26 everything stays as it was', (tester) async {
    FakeAlarmChannel(way: 'none');
    await section(tester);
    expect(buttons, findsNothing);
    expect(find.textContaining('klingelt auch'), findsNothing);
    expect(
      find.textContaining('stell zusätzlich einen Wecker'),
      findsOneWidget,
    );
  }, variant: iPhone);

  testWidgets('Android hands it to the clock app and says beforehand that '
      'it cannot be taken back', (tester) async {
    final system = FakeAlarmChannel(way: 'clockApp');
    await section(tester);
    expect(find.textContaining('weder ändern noch löschen'), findsOneWidget);
    await tester.tap(find.text('Wecker auf 02:40 stellen'));
    await tester.pumpAndSettle();
    final handed = system.named('set').single.arguments as Map;
    expect((handed['hour'], handed['minute']), (2, 40));
    expect(handed['title'], 'PreppSuite: Zeit abgelaufen');
    expect('$handed', isNot(contains('Kasten')));
    // What became of it there is not known, and not claimed.
    expect(find.textContaining('Wecker gestellt'), findsNothing);
  }, variant: android);

  testWidgets('Android offers none more than a day ahead', (tester) async {
    FakeAlarmChannel(way: 'clockApp');
    const long = OutageDevice(
      id: 'g2',
      label: 'Funkgerät',
      runtime: Duration(hours: 60),
    );
    await section(tester, device: long);
    expect(buttons, findsNothing);
    await section(tester, device: long, now: DateTime(2026, 12, 25, 20));
    expect(buttons, findsOneWidget);
  }, variant: android);

  testWidgets('a phone without a clock app offers none', (tester) async {
    FakeAlarmChannel(way: 'none');
    await section(tester);
    expect(buttons, findsNothing);
  }, variant: android);

  testWidgets(
    'a computer has no button',
    (tester) async {
      FakeAlarmChannel();
      await section(tester);
      expect(buttons, findsNothing);
      expect(find.textContaining('klingelt auch'), findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    }),
  );

  testWidgets('without a blackout there is nothing to ring for', (
    tester,
  ) async {
    FakeAlarmChannel();
    await section(tester, running: false);
    expect(buttons, findsNothing);
    expect(find.textContaining('klingelt auch'), findsNothing);
  }, variant: iPhone);
}
