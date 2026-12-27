/// Where this device keeps the times behind its settings.
///
/// One preference holding the last set that went out, each value with
/// the moment this device last saw it change. It is both halves of the
/// job at once: the comparison base for the next publish, and the
/// stamps that travel with it.
library;

import 'dart:convert';
import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/private_preferences.dart';
import '../../../core/settings_arrival.dart';
import '../../warnings/application/air_quality_store.dart';
import '../../warnings/application/fire_danger_store.dart';
import '../../warnings/application/pegel_store.dart';
import '../../warnings/application/radiation_store.dart';

import 'carried_settings.dart';
import 'settings_sync.dart';

class SettingsSyncStore {
  const SettingsSyncStore();

  static const _key = 'carriedSettingStampsV1';

  Future<Map<String, StampedSetting>> load([
    SharedPreferences? preferences,
  ]) async {
    final raw = await const PrivatePreferences().getString(
      _key,
      preferences: preferences,
    );
    if (raw == null) return {};
    try {
      return _shareable(decodeStampedSettings(jsonDecode(raw)));
    } on FormatException {
      // Unreadable is the same as absent: the next publish rebuilds it
      // from the floor, which costs one round of ties and nothing else.
      return {};
    }
  }

  Future<void> save(
    Map<String, StampedSetting> settings, [
    SharedPreferences? preferences,
  ]) async {
    final shareable = _shareable(settings);
    // Nothing is written that did not change (#317). Every folder run
    // saved this, every two minutes, sealed under a new nonce and so never
    // the same; on Linux and Windows the plugin rewrites the whole
    // preferences file in place for that, and a power cut in that moment
    // left it cut short -- the profile, the folder key, the device id.
    // Compared with what is stored as it stands, not as [load] filters
    // it: a baseline an older version left with a setting that no longer
    // travels -- the crisis plan, in the clear -- must still be rewritten
    // without it.
    try {
      final raw = await const PrivatePreferences().getString(
        _key,
        preferences: preferences,
      );
      if (raw != null &&
          _sameStamps(decodeStampedSettings(jsonDecode(raw)), shareable)) {
        return;
      }
    } on Object {
      // Not readable: written anew, as before.
    }
    // This baseline includes decrypted private values, not just stamps.
    // Keeping it beside their encrypted originals in clear would undo them.
    await const PrivatePreferences().setString(
      _key,
      jsonEncode(encodeStampedSettings(shareable)),
      preferences: preferences,
    );
  }

  static bool _sameStamps(
    Map<String, StampedSetting> a,
    Map<String, StampedSetting> b,
  ) {
    if (a.length != b.length) return false;
    final left = encodeStampedSettings(a);
    final right = encodeStampedSettings(b);
    for (final entry in left.entries) {
      if (!right.containsKey(entry.key) ||
          jsonEncode(entry.value) != jsonEncode(right[entry.key])) {
        return false;
      }
    }
    return true;
  }
}

/// Forgets the household's settings on this device, for a household that
/// is deleted (#247): every one that is kept in step or stays on the
/// device, and the comparison base of the exchange with them.
///
/// Deleting the household used to leave all of them behind -- the crisis
/// plan, the meeting points, who is told the household is alive, where it
/// lives -- and a household set up afterwards on the same device found
/// them waiting. The base has to go as well: kept, it still held the old
/// household's values, and the first exchange in another household would
/// have read every one of them as deleted here and sent that on, clearing
/// the new household's settings on its other devices.
///
/// The measuring stations are carried, what was last read at them is not:
/// it stayed behind, with the name of the gauge (#535). Each store drops
/// the two together.
Future<void> forgetHouseholdSettings() => _serialized(() async {
  final prefs = await SharedPreferences.getInstance();
  await forgetCarriedSettings(prefs);
  await const PrivatePreferences().remove(SettingsSyncStore._key);
  await const PegelStore().clearStation();
  await const RadiationStore().clearStation();
  await const AirQualityStore().clearStation();
  await const FireDangerStore().clearStation();
  announceSettingsArrival();
});

/// Puts every setting this device keeps in step below the household it
/// is merging into (#313): the values stay, each stamped
/// [settingsBroughtAlong], and the comparison base keeps nothing else.
///
/// Until then a device that moved in kept its stamps from the household
/// it left. A plan changed there last week was newer than the one the
/// other household had set up a month ago, and the first exchange put
/// it on every device of that household -- the energy plan, who is told
/// the household is alive, a running blackout clock. The household moved
/// into is the one whose settings stand; what the device brings fills
/// what that household has never set, and a deletion there wins over
/// it. Deletions of the old household are not carried over at all: the
/// base keeps only what is held now.
Future<void> yieldHouseholdSettings() => _serialized(() async {
  final prefs = await SharedPreferences.getInstance();
  final current = await _current(prefs);
  await const SettingsSyncStore().save({
    for (final entry in current.values.entries)
      entry.key: (value: entry.value, at: settingsBroughtAlong),
  }, prefs);
});

/// The stamps behind this device's settings as they stand, for a move
/// that may have to be taken back (#352). See [restoreHouseholdSettings].
Future<Map<String, StampedSetting>> householdSettingStamps() =>
    _serialized(() async {
      final prefs = await SharedPreferences.getInstance();
      return const SettingsSyncStore().load(prefs);
    });

/// Puts back the stamps [householdSettingStamps] read before a merge
/// that did not happen after all (#352).
///
/// [yieldHouseholdSettings] put every setting below the household
/// merged into. Left so after a handover that never arrived, this
/// device's own plan, contacts and clock would lose to every value its
/// own household holds elsewhere, set however long ago. The values
/// themselves never moved; only their stamps go back.
Future<void> restoreHouseholdSettings(Map<String, StampedSetting> stamps) =>
    _serialized(() async {
      final prefs = await SharedPreferences.getInstance();
      await const SettingsSyncStore().save(stamps, prefs);
    });

Map<String, StampedSetting> _shareable(Map<String, StampedSetting> values) => {
  for (final entry in values.entries)
    if (carriedSettings[entry.key]?.when == CarriedWhen.always &&
        (entry.value.value == null ||
            validCarriedSettingValue(entry.key, entry.value.value)))
      entry.key: (
        value: normalizedCarriedSettingValue(entry.key, entry.value.value),
        at: entry.value.at,
      ),
};

/// [settings] as a folder in the clear may hold them (#498): without the
/// ones that say exactly where somebody is.
///
/// Left out altogether, a removed one too, which would otherwise travel as
/// a deletion. The merge only looks at what is there, so a device reading
/// the file keeps what it holds.
Map<String, StampedSetting> withoutExactPlaces(
  Map<String, StampedSetting> settings,
) => {
  for (final entry in settings.entries)
    if (!exactPlaceSettings.contains(entry.key)) entry.key: entry.value,
};

Future<void>? _pending;

// Publish and receive share one order, including separate service instances.
Future<T> _serialized<T>(Future<T> Function() action) {
  final previous = _pending;
  final result = previous == null
      ? Future<T>.sync(action)
      : previous.then((_) => action());
  final queued = result.then<void>(
    (_) {},
    onError: (Object _, StackTrace _) {},
  );
  _pending = queued;
  return result.whenComplete(() {
    // Do not retain an idle operation's zone or callbacks forever.
    if (identical(_pending, queued)) _pending = null;
  });
}

typedef _SettingsRead = ({
  Map<String, Object> values,
  Map<String, Object?> stored,
});

Map<String, Object?> _stored(SharedPreferences prefs) => {
  for (final entry in carriedSettings.entries)
    if (entry.value.when == CarriedWhen.always)
      entry.key: switch (prefs.get(entry.key)) {
        final List value => [...value],
        final value => value,
      },
};

Future<_SettingsRead> _current(SharedPreferences prefs) async {
  // A private read can migrate a value. Retry that benign change too;
  // never pair an old plaintext value with a newer raw comparison token.
  for (var attempt = 0; attempt < 3; attempt++) {
    final before = _stored(prefs);
    final values = await readCarriedSettings(
      preferences: prefs,
      when: CarriedWhen.always,
    );
    final after = _stored(prefs);
    if (before.keys.every((key) => _sameStored(before[key], after[key]))) {
      return (values: values, stored: after);
    }
  }
  throw StateError('Settings changed during read');
}

bool _sameStored(Object? a, Object? b) {
  if (a is List && b is List) {
    return a.length == b.length &&
        List.generate(
          a.length,
          (i) => _sameStored(a[i], b[i]),
        ).every((same) => same);
  }
  if (a is double && b is double && a.isNaN && b.isNaN) return true;
  return a == b;
}

Map<String, StampedSetting> _localSettings(
  Map<String, Object> current,
  Map<String, StampedSetting> previous,
  DateTime now,
) => stampSettings(
  current: current,
  previous: previous.isNotEmpty
      ? previous
      : {
          for (final entry in current.entries)
            entry.key: (value: entry.value, at: settingsEpoch),
        },
  now: now.toUtc(),
);

/// The household's settings, stamped and ready to travel.
///
/// Only the ones marked [CarriedWhen.always]: the rest are how *this*
/// device is set up and go over once, at setup, through
/// [CarriedHousehold].
///
/// Writes the new stamps back before returning them, so the next publish
/// compares against what actually went out.
Future<Map<String, StampedSetting>> readSyncedSettings({
  SharedPreferences? preferences,
  SettingsSyncStore store = const SettingsSyncStore(),
  DateTime? now,
}) async {
  try {
    return await _serialized(
      () => _readSyncedSettings(preferences, store, now),
    );
  } on Object {
    // A preferences store that cannot be reached is not a reason to
    // fail a household sync. The rows are the payload; the settings
    // ride along, and riding along is all they do. Same rule as
    // `applyCarriedSettings`: a handover must not fail over a setting.
    return const {};
  }
}

Future<Map<String, StampedSetting>> _readSyncedSettings(
  SharedPreferences? preferences,
  SettingsSyncStore store,
  DateTime? now,
) async {
  final prefs = preferences ?? await SharedPreferences.getInstance();
  final previous = await store.load(prefs);
  final current = await _current(prefs);
  final stamped = _localSettings(
    current.values,
    previous,
    now ?? DateTime.now(),
  );
  await store.save(stamped, prefs);
  return stamped;
}

/// Takes what another device sent and answers how many settings changed
/// here because of it.
///
/// Nothing is written that did not move — a merge that agreed with this
/// device touches no preference, and the screens watching them do not
/// rebuild for an answer that was already theirs.
Future<int> applySyncedSettings(
  Map<String, StampedSetting> incoming, {
  SharedPreferences? preferences,
  SettingsSyncStore store = const SettingsSyncStore(),
  DateTime? now,
}) async {
  if (incoming.isEmpty) return 0;
  try {
    return await _serialized(
      () => _applySyncedSettings(incoming, preferences, store, now),
    );
  } on Object {
    return 0;
  }
}

Future<int> _applySyncedSettings(
  Map<String, StampedSetting> incoming,
  SharedPreferences? preferences,
  SettingsSyncStore store,
  DateTime? now,
) async {
  final prefs = preferences ?? await SharedPreferences.getInstance();

  // Only what this device is willing to keep in step. An incoming key
  // that is setup-only here -- or unknown, because the other side is a
  // newer version -- is dropped rather than written.
  final offered = _shareable(incoming);
  if (offered.isEmpty) return 0;

  final previous = await store.load(prefs);
  final current = await _current(prefs);
  final local = _localSettings(current.values, previous, now ?? DateTime.now());
  final merged = mergeSettings(local: local, incoming: offered);
  final changed = changedBy(current: current.values, merged: merged);

  var applied = 0;
  for (final entry in changed.entries) {
    if (await applySyncedSettingIfUnchanged(
      entry.key,
      entry.value,
      expectedStored: current.stored[entry.key],
      preferences: prefs,
    )) {
      applied++;
    } else {
      // A newer local edit or a failed write is not an acknowledged
      // remote value. The next publish must still see that local change.
      if (local[entry.key] case final held?) {
        merged[entry.key] = held;
      } else {
        merged.remove(entry.key);
      }
    }
  }
  await store.save(merged, prefs);
  if (applied > 0) announceSettingsArrival();
  return applied;
}
