import 'dart:convert';

import '../../../core/private_preferences.dart';
import 'weather_outlook.dart';

/// The last outlook per area, for the hour without a network, and which
/// area was chosen where there are several.
///
/// Sealed like the region it follows from, and on this device only: every
/// device can ask for itself, and a text handed on would arrive older than
/// the one that is there.
class WeatherOutlookStore {
  const WeatherOutlookStore();

  static const _key = 'weatherOutlook.v1';

  Future<({String? chosen, Map<String, WeatherOutlook> outlooks})>
  load() async {
    final json = _decode(await const PrivatePreferences().getString(_key));
    final chosen = json['chosen'];
    return (
      chosen: chosen is String ? chosen : null,
      outlooks: {
        for (final entry in _outlooks(json).entries)
          entry.key: ?WeatherOutlook.fromJson(entry.value),
      },
    );
  }

  /// Keeps [outlook], and of the others only those for [areas]: a
  /// household that has moved does not keep the old state's.
  Future<void> save(
    WeatherOutlook outlook, {
    required Iterable<String> areas,
  }) => _update((json) {
    final outlooks = _outlooks(json);
    json['outlooks'] = {
      for (final area in areas) area: ?outlooks[area],
      outlook.area: outlook.toJson(),
    };
  });

  Future<void> choose(String area) => _update((json) => json['chosen'] = area);

  Future<void> clear() => const PrivatePreferences().remove(_key);

  Future<void> _update(void Function(Map<String, Object?> json) change) =>
      const PrivatePreferences().updateString(_key, (raw) {
        final json = _decode(raw);
        change(json);
        return jsonEncode(json);
      });

  static Map<String, Object?> _outlooks(Map<String, Object?> json) {
    final outlooks = json['outlooks'];
    return outlooks is Map<String, Object?> ? outlooks : const {};
  }

  static Map<String, Object?> _decode(String? raw) {
    if (raw == null) return {};
    try {
      final json = jsonDecode(raw);
      return json is Map<String, Object?> ? {...json} : {};
    } on FormatException {
      return {};
    }
  }
}
