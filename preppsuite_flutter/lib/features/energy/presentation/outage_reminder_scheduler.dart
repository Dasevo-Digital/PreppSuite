import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_log.dart';
import '../../../core/notification_service.dart';
import '../../../core/notifications_provider.dart';
import '../../../core/settings_arrival.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/outage_alarms.dart';
import '../application/outage_devices.dart';
import '../application/outage_food_safety.dart';
import '../application/outage_steps.dart';
import '../application/outage_store.dart';
import 'outage_screen.dart';

/// Announces what the blackout clock counts down to (#444), and takes off
/// the alarms that no longer fit it (#528). Draws nothing.
///
/// In the shell and not on the clock's own screen: a blackout is started
/// and ended on any of the household's devices, and one that arrives here
/// with the shared folder has to plan and to cancel as well.
class OutageReminderScheduler extends ConsumerStatefulWidget {
  const OutageReminderScheduler({super.key, this.now = DateTime.now});

  final DateTime Function() now;

  @override
  ConsumerState<OutageReminderScheduler> createState() =>
      _OutageReminderSchedulerState();
}

class _OutageReminderSchedulerState
    extends ConsumerState<OutageReminderScheduler> {
  static const _store = OutageClockStore();
  static const _deviceStore = OutageDeviceStore();

  final _changes = <StreamSubscription<void>>[];

  /// What this run planned for; null until it has. An arrival that says
  /// nothing new about the blackout plans nothing again.
  (DateTime?, FreezerFill?, bool, String)? _planned;

  /// The household's own devices as they were planned for (#488). Apart
  /// from [_planned], because a changed battery makes nothing wrong that
  /// was shown about the refrigerator.
  String? _plannedDevices;
  var _running = false;
  var _again = false;

  @override
  void initState() {
    super.initState();
    for (final changes in [
      OutageClockStore.changes,
      OutageDeviceStore.changes,
    ]) {
      _changes.add(changes.listen((_) => unawaited(_follow())));
    }
    // After the first frame, which the texts of the language need.
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_follow()));
  }

  @override
  void dispose() {
    for (final changes in _changes) {
      unawaited(changes.cancel());
    }
    super.dispose();
  }

  /// One at a time: "off" and "on again" in quick succession would
  /// otherwise cancel each other's notifications.
  Future<void> _follow() async {
    unawaited(_followAlarms());
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        await _followOnce();
      } while (_again && mounted);
    } on Object catch (error, stack) {
      // What could not be planned counts as not planned: the next change
      // or arrival tries again, instead of taking it for done.
      _planned = null;
      _plannedDevices = null;
      ErrorLog.instance.record(error, stack, context: 'outage notices');
    } finally {
      _running = false;
    }
  }

  /// Beside the notifications and not before them: an alarm was asked for
  /// by hand and rings whether or not those are switched on, and what goes
  /// wrong with one must not cost the other.
  static Future<void> _followAlarms() async {
    try {
      await OutageAlarms.instance.follow();
    } on Object catch (error, stack) {
      ErrorLog.instance.record(error, stack, context: 'outage alarms');
    }
  }

  Future<void> _followOnce() async {
    if (!mounted) return;
    await ref.read(notificationsEnabledProvider.notifier).ensureLoaded();
    final clock = await _store.load();
    if (clock == null) await _deviceStore.forgetSwaps();
    final devices = clock == null
        ? const <OutageDevice>[]
        : await _deviceStore.load();
    if (!mounted) return;
    final enabled = ref.read(notificationsEnabledProvider);
    final l10n = AppLocalizations.of(context)!;
    final plan = (
      clock?.startedAt,
      clock?.freezerFill,
      enabled,
      l10n.localeName,
    );
    final devicePlan = encodeOutageDevices(devices);
    final samePlan = plan == _planned;
    if (samePlan && devicePlan == _plannedDevices) return;
    final first = _planned == null;
    _planned = plan;
    _plannedDevices = devicePlan;

    final service = NotificationService.instance;
    if (clock == null || !enabled) {
      // Switched off since before this start, `ExpiryReminderScheduler`
      // has taken every kind off already.
      if (enabled || !first) await service.cancelOutageNotices();
      return;
    }
    final firstDeviceId =
        NotificationService.firstOutageReminderId + OutageStage.values.length;
    // Another start or another freezer makes what was already shown wrong,
    // and another battery what was shown about devices; a start of the app
    // makes nothing wrong, and leaves it where it is.
    if (!samePlan && !first) {
      await service.cancelOutageNotices();
    } else if (!first) {
      await service.cancelOutageNotices([
        for (var i = 0; i < maxOutageDeviceNotices; i++) firstDeviceId + i,
      ]);
    }

    final now = widget.now().toUtc();
    final steps = outageStepsAhead(clock, now);
    final ownDevices = outageDeviceNotices(
      devices,
      clock,
      now: now,
    ).take(maxOutageDeviceNotices);
    await service.scheduleOutageNotices([
      for (final step in steps)
        OutageNotice(
          id: NotificationService.firstOutageReminderId + step.stage.index,
          at: step.endsAt,
          title: outageNoticeTitle(l10n, step),
          body: outageNoticeBody(l10n, step),
        ),
      for (final (index, notice) in ownDevices.indexed)
        OutageNotice(
          id: firstDeviceId + index,
          at: notice.at,
          title: outageDeviceNoticeTitle(l10n, notice),
          body: l10n.outageDeviceNoticeBody,
          ownDevice: true,
        ),
    ]);
    if (samePlan) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await service.showOutageCountdowns([
      for (final step in steps)
        OutageCountdown(
          id: NotificationService.firstOutageCountdownId + step.stage.index,
          from: step.from,
          until: step.endsAt,
          title: _countdownTitle(l10n, step, now),
          body: l10n.outageRunningSince(
            outageClockTime(clock.startedAt, l10n.localeName, withDay: true),
          ),
        ),
    ], now: now);
  }

  /// The time as well as the countdown: a countdown that Android starts
  /// late runs past zero, and the time beside it stays right.
  String _countdownTitle(AppLocalizations l10n, OutageStep step, DateTime now) {
    final time = outageClockTime(
      step.endsAt,
      l10n.localeName,
      now: step.from.isAfter(now) ? step.from : now,
    );
    return switch (step.stage) {
      OutageStage.refrigerator => l10n.outageCountdownRefrigerator(time),
      OutageStage.freezer => l10n.outageCountdownFreezer(time),
      OutageStage.thawed => l10n.outageCountdownThawed(time),
    };
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(settingsArrivalProvider, (_, _) => unawaited(_follow()))
      ..listen(notificationsEnabledProvider, (_, _) => unawaited(_follow()));
    return const SizedBox.shrink();
  }
}

/// What a notification about the household's own devices is headed (#488):
/// until when, or since when, and never which device.
String outageDeviceNoticeTitle(
  AppLocalizations l10n,
  OutageDeviceNotice notice,
) {
  final time = outageClockTime(notice.endsAt, l10n.localeName, now: notice.at);
  return notice.isEnd
      ? l10n.outageDeviceNoticeOver(time)
      : l10n.outageDeviceNotice(time);
}

/// What a notification for [step] is headed. The hours it was counted
/// with are in it, since the freezer's depend on an answer.
String outageNoticeTitle(AppLocalizations l10n, OutageStep step) =>
    switch (step.stage) {
      OutageStage.refrigerator => l10n.outageNoticeRefrigerator(
        step.window.inHours,
      ),
      OutageStage.freezer => l10n.outageNoticeFreezer(step.window.inHours),
      OutageStage.thawed => l10n.outageNoticeThawed,
    };

/// And what it says. Since when, because it can come late, and never what
/// is in the stock: this is read on a locked screen.
String outageNoticeBody(AppLocalizations l10n, OutageStep step) {
  final time = outageClockTime(
    step.endsAt,
    l10n.localeName,
    now: step.endsAt,
  );
  return switch (step.stage) {
    OutageStage.refrigerator => l10n.outageNoticeRefrigeratorBody(time),
    OutageStage.freezer => l10n.outageNoticeFreezerBody(
      time,
      perishableGrace.inHours,
    ),
    OutageStage.thawed => l10n.outageNoticeThawedBody(time),
  };
}
