import 'package:flutter/foundation.dart' show listEquals;

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/private_preferences.dart';
import 'warning_poll_status_store.dart';
import 'warning_region_filter.dart';

const _countryKey = 'warningCountryCode';
const _regionKey = 'warningRegionKey';
const _extraRegionsKey = 'warningExtraRegions';

/// Persists which regions this device follows, so the background worker can
/// read them.
///
/// The worker runs in its own isolate with no session, no Riverpod and no
/// household fetched from anywhere — preferences are the only thing both
/// sides can see. Written whenever the app knows the household; read once
/// per background poll.
///
/// Encrypted like the profile it copies: which district somebody watches
/// is where they live. The worker can read it because the device key is
/// what opens it, and the worker asks the platform for that key before it
/// touches anything (see `warning_background_worker.dart`).
class WarningRegionStore {
  const WarningRegionStore();

  Future<bool> isConfigured() =>
      const PrivatePreferences().containsKey(_countryKey);

  /// [isConfigured] as it stands now, whichever isolate changed it. True
  /// where that cannot be read: what hangs on a no is the stored warnings.
  Future<bool> isStillConfigured() async {
    try {
      await (await SharedPreferences.getInstance()).reload();
      return await isConfigured();
    } on Object {
      return true;
    }
  }

  /// Writes nothing when [filter] is what is stored already (#514). The
  /// poll calls this every quarter of an hour, and a value sealed again is
  /// a new value to whatever keeps it: on Windows, on Linux and in a
  /// carried folder each of the three meant writing the whole settings
  /// file and its copy to the disk.
  Future<void> save(WarningRegionFilter filter) async {
    if (await _holds(filter)) return;
    const store = PrivatePreferences();
    final region = filter.ownRegionKey;
    if ((await store.getString(_regionKey) ?? '') != (region ?? '')) {
      await const WarningPollStatusStore().forgetOwnDistrict();
    }
    await store.setString(_countryKey, filter.countryCode);

    if (region == null || region.isEmpty) {
      await store.remove(_regionKey);
    } else {
      await store.setString(_regionKey, region);
    }

    await store.setStringList(_extraRegionsKey, _encoded(filter));
  }

  static List<String> _encoded(WarningRegionFilter filter) => [
    for (final extra in filter.extraRegions) extra.encode(),
  ];

  /// Whether exactly [filter] is stored. As written, not by the filter's
  /// own `==`: that leaves out what a place is called, and a renamed one
  /// has to reach the store too. A value that cannot be opened is not
  /// [filter], and is written anew.
  Future<bool> _holds(WarningRegionFilter filter) async {
    const store = PrivatePreferences();
    return await store.getString(_countryKey) == filter.countryCode &&
        (await store.getString(_regionKey) ?? '') ==
            (filter.ownRegionKey ?? '') &&
        listEquals(
          await store.getStringList(_extraRegionsKey),
          _encoded(filter),
        );
  }

  /// The stored filter, or null if the app has never known a household.
  ///
  /// Null rather than a default: polling a country nobody asked about
  /// would mean traffic against a public API for warnings no one will
  /// read.
  Future<WarningRegionFilter?> load() async {
    const store = PrivatePreferences();
    final country = await store.getString(_countryKey);
    if (country == null || country.isEmpty) return null;

    return WarningRegionFilter(
      countryCode: country,
      ownRegionKey: await store.getString(_regionKey),
      extraRegions: [
        for (final encoded
            in await store.getStringList(_extraRegionsKey) ?? const [])
          ?WarningRegion.decode(encoded),
      ],
    );
  }

  Future<void> clear() async {
    const store = PrivatePreferences();
    await store.remove(_countryKey);
    await store.remove(_regionKey);
    await store.remove(_extraRegionsKey);
  }
}
