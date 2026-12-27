import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/private_preferences.dart';
import 'outage_store.dart';

/// A device of the household's own that runs on a battery while the power
/// is off (#488): how long, and what has been agreed for when it ends.
///
/// Whatever the household writes down, and nothing the app knows: no
/// example, no preset and no figure of its own. The runtime is the one in
/// the device's manual. This is a clock beside a clock; it measures
/// nothing and watches nothing.
class OutageDevice {
  const OutageDevice({
    required this.id,
    required this.label,
    required this.runtime,
    this.spares = 0,
    this.nextStep = '',
    this.phone = '',
    this.lead = defaultLead,
    this.swappedAt,
    this.swaps = 0,
  });

  /// How far ahead of the end a notification can come. An hour unless
  /// somebody chooses otherwise: Android may deliver it late.
  static const leads = [
    Duration.zero,
    Duration(minutes: 15),
    Duration(minutes: 30),
    Duration(minutes: 60),
  ];
  static const defaultLead = Duration(minutes: 60);

  static const longestRuntime = Duration(days: 30);
  static const mostSpares = 99;

  final String id;
  final String label;

  /// Of one battery, as the manual gives it.
  final Duration runtime;

  /// Charged ones put by, not counting the one in the device.
  final int spares;

  /// What happens then, in the household's words.
  final String nextStep;
  final String phone;
  final Duration lead;

  /// When a battery was last changed or charged, and how many of the
  /// spares that took. Both are about one blackout: see [OutageDeviceRun].
  final DateTime? swappedAt;
  final int swaps;

  OutageDevice withSwap(DateTime? at, int swaps) => OutageDevice(
    id: id,
    label: label,
    runtime: runtime,
    spares: spares,
    nextStep: nextStep,
    phone: phone,
    lead: lead,
    swappedAt: at,
    swaps: swaps,
  );

  Map<String, Object> toJson() => {
    'id': id,
    'label': label,
    'minutes': runtime.inMinutes,
    'spares': spares,
    'then': nextStep,
    'phone': phone,
    'lead': lead.inMinutes,
    if (swappedAt case final at?) 'swappedAt': at.toUtc().toIso8601String(),
    if (swaps > 0) 'swaps': swaps,
  };

  /// Null for what cannot be counted with.
  static OutageDevice? fromJson(Object? value) {
    if (value is! Map) return null;
    int number(String key) => switch (value[key]) {
      final int number => number,
      _ => 0,
    };
    final id = value['id'];
    final label = value['label'];
    final minutes = number('minutes');
    if (id is! String || label is! String) return null;
    if (minutes < 1 || minutes > longestRuntime.inMinutes) return null;
    final lead = value['lead'];
    final then = value['then'];
    final phone = value['phone'];
    final swappedAt = value['swappedAt'];
    return OutageDevice(
      id: id,
      label: label,
      runtime: Duration(minutes: minutes),
      spares: number('spares').clamp(0, mostSpares),
      nextStep: then is String ? then : '',
      phone: phone is String ? phone : '',
      lead: lead is int && lead >= 0 ? Duration(minutes: lead) : defaultLead,
      swappedAt: swappedAt is String
          ? DateTime.tryParse(swappedAt)?.toUtc()
          : null,
      swaps: number('swaps').clamp(0, mostSpares),
    );
  }
}

/// [device] during the blackout of a clock. Instants in UTC: eight hours
/// are eight hours in the night the clocks change too.
class OutageDeviceRun {
  OutageDeviceRun(this.device, OutageClock clock)
    : startedAt = clock.startedAt.toUtc();

  final OutageDevice device;

  /// When the power went.
  final DateTime startedAt;

  /// Changed since this blackout began. What is noted from an earlier one
  /// is over with it, also where that one ended on another device.
  bool get isSwapped =>
      device.swappedAt != null && !device.swappedAt!.isBefore(startedAt);

  /// When the battery now in it began.
  DateTime get since => isSwapped ? device.swappedAt!.toUtc() : startedAt;

  int get sparesLeft {
    final left = device.spares - (isSwapped ? device.swaps : 0);
    return left < 0 ? 0 : left;
  }

  /// When the battery now in it is through, going by the manual.
  DateTime get endsAt => since.add(device.runtime);

  /// And when the last spare is, each put in as the one before it ends.
  DateTime get lastEndsAt => since.add(device.runtime * (1 + sparesLeft));

  bool isOver(DateTime now) => !now.isBefore(endsAt);
}

/// One notification about the household's own devices. Without saying
/// which: it is read on a locked screen, and what somebody depends on is
/// nobody's business there.
class OutageDeviceNotice {
  const OutageDeviceNotice({required this.at, required this.endsAt});

  final DateTime at;
  final DateTime endsAt;

  /// The end itself rather than the word ahead of it.
  bool get isEnd => at == endsAt;
}

/// How many of [outageDeviceNotices] are planned at a time: what the
/// refrigerator and the freezer leave of the dozen a blackout has.
const maxOutageDeviceNotices = 9;

/// Every notification still to come at [now], the soonest first.
///
/// For every battery there is, as if each were changed the moment the one
/// before it ends: somebody busy changing it does not always note it here
/// as well. Ends in the same minute are one notification.
List<OutageDeviceNotice> outageDeviceNotices(
  List<OutageDevice> devices,
  OutageClock clock, {
  required DateTime now,
}) {
  final notices = <(int, int), OutageDeviceNotice>{};
  int minute(DateTime at) =>
      at.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute;
  void add(DateTime at, DateTime endsAt) {
    if (!at.isAfter(now)) return;
    notices.putIfAbsent(
      (minute(at), minute(endsAt)),
      () => OutageDeviceNotice(at: at, endsAt: endsAt),
    );
  }

  for (final device in devices) {
    final run = OutageDeviceRun(device, clock);
    for (var battery = 1; battery <= 1 + run.sparesLeft; battery++) {
      final ends = run.since.add(device.runtime * battery);
      // Longer ahead than a battery lasts would be about the one before.
      if (device.lead > Duration.zero && device.lead < device.runtime) {
        add(ends.subtract(device.lead), ends);
      }
      add(ends, ends);
    }
  }
  return notices.values.toList()..sort((a, b) => a.at.compareTo(b.at));
}

String encodeOutageDevices(List<OutageDevice> devices) =>
    jsonEncode([for (final device in devices) device.toJson()]);

/// Never throws: what cannot be read is left out.
List<OutageDevice> decodeOutageDevices(String? raw) {
  if (raw == null) return const [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return [for (final item in decoded) ?OutageDevice.fromJson(item)];
  } on FormatException {
    return const [];
  }
}

/// Keeps the list sealed with the other private settings, on this device
/// and in its own backup (#488).
///
/// Not a table: what a device is called and when it needs a battery says
/// something about the health of whoever depends on it. A row would be in
/// every snapshot unless each road out of the app left it out by name;
/// `CarriedWhen.deviceOnly` already means exactly that and is tested.
class OutageDeviceStore {
  const OutageDeviceStore();

  static const key = 'outageDevices.v1';

  static final _changes = StreamController<void>.broadcast();

  /// After every write.
  static Stream<void> get changes => _changes.stream;

  Future<List<OutageDevice>> load() async {
    try {
      return decodeOutageDevices(
        await const PrivatePreferences().getString(key),
      );
    } on Object {
      return const [];
    }
  }

  /// As [load], but null for a list that is there and cannot be read now.
  /// To [load] that is an empty one, which is right for a screen and wrong
  /// for whoever takes something off because no device needs it (#528).
  Future<List<OutageDevice>?> loadReadable() async {
    try {
      final raw = await const PrivatePreferences().getString(key);
      if (raw == null) {
        final prefs = await SharedPreferences.getInstance();
        if (prefs.containsKey(key)) return null;
      }
      return decodeOutageDevices(raw);
    } on Object {
      return null;
    }
  }

  /// Reads the list, hands it to [change] and writes what comes back, in
  /// one go (#258).
  Future<List<OutageDevice>> update(
    List<OutageDevice> Function(List<OutageDevice> current) change,
  ) async {
    var changed = const <OutageDevice>[];
    await const PrivatePreferences().updateString(key, (raw) {
      changed = change(decodeOutageDevices(raw));
      return encodeOutageDevices(changed);
    });
    _changes.add(null);
    return changed;
  }

  /// Writes [device] in place of the one with its id, or at the end. A
  /// battery changed while it was being edited stays changed.
  Future<void> put(OutageDevice device) => update(
    (current) => [
      for (final other in current)
        other.id == device.id
            ? device.withSwap(other.swappedAt, other.swaps)
            : other,
      if (!current.any((other) => other.id == device.id)) device,
    ],
  );

  Future<void> remove(String id) => update(
    (current) => [
      for (final other in current)
        if (other.id != id) other,
    ],
  );

  /// Another battery is in the device [id] since [at], and [swaps] of its
  /// spares have been used; null for none.
  Future<void> noteSwap(String id, DateTime? at, int swaps) => update(
    (current) => [
      for (final device in current)
        device.id == id ? device.withSwap(at?.toUtc(), swaps) : device,
    ],
  );

  /// The power is back: whatever is changed now was charged since.
  Future<void> forgetSwaps() async {
    final devices = await load();
    if (!devices.any((device) => device.swappedAt != null)) return;
    await update(
      (current) => [for (final device in current) device.withSwap(null, 0)],
    );
  }
}
