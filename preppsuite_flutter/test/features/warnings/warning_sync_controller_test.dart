import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/app_database_providers.dart';
import 'package:preppsuite_flutter/features/warnings/application/stored_warnings.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_freshness.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_service.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_status_store.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_store.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_sync_controller.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

/// Counts polls and holds each one open until it is released.
class _CountingPoll extends WarningPollService {
  _CountingPoll(AppDatabase database) : super(database: database);

  var polls = 0;
  Completer<void>? gate;

  /// The district each poll asked for, in order.
  final asked = <String?>[];

  /// The followed districts each poll asked for, in order.
  final askedExtra = <List<String>>[];

  @override
  Future<WarningPollResult> poll({
    required String countryCode,
    String? kreisSchluessel,
    Iterable<String> extraKreisSchluessel = const [],
    WarningRegionFilter? regions,
    Future<void> Function()? onStored,
  }) async {
    polls++;
    asked.add(kreisSchluessel);
    askedExtra.add(extraKreisSchluessel.toList());
    await gate?.future;
    return const WarningPollResult(
      fetched: 0,
      newsworthy: [],
      retired: 0,
      complete: true,
    );
  }
}

/// Stores a warning and the time, as a real poll does at its end.
class _StoringPoll extends _CountingPoll {
  _StoringPoll(this._database) : super(_database);

  final AppDatabase _database;

  @override
  Future<WarningPollResult> poll({
    required String countryCode,
    String? kreisSchluessel,
    Iterable<String> extraKreisSchluessel = const [],
    WarningRegionFilter? regions,
    Future<void> Function()? onStored,
  }) async {
    final result = await super.poll(countryCode: countryCode);
    await _database.upsertWarning(
      WarningsCompanion.insert(
        source: 'bbk',
        externalId: 'w-1',
        countryCode: countryCode,
        severity: 'minor',
        eventType: 'Nebel',
        headline: 'Nebel',
        effective: DateTime.utc(2026),
        sent: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ),
    );
    await const WarningPollStatusStore().record(complete: true);
    return result;
  }
}

void main() {
  const profile = HouseholdProfile(id: 'h', name: 'Zuhause', countryCode: 'DE');

  testWidgets('polls on start and every fifteen minutes while open', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final service = _CountingPoll(database);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        warningPollServiceProvider.overrideWithValue(service),
      ],
    );
    final keepAlive = container.listen(
      warningSyncControllerProvider(profile.warningFilter),
      (_, _) {},
    );

    await tester.pump();
    expect(service.polls, 1, reason: 'the first poll is at start');

    await tester.pump(warningForegroundPollInterval);
    expect(service.polls, 2);
    await tester.pump(warningForegroundPollInterval);
    expect(service.polls, 3);

    // Gone with the shell: no timer outlives it.
    keepAlive.close();
    container.dispose();
    await tester.pump(warningForegroundPollInterval * 2);
    expect(service.polls, 3);
    await database.close();
  });

  testWidgets('a poll that ends after its household was deleted leaves no '
      'warning behind (#535)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final service = _StoringPoll(database)..gate = Completer<void>();
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        warningPollServiceProvider.overrideWithValue(service),
      ],
    );
    final keepAlive = container.listen(
      warningSyncControllerProvider(profile.warningFilter),
      (_, _) {},
    );
    await tester.pump();
    service.gate!.complete();
    await tester.pump();
    expect(
      await database.select(database.warnings).get(),
      hasLength(1),
      reason: 'while there is a household, what it brought stays',
    );

    service.gate = Completer<void>();
    final poll = container
        .read(warningSyncControllerProvider(profile.warningFilter).notifier)
        .syncNow();
    await tester.pump();
    // What deleting the household does, with the poll still out.
    await const WarningRegionStore().clear();
    await forgetStoredWarnings(database);
    service.gate!.complete();
    await poll;

    expect(await database.select(database.warnings).get(), isEmpty);
    expect(
      (await const WarningPollStatusStore().load()).lastComplete,
      isNull,
      reason: 'an empty list must not read as current',
    );

    // And one that would only start now does not bring the region back.
    final late = container.read(
      warningSyncControllerProvider(profile.warningFilter).notifier,
    );
    final polls = service.polls;
    keepAlive.close();
    container.dispose();
    await late.syncNow();
    expect(service.polls, polls);
    expect(await const WarningRegionStore().isConfigured(), isFalse);
    await tester.pump();
    await database.close();
  });

  testWidgets('a tap during a running poll joins it', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final service = _CountingPoll(database)..gate = Completer<void>();
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        warningPollServiceProvider.overrideWithValue(service),
      ],
    );
    final keepAlive = container.listen(
      warningSyncControllerProvider(profile.warningFilter),
      (_, _) {},
    );
    await tester.pump();
    expect(service.polls, 1);
    expect(
      container
          .read(warningSyncControllerProvider(profile.warningFilter))
          .isLoading,
      isTrue,
    );

    final controller = container.read(
      warningSyncControllerProvider(profile.warningFilter).notifier,
    );
    final first = controller.syncNow();
    final second = controller.syncNow();
    expect(service.polls, 1, reason: 'the start-up poll is still out');

    service.gate!.complete();
    final results = await Future.wait([first, second]);
    expect(results.every((r) => r?.complete == true), isTrue);
    expect(service.polls, 1);
    expect(
      container
          .read(warningSyncControllerProvider(profile.warningFilter))
          .hasValue,
      isTrue,
    );

    // And once it is done, the next tap is a poll of its own.
    service.gate = null;
    await controller.syncNow();
    expect(service.polls, 2);

    keepAlive.close();
    container.dispose();
    await database.close();
  });

  group('back in front (#396)', () {
    /// Back to the front after a while in the background.
    void comeBack(WidgetTester tester) {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
    }

    /// Writes past the open app's copy of the preferences, as the
    /// background run does from its own isolate.
    Future<void> attemptedElsewhere(DateTime at) =>
        SharedPreferencesStorePlatform.instance.setValue(
          'String',
          'flutter.warningPollLastAttempt',
          at.toUtc().toIso8601String(),
        );

    testWidgets('polls when the last attempt is older than the interval', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final service = _CountingPoll(database);
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          warningPollServiceProvider.overrideWithValue(service),
        ],
      );
      final keepAlive = container.listen(
        warningSyncControllerProvider(profile.warningFilter),
        (_, _) {},
      );
      await tester.pump();
      expect(service.polls, 1);

      // The night: the last poll was at eleven, and the device slept.
      await attemptedElsewhere(
        DateTime.now().subtract(const Duration(hours: 8)),
      );
      comeBack(tester);
      await tester.pump();
      await tester.pump();

      expect(service.polls, 2);

      keepAlive.close();
      container.dispose();
      await database.close();
    });

    testWidgets('a recent background run is enough, and its time is shown', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final service = _CountingPoll(database);
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          warningPollServiceProvider.overrideWithValue(service),
        ],
      );
      final keepAlive = container.listen(
        warningSyncControllerProvider(profile.warningFilter),
        (_, _) {},
      );
      final status = container.listen(warningPollStatusProvider, (_, _) {});
      await tester.pump();
      expect(service.polls, 1);
      await tester.runAsync(
        () => container.read(warningPollStatusProvider.future),
      );

      final background = DateTime.now().toUtc().subtract(
        const Duration(minutes: 3),
      );
      await attemptedElsewhere(background);
      comeBack(tester);
      await tester.pump();
      await tester.pump();

      expect(service.polls, 1, reason: 'the background run polled just now');
      final shown = await tester.runAsync(
        () => container.read(warningPollStatusProvider.future),
      );
      expect(shown?.lastAttempt, background);

      status.close();
      keepAlive.close();
      container.dispose();
      await database.close();
    });
  });

  testWidgets('a changed household stops the old poll (#249)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final service = _CountingPoll(database);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        warningPollServiceProvider.overrideWithValue(service),
      ],
    );
    const braunschweig = HouseholdProfile(
      id: 'h',
      name: 'Zuhause',
      countryCode: 'DE',
      regionKey: '031010000000',
    );
    // The same household after "Meine Region" moved it: a new profile.
    const muenchen = HouseholdProfile(
      id: 'h',
      name: 'Zuhause',
      countryCode: 'DE',
      regionKey: '091620000000',
    );

    final before = container.listen(
      warningSyncControllerProvider(braunschweig.warningFilter),
      (_, _) {},
    );
    await tester.pump();
    // The shell now shows the new profile and lets go of the old one.
    before.close();
    final after = container.listen(
      warningSyncControllerProvider(muenchen.warningFilter),
      (_, _) {},
    );
    await tester.pump();
    expect(service.asked, ['03101', '09162']);

    service.asked.clear();
    await tester.pump(warningForegroundPollInterval);
    await tester.pump();

    expect(
      service.asked,
      ['09162'],
      reason: 'the old region is not asked again, and nobody polls twice',
    );
    final stored = await const WarningRegionStore().load();
    expect(stored?.ownKreisSchluessel, '09162');

    after.close();
    container.dispose();
    await database.close();
  });

  group('what is a new key (#452)', () {
    /// Braunschweig, with Wolfsburg followed.
    const household = HouseholdProfile(
      id: 'h',
      name: 'Zuhause',
      countryCode: 'DE',
      regionKey: '031010000000',
      personCount: 2,
      extraRegions: [
        WarningRegion(
          kind: WarningRegionKind.kreis,
          value: '03103',
          label: 'Oma',
        ),
      ],
    );

    ProviderContainer containerFor(
      AppDatabase database,
      WarningPollService service,
    ) => ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        warningPollServiceProvider.overrideWithValue(service),
      ],
    );

    testWidgets('another person or pet is the same controller, and no '
        'second poll', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      // The first poll is still out while the counts are tapped, as a
      // full poll over a slow connection is.
      final service = _CountingPoll(database)..gate = Completer<void>();
      final container = containerFor(database, service);

      var shown = container.listen(
        warningSyncControllerProvider(household.warningFilter),
        (_, _) {},
      );
      await tester.pump();
      expect(service.polls, 1);
      final controller = container.read(
        warningSyncControllerProvider(household.warningFilter).notifier,
      );

      // What the household overview's plus buttons save, one after the
      // other. Each is a new profile; the last one is read back from
      // storage, so not even the followed place is the same object.
      final taps = [
        household.copyWith(personCount: 3),
        household.copyWith(personCount: 3, children: 1),
        household.copyWith(personCount: 3, children: 1, dogs: 1),
        HouseholdProfile.fromJson(
          household
              .copyWith(personCount: 3, children: 1, dogs: 1, cats: 2)
              .toJson(),
        )!,
      ];
      for (final next in taps) {
        // The banner watches the new key before it lets go of the old.
        final following = container.listen(
          warningSyncControllerProvider(next.warningFilter),
          (_, _) {},
        );
        shown.close();
        shown = following;
        await tester.pump();
        expect(
          container.read(
            warningSyncControllerProvider(next.warningFilter).notifier,
          ),
          same(controller),
        );
      }
      expect(service.polls, 1, reason: 'one poll, not one more for each tap');

      service.gate!.complete();
      await tester.pump();
      service.gate = null;
      expect(service.polls, 1);
      // The one controller keeps its rhythm.
      await tester.pump(warningForegroundPollInterval);
      expect(service.polls, 2);

      shown.close();
      container.dispose();
      await database.close();
    });

    for (final (change, changed, own, followed) in [
      (
        'another own region',
        household.copyWith(regionKey: '091620000000'),
        '09162',
        ['03103'],
      ),
      (
        'another place to follow',
        household.copyWith(
          extraRegions: [
            ...household.extraRegions,
            const WarningRegion(
              kind: WarningRegionKind.kreis,
              value: '03157',
              label: 'Arbeit',
            ),
          ],
        ),
        '03101',
        ['03103', '03157'],
      ),
    ]) {
      testWidgets('$change is a new controller that polls once, and the old '
          'one is gone', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        final service = _CountingPoll(database);
        final container = containerFor(database, service);

        final before = container.listen(
          warningSyncControllerProvider(household.warningFilter),
          (_, _) {},
        );
        await tester.pump();
        expect(service.polls, 1);
        final old = container.read(
          warningSyncControllerProvider(household.warningFilter).notifier,
        );

        final after = container.listen(
          warningSyncControllerProvider(changed.warningFilter),
          (_, _) {},
        );
        before.close();
        await tester.pump();

        expect(service.polls, 2, reason: 'the new key polls at once');
        expect(service.asked.last, own);
        expect(service.askedExtra.last, followed);
        expect(
          container.read(
            warningSyncControllerProvider(changed.warningFilter).notifier,
          ),
          isNot(same(old)),
        );
        // Riverpod lets go of a key nobody watches on a timer of its own.
        await tester.pump(const Duration(milliseconds: 1));
        expect(
          container.read(
            warningSyncControllerProvider(household.warningFilter).exists,
          ),
          isFalse,
          reason: 'the old controller is disposed',
        );

        // And its timer with it: only the new one polls.
        await tester.pump(warningForegroundPollInterval);
        await tester.pump();
        expect(service.polls, 3);
        expect(service.asked.last, own);

        after.close();
        container.dispose();
        await database.close();
      });
    }
  });
}
