import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/error_log.dart';
import 'outage_devices.dart';
import 'outage_store.dart';

/// Who rings when the household asks for an alarm clock (#528).
enum OutageAlarmWay {
  /// Nobody the app can ask: iOS and iPadOS before 26, a phone without a
  /// clock app, every computer. The advice to set one by hand stands.
  none,

  /// The system, for this app: AlarmKit from iOS 26 on. The app can look
  /// its alarms up and take them off again.
  ours,

  /// Android's clock app, which is handed a time of day and a text. What
  /// becomes of the alarm there the app neither knows nor can change.
  clockApp,
}

enum OutageAlarmAnswer { done, notAllowed, failed }

/// An alarm clock for the end of a battery (#528), where a notification
/// would stay silent behind "Do not disturb".
///
/// It rings at a time and says that a time is up. It is told neither which
/// device nor what for, and nothing here keeps a list of its own: which
/// alarms are set, and whether they may ring, is what the system answers,
/// so a restart of the app leaves nothing out of step.
class OutageAlarms extends ChangeNotifier {
  @visibleForTesting
  OutageAlarms();

  static final instance = OutageAlarms();

  static const _channel = MethodChannel('de.dasevo.preppsuite/alarm');

  OutageAlarmWay _way = OutageAlarmWay.none;
  OutageAlarmWay get way => _way;

  /// By the system's id. Empty for every way but [OutageAlarmWay.ours].
  Map<String, DateTime> _alarms = const {};

  /// Whether an alarm was taken off because its time no longer held, and
  /// none has been set since.
  bool get takenOff => _takenOff;
  var _takenOff = false;

  /// Whether alarms are set that will not ring: the permission was taken
  /// back in the settings. The system lists them all the same, and rings
  /// them again once it is given back in time.
  bool get silenced => !_allowed && _alarms.isNotEmpty;
  var _allowed = true;

  /// Whether an alarm for [at] is set and will ring.
  bool isSetFor(DateTime at) => _allowed && _alarms.containsValue(at.toUtc());

  /// Asks the system again what it can do and what is set.
  Future<void> refresh() async {
    var way = OutageAlarmWay.none;
    var alarms = const <String, DateTime>{};
    var allowed = true;
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android)) {
      try {
        way = switch (await _channel.invokeMethod<String>('way')) {
          'ours' => OutageAlarmWay.ours,
          'clockApp' => OutageAlarmWay.clockApp,
          _ => OutageAlarmWay.none,
        };
        if (way == OutageAlarmWay.ours) {
          allowed = await _channel.invokeMethod<bool>('allowed') ?? true;
          alarms = await _list();
        }
      } on MissingPluginException {
        way = OutageAlarmWay.none;
      } on PlatformException catch (error, stack) {
        way = OutageAlarmWay.none;
        ErrorLog.instance.record(error, stack, context: 'outage alarms');
      }
    }
    if (way == _way && allowed == _allowed && mapEquals(alarms, _alarms)) {
      return;
    }
    _way = way;
    _allowed = allowed;
    _alarms = alarms;
    notifyListeners();
  }

  Future<Map<String, DateTime>> _list() async {
    final listed = await _channel.invokeMapMethod<String, int>('list');
    return {
      for (final MapEntry(:key, :value) in (listed ?? const {}).entries)
        key: DateTime.fromMillisecondsSinceEpoch(value, isUtc: true),
    };
  }

  /// Sets an alarm for [at] that shows [title]. The first one asks the
  /// person for permission; nothing before this does.
  Future<OutageAlarmAnswer> set(DateTime at, {required String title}) async {
    final local = at.toLocal();
    try {
      final answer = await _channel.invokeMethod<String>('set', {
        'at': at.millisecondsSinceEpoch,
        'hour': local.hour,
        'minute': local.minute,
        'title': title,
      });
      if (answer == 'notAllowed') return OutageAlarmAnswer.notAllowed;
      if (answer != 'done') return OutageAlarmAnswer.failed;
    } on MissingPluginException {
      return OutageAlarmAnswer.failed;
    } on PlatformException catch (error, stack) {
      ErrorLog.instance.record(error, stack, context: 'outage alarms');
      return OutageAlarmAnswer.failed;
    }
    _takenOff = false;
    await refresh();
    return OutageAlarmAnswer.done;
  }

  /// Takes the alarm for [at] off.
  Future<void> remove(DateTime at) => _cancel([
    for (final MapEntry(:key, :value) in _alarms.entries)
      if (value.isAtSameMomentAs(at)) key,
  ]);

  /// Takes every alarm of this app off: the household is being deleted.
  Future<void> removeAll() async {
    await refresh();
    await _cancel(_alarms.keys.toList());
  }

  Future<void> _cancel(List<String> ids) async {
    if (ids.isEmpty) return;
    try {
      await _channel.invokeMethod<void>('cancel', {'ids': ids});
    } on PlatformException catch (error, stack) {
      ErrorLog.instance.record(error, stack, context: 'outage alarms');
    }
    await refresh();
  }

  /// The page of the system's settings on which alarms are allowed.
  Future<void> openSettings() async {
    try {
      await _channel.invokeMethod<void>('openSettings');
    } on Object {
      // Nothing to open: the text beside the button says where to look.
    }
  }

  /// Takes off what no longer holds: every alarm once the power is back,
  /// and one whose time is not that of any battery any more.
  ///
  /// The alarms are listed before the clock is read, so one that is set in
  /// between is not measured against an older clock. A list of devices that
  /// is there and cannot be read takes nothing off: an alarm somebody
  /// relies on does not go because a key was missing for a moment.
  Future<void> follow({
    OutageClockStore clocks = const OutageClockStore(),
    OutageDeviceStore devices = const OutageDeviceStore(),
  }) async {
    await refresh();
    if (_way != OutageAlarmWay.ours) return;
    final set = Map.of(_alarms);
    final clock = await clocks.load();
    final listed = clock == null
        ? const <OutageDevice>[]
        : await devices.loadReadable();
    if (listed == null) return;
    final right = {
      if (clock != null)
        for (final device in listed)
          ...outageAlarmTimes(OutageDeviceRun(device, clock)),
    };
    final wrong = [
      for (final MapEntry(:key, :value) in set.entries)
        if (!right.contains(value)) key,
    ];
    await _cancel(wrong);
    final before = _takenOff;
    if (clock == null) {
      _takenOff = false;
    } else if (wrong.isNotEmpty && !wrong.any(_alarms.containsKey)) {
      _takenOff = true;
    }
    if (_takenOff != before) notifyListeners();
  }
}

/// When an alarm can be set for the battery now in a device: at the word
/// ahead its household chose, and at its end.
///
/// To the minute, downwards: that is what the screen shows, all a clock
/// app takes, and what an alarm is found again by. Past ones too -- an
/// alarm that is ringing right now is still the right one.
List<DateTime> outageAlarmTimes(OutageDeviceRun run) {
  DateTime minute(DateTime at) => DateTime.fromMillisecondsSinceEpoch(
    at.millisecondsSinceEpoch -
        at.millisecondsSinceEpoch % Duration.millisecondsPerMinute,
    isUtc: true,
  );
  final lead = run.device.lead;
  return [
    if (lead > Duration.zero && lead < run.device.runtime)
      minute(run.endsAt.subtract(lead)),
    minute(run.endsAt),
  ];
}

/// Whether a clock app that is told only the hour and the minute of [at]
/// would ring then, and not the day before.
///
/// Reckoned on the wall clock rather than as 24 hours: in the night the
/// clocks go forward, 23 and a half hours ahead is a time of day that also
/// comes in half an hour.
bool nextTimeOfDayIs(DateTime at, DateTime now) {
  final wanted = at.toLocal();
  final from = now.toLocal();
  DateTime on(int day) =>
      DateTime(from.year, from.month, day, wanted.hour, wanted.minute);
  final today = on(from.day);
  final next = today.isAfter(from) ? today : on(from.day + 1);
  return next.isAtSameMomentAs(at);
}
