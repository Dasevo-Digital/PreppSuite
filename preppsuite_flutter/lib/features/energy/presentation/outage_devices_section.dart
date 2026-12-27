import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/phone_call.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/outage_alarms.dart';
import '../application/outage_devices.dart';
import '../application/outage_store.dart';
import 'outage_device_form_screen.dart';
import 'outage_screen.dart';

/// The household's own battery devices on the blackout clock (#488).
///
/// A list of times and of what was agreed, for whatever somebody writes
/// down. What it is not stands above it every time: the app watches
/// nothing, and an end worked out from a manual is not a measurement.
class OutageDevicesSection extends StatefulWidget {
  const OutageDevicesSection({
    super.key,
    required this.devices,
    required this.clock,
    required this.now,
  });

  final List<OutageDevice> devices;

  /// The blackout under way, or null: then the list is only kept.
  final OutageClock? clock;
  final DateTime now;

  @override
  State<OutageDevicesSection> createState() => _OutageDevicesSectionState();
}

class _OutageDevicesSectionState extends State<OutageDevicesSection> {
  static final _alarms = OutageAlarms.instance;

  /// Alarms can be allowed or forbidden in the system's settings, and a
  /// clock app installed, while this screen is open behind them (#528).
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    unawaited(_alarms.refresh());
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(_alarms.refresh()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  static void _edit(BuildContext context, [OutageDevice? existing]) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OutageDeviceFormScreen(existing: existing),
        ),
      );

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: _alarms, builder: _list);

  Widget _list(BuildContext context, Widget? _) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final devices = widget.devices;
    final clock = widget.clock;
    final now = widget.now;
    final ahead = clock == null
        ? 0
        : outageDeviceNotices(devices, clock, now: now).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.outageDevicesTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (devices.isEmpty)
          Text(l10n.outageDevicesIntro)
        else ...[
          Text(l10n.outageDevicesLimits),
          const SizedBox(height: 12),
          if (clock != null) ...[
            if (_alarms.takenOff) ...[
              Text(
                l10n.outageDeviceAlarmTakenOff,
                style: TextStyle(color: theme.colorScheme.error),
              ),
              const SizedBox(height: 12),
            ],
            if (_alarms.silenced) ...[
              Text(
                l10n.outageDeviceAlarmNotAllowed,
                style: TextStyle(color: theme.colorScheme.error),
              ),
              const SizedBox(height: 12),
            ],
            if (_alarmHint(l10n) case final hint?) ...[
              Text(hint),
              const SizedBox(height: 12),
            ],
          ],
          for (final device in devices)
            _DeviceCard(
              device: device,
              run: clock == null ? null : OutageDeviceRun(device, clock),
              now: now,
              alarms: _alarms,
              onEdit: () => _edit(context, device),
            ),
          if (ahead > maxOutageDeviceNotices) ...[
            Text(l10n.outageDevicesMore(maxOutageDeviceNotices)),
            const SizedBox(height: 8),
          ],
          Text(l10n.outageDevicesHere, style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _edit(context),
          icon: const Icon(Icons.add),
          label: Text(l10n.outageDeviceAdd),
        ),
      ],
    );
  }

  /// What becomes of an alarm, said before the button rather than after:
  /// one in Android's clock app is the household's to delete.
  static String? _alarmHint(AppLocalizations l10n) => switch (_alarms.way) {
    OutageAlarmWay.none => null,
    OutageAlarmWay.ours => l10n.outageDeviceAlarmOurs,
    OutageAlarmWay.clockApp => l10n.outageDeviceAlarmClockApp,
  };
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.run,
    required this.now,
    required this.alarms,
    required this.onEdit,
  });

  final OutageDevice device;
  final OutageDeviceRun? run;
  final DateTime now;
  final OutageAlarms alarms;
  final VoidCallback onEdit;

  static const _store = OutageDeviceStore();

  /// Another battery is in, from now on. A spare goes off the count where
  /// there is one left; without one it was charged somewhere.
  Future<void> _swapped(BuildContext context, OutageDeviceRun run) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final before = (run.isSwapped ? device.swaps : 0);
    await _store.noteSwap(
      device.id,
      DateTime.now(),
      before + (run.sparesLeft > 0 ? 1 : 0),
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${device.label}: '
            '${run.sparesLeft > 0 ? l10n.outageDeviceSwapped : l10n.outageDeviceCharged}',
          ),
          action: SnackBarAction(
            label: l10n.undoAction,
            onPressed: () => _store.noteSwap(
              device.id,
              device.swappedAt,
              device.swaps,
            ),
          ),
        ),
      );
  }

  /// The change was earlier than it was noted: the clock would otherwise
  /// give the battery longer than it has.
  Future<void> _correct(BuildContext context, OutageDeviceRun run) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(run.since.toLocal()),
      helpText: l10n.outageDeviceSinceQuestion,
    );
    if (picked == null) return;
    final at = lastTimeOfDay(picked, DateTime.now());
    if (OutageDeviceRun(
      device.withSwap(at, device.swaps),
      OutageClock(startedAt: run.startedAt, freezerFill: _anyFill),
    ).isSwapped) {
      await _store.noteSwap(device.id, at, device.swaps);
      return;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.outageDeviceSinceTooEarly)));
  }

  static const _anyFill = OutageClockStore.unansweredFill;

  Future<void> _setAlarm(BuildContext context, DateTime at) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final answer = await alarms.set(at, title: l10n.outageDeviceAlarmTitle);
    if (answer == OutageAlarmAnswer.done) return;
    final notAllowed = answer == OutageAlarmAnswer.notAllowed;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            notAllowed
                ? l10n.outageDeviceAlarmNotAllowed
                : l10n.outageDeviceAlarmFailed,
          ),
          action: notAllowed
              ? SnackBarAction(
                  label: l10n.operationsOpenSettings,
                  onPressed: () => unawaited(alarms.openSettings()),
                )
              : null,
        ),
      );
  }

  /// The alarms set for this battery, and a button for the next moment
  /// that has none: the word ahead first, then the end.
  List<Widget> _alarmRows(
    BuildContext context,
    OutageDeviceRun run,
    String Function(DateTime at) time,
  ) {
    if (alarms.way == OutageAlarmWay.none) return const [];
    final l10n = AppLocalizations.of(context)!;
    final ahead = outageAlarmTimes(run).where((at) => at.isAfter(now)).toList();
    final next = ahead.firstOrNull;
    return [
      for (final at in ahead)
        if (alarms.isSetFor(at))
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              const Icon(Icons.alarm_on),
              Text(l10n.outageDeviceAlarmIsSet(time(at))),
              TextButton(
                onPressed: () => unawaited(alarms.remove(at)),
                child: Text(l10n.outageDeviceAlarmRemove),
              ),
            ],
          ),
      if (next != null &&
          !alarms.isSetFor(next) &&
          (alarms.way == OutageAlarmWay.ours || nextTimeOfDayIs(next, now)))
        OutlinedButton.icon(
          onPressed: () => _setAlarm(context, next),
          icon: const Icon(Icons.alarm_add),
          label: Text(l10n.outageDeviceAlarmSet(time(next))),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final run = this.run;
    final over = run != null && run.isOver(now);
    String time(DateTime at) => outageClockTime(at, l10n.localeName, now: now);
    final phone = device.phone.trim();
    final then = device.nextStep.trim();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: over
          ? theme.colorScheme.errorContainer
          : theme.colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(device.label, style: theme.textTheme.titleMedium),
                ),
                IconButton(
                  tooltip: l10n.outageDeviceEdit,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            if (run == null)
              Text(
                l10n.outageDeviceLasts(
                  outageDurationText(l10n, device.runtime),
                ),
              )
            else ...[
              Text(
                over
                    ? l10n.outageDeviceOver(time(run.endsAt))
                    : l10n.outageDeviceUntil(time(run.endsAt)),
                style: theme.textTheme.headlineSmall,
              ),
              if (!over)
                Text(
                  l10n.outageRemaining(
                    outageDurationText(l10n, run.endsAt.difference(now)),
                  ),
                ),
            ],
            const SizedBox(height: 4),
            Text(
              run != null && !over && run.sparesLeft > 0
                  ? l10n.outageDeviceSparesUntil(
                      run.sparesLeft,
                      time(run.lastEndsAt),
                    )
                  : l10n.outageDeviceSparesCount(
                      run?.sparesLeft ?? device.spares,
                    ),
            ),
            if (then.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                l10n.outageDeviceThen(then),
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (run != null && run.isSwapped)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(
                    l10n.outageDeviceSince(time(run.since)),
                    style: theme.textTheme.bodySmall,
                  ),
                  TextButton(
                    onPressed: () => _correct(context, run),
                    child: Text(l10n.outageChangeStart),
                  ),
                ],
              ),
            if (run != null)
              for (final row in _alarmRows(context, run, time)) ...[
                const SizedBox(height: 8),
                row,
              ],
            if (run != null || phone.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (run != null)
                    FilledButton.tonalIcon(
                      onPressed: () => _swapped(context, run),
                      icon: const Icon(Icons.battery_charging_full),
                      label: Text(
                        run.sparesLeft > 0
                            ? l10n.outageDeviceSwapped
                            : l10n.outageDeviceCharged,
                      ),
                    ),
                  if (phone.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () => callNumber(context, phone),
                      icon: const Icon(Icons.call),
                      label: Text('${l10n.reviewContactCall}: $phone'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The last time it was [time], as of [now]: today, or yesterday for one
/// still to come. A battery changed at 23:50 and noted at 00:10.
DateTime lastTimeOfDay(TimeOfDay time, DateTime now) {
  final today = DateTime(now.year, now.month, now.day, time.hour, time.minute);
  return today.isAfter(now)
      ? DateTime(now.year, now.month, now.day - 1, time.hour, time.minute)
      : today;
}
