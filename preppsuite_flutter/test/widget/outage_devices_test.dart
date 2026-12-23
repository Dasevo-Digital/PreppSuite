import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_devices.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_food_safety.dart';
import 'package:preppsuite_flutter/features/energy/application/outage_store.dart';
import 'package:preppsuite_flutter/features/energy/presentation/outage_devices_section.dart';
import 'package:preppsuite_flutter/features/energy/presentation/outage_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The household's own battery devices beside the blackout clock (#488).
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const store = OutageDeviceStore();
  // Local, as the wall shows it; the evening of the issue's example.
  final start = DateTime(2026, 12, 23, 19, 40);
  const device = OutageDevice(
    id: 'g1',
    label: 'Kasten im Flur',
    runtime: Duration(hours: 8),
    spares: 1,
    nextStep: 'Zur Wache fahren',
    phone: '0531 1234',
  );

  Widget app(Widget home) => MaterialApp(
    locale: const Locale('de'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );

  Future<void> section(
    WidgetTester tester, {
    OutageDevice device = device,
    DateTime? now,
    bool running = true,
  }) async {
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      app(
        Scaffold(
          body: SingleChildScrollView(
            child: OutageDevicesSection(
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

  testWidgets('says until when, what then, and whom to call', (tester) async {
    await section(tester);
    expect(find.text('Akku bis 03:40'), findsOneWidget);
    expect(find.text('Noch 3 Std. 30 Min.'), findsOneWidget);
    expect(find.text('Mit 1 Ersatzakku bis 11:40'), findsOneWidget);
    expect(find.text('Dann: Zur Wache fahren'), findsOneWidget);
    expect(find.text('Anrufen: 0531 1234'), findsOneWidget);
  });

  testWidgets('the evening before, the end is tomorrow', (tester) async {
    await section(tester, now: DateTime(2026, 12, 23, 20));
    expect(find.textContaining('Akku bis Do., 24.12.'), findsOneWidget);
  });

  testWidgets('says every time what it does not do', (tester) async {
    for (final running in [true, false]) {
      await section(tester, running: running);
      expect(find.textContaining('Die App überwacht nichts'), findsOneWidget);
      expect(find.textContaining('Alte Akkus halten kürzer'), findsOneWidget);
      expect(find.textContaining('kann überhört werden'), findsOneWidget);
    }
  });

  testWidgets('over, it says since when and keeps the next step', (
    tester,
  ) async {
    await section(tester, now: DateTime(2026, 12, 24, 4));
    expect(find.text('Laufzeit um seit 03:40'), findsOneWidget);
    expect(find.text('Dann: Zur Wache fahren'), findsOneWidget);
    // Not "until 11:40": that spare is not in it yet.
    expect(find.text('1 Ersatzakku'), findsOneWidget);
  });

  testWidgets('without a blackout it is only a list', (tester) async {
    await section(tester, running: false);
    expect(find.textContaining('Laut Anleitung 8 Std.'), findsOneWidget);
    expect(find.textContaining('Akku bis'), findsNothing);
    expect(find.text('Akku gewechselt'), findsNothing);
  });

  testWidgets('a device is written down with nothing filled in, and counts '
      'at once', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await const OutageClockStore().save(
      OutageClock(
        startedAt: DateTime.now().toUtc().subtract(const Duration(hours: 1)),
        freezerFill: FreezerFill.half,
      ),
    );
    await tester.pumpWidget(app(const OutageScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gerät hinzufügen'));
    await tester.pumpAndSettle();

    for (final field in tester.widgetList<EditableText>(
      find.byType(EditableText),
    )) {
      expect(field.controller.text, isEmpty);
    }
    // No runtime, no device: the app does not make one up.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Bezeichnung'),
      'Kasten im Flur',
    );
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Gib eine Laufzeit'), findsOneWidget);
    expect(await store.load(), isEmpty);

    await tester.enterText(find.widgetWithText(TextFormField, 'Stunden'), '3');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Geladene Ersatzakkus'),
      '2',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Was dann?'),
      'Zur Wache fahren',
    );
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Kasten im Flur'), findsOneWidget);
    expect(find.textContaining('Mit 2 Ersatzakkus bis'), findsOneWidget);
    expect((await store.load()).single.lead, const Duration(minutes: 60));

    // Another battery goes in, and the slip is taken back.
    await tester.tap(find.text('Akku gewechselt'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dieser Akku läuft seit'), findsOneWidget);
    expect(find.textContaining('Mit 1 Ersatzakku bis'), findsOneWidget);
    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dieser Akku läuft seit'), findsNothing);
    expect(find.textContaining('Mit 2 Ersatzakkus bis'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a restart in the middle of a blackout finds the same end', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await const OutageClockStore().save(
      OutageClock(
        startedAt: DateTime.now().toUtc().subtract(const Duration(hours: 1)),
        freezerFill: FreezerFill.half,
      ),
    );
    await store.put(device);
    String end() => tester.widget<Text>(find.textContaining('Akku bis')).data!;
    await tester.pumpWidget(app(const OutageScreen()));
    await tester.pumpAndSettle();
    final before = end();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app(const OutageScreen()));
    await tester.pumpAndSettle();
    expect(end(), before);

    // The power went two hours earlier than noted.
    await const OutageClockStore().save(
      OutageClock(
        startedAt: DateTime.now().toUtc().subtract(const Duration(hours: 3)),
        freezerFill: FreezerFill.half,
      ),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app(const OutageScreen()));
    await tester.pumpAndSettle();
    expect(end(), isNot(before));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('a battery changed before midnight and noted after it', () {
    expect(
      lastTimeOfDay(
        const TimeOfDay(hour: 23, minute: 50),
        DateTime(2026, 12, 24, 0, 10),
      ),
      DateTime(2026, 12, 23, 23, 50),
    );
    expect(
      lastTimeOfDay(
        const TimeOfDay(hour: 0, minute: 5),
        DateTime(2026, 12, 24, 0, 10),
      ),
      DateTime(2026, 12, 24, 0, 5),
    );
  });
}
