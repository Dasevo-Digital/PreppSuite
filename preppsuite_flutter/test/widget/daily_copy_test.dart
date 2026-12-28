import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/settings/application/daily_copy.dart';
import 'package:preppsuite_flutter/features/settings/presentation/backup_card.dart';
import 'package:preppsuite_flutter/features/settings/presentation/database_snapshot_scheduler.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'accessibility.dart';

class _Copies extends DailyCopyController {
  _Copies([this.status = const DailyCopyStatus()]);

  final DailyCopyStatus status;
  final asked = <DateTime>[];

  @override
  DailyCopyStatus build() => status;

  @override
  Future<void> takeIfDue({DateTime? now}) async => asked.add(now!);
}

/// When the daily copy is asked for, and what the settings say of it (#544).
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the scheduler', () {
    late _Copies copies;
    late DateTime clock;
    final start = DateTime.utc(2026, 12, 20, 8);

    Future<void> open(WidgetTester tester) async {
      copies = _Copies();
      clock = start;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [dailyCopyProvider.overrideWith(() => copies)],
          child: DatabaseSnapshotScheduler(now: () => clock),
        ),
      );
    }

    Future<void> pass(WidgetTester tester, Duration time) async {
      clock = clock.add(time);
      await tester.pump(time);
    }

    void state(WidgetTester tester, AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);

    void suspend(WidgetTester tester) {
      state(tester, AppLifecycleState.inactive);
      state(tester, AppLifecycleState.hidden);
      state(tester, AppLifecycleState.paused);
    }

    void resume(WidgetTester tester) {
      state(tester, AppLifecycleState.hidden);
      state(tester, AppLifecycleState.inactive);
      state(tester, AppLifecycleState.resumed);
    }

    testWidgets('asks after half a minute and then every hour', (tester) async {
      await open(tester);
      await pass(tester, const Duration(seconds: 29));
      expect(copies.asked, isEmpty);
      await pass(tester, const Duration(seconds: 1));
      expect(copies.asked, [clock]);
      for (var hour = 0; hour < 24; hour++) {
        await pass(tester, DatabaseSnapshotScheduler.every);
      }
      expect(copies.asked, hasLength(25));
      expect(copies.asked.last, clock);
    });

    testWidgets('asks soon after the app comes back days later', (
      tester,
    ) async {
      await open(tester);
      await pass(tester, DatabaseSnapshotScheduler.delay);
      suspend(tester);
      // The timers stood still.
      clock = clock.add(const Duration(days: 2));
      resume(tester);
      await pass(tester, DatabaseSnapshotScheduler.delay);
      expect(copies.asked, hasLength(2));

      // Switching back and forth between windows is no reason to ask.
      for (var i = 0; i < 5; i++) {
        suspend(tester);
        resume(tester);
        await pass(tester, DatabaseSnapshotScheduler.delay);
      }
      expect(copies.asked, hasLength(2));
    });

    testWidgets('does not ask again once it is gone', (tester) async {
      await open(tester);
      await pass(tester, DatabaseSnapshotScheduler.delay);
      await tester.pumpWidget(const SizedBox.shrink());
      await pass(tester, const Duration(days: 1));
      expect(copies.asked, hasLength(1));
    });
  });

  group('the settings', () {
    Future<void> show(WidgetTester tester, DailyCopyStatus status) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [dailyCopyProvider.overrideWith(() => _Copies(status))],
          child: MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: SingleChildScrollView(
                  child: BackupCard(
                    householdId: 'home',
                    l10n: AppLocalizations.of(context)!,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final now = DateTime.now();
    const full = FileSystemException(
      'write failed',
      'x',
      OSError('No space left on device', 28),
    );

    testWidgets('say when the last one was, and that it is no backup', (
      tester,
    ) async {
      await show(tester, DailyCopyStatus(newest: now, looked: true));
      expect(find.textContaining('(heute)'), findsOneWidget);
      expect(
        find.textContaining('Eine Datensicherung ersetzen sie nicht'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.warning_amber_outlined), findsNothing);
      await expectAccessible(tester);
    });

    testWidgets('keep quiet about one failure, and not about days of them', (
      tester,
    ) async {
      DailyCopyStatus since(int days) => DailyCopyStatus(
        newest: DateTime(now.year, now.month, now.day - days, 12),
        error: full,
        looked: true,
      );
      await show(tester, since(1));
      expect(find.textContaining('gelingt nicht mehr'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await show(tester, since(4));
      expect(find.textContaining('(vor 4 Tagen)'), findsOneWidget);
      expect(
        find.textContaining(
          'gelingt nicht mehr. Auf dem Datenträger ist kein Platz',
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.warning_amber_outlined), findsOneWidget);
      await expectAccessible(tester);
    });

    testWidgets('say nothing before there is something to say', (tester) async {
      await show(tester, const DailyCopyStatus());
      expect(find.textContaining('automatische Kopie'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await show(tester, const DailyCopyStatus(looked: true));
      expect(find.textContaining('automatische Kopie'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await show(tester, const DailyCopyStatus(looked: true, error: full));
      expect(find.text('Noch keine automatische Kopie'), findsOneWidget);
    });
  });
}
