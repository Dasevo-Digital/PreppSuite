import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/private_preferences.dart';
import 'geo_bounds.dart';
import 'shelter_classification.dart';

/// What one shelter directory answered for a box, and when.
class DirectoryAnswer {
  const DirectoryAnswer(this.shelters, {this.savedAt});

  final List<ClassifiedShelter> shelters;

  /// When a kept answer came in; null for one from the running search.
  final DateTime? savedAt;
}

/// A last-known answer from the public shelter directories, each kept for
/// itself (#493).
///
/// Overpass is deliberately rate-limited and WWBOTA is a volunteer service.
/// A temporary refusal must not turn a previously useful, explicitly dated
/// list into an empty map. The cache stays on this device and is only used for
/// the same search area; it never changes a shelter's confidence.
class ShelterCacheEntry {
  const ShelterCacheEntry({this.wwbota, this.overpass});

  /// Null where nothing not older than [ShelterCache.maxAge] is kept.
  final DirectoryAnswer? wwbota;
  final DirectoryAnswer? overpass;
}

class ShelterCache {
  const ShelterCache();

  /// Every cached area, in one value kept sealed like the other private
  /// settings (#342).
  ///
  /// Until then each area was a key of its own -- the box to five
  /// decimals behind `shelterCache.v2.` -- with the answer beside it in
  /// the clear: the preferences file said to a metre where somebody had
  /// looked for shelter, usually around home. A key cannot be sealed, so
  /// the areas moved inside the value. What the old keys hold is taken in
  /// the first time the cache is used, and the keys go.
  ///
  /// An area holds one answer per directory under `directories` since
  /// #493. Before, it held one list of both, which is split when it is
  /// read; `savedAt` beside them is the newest and what [_pruned] goes by.
  static const _key = 'shelterCache.v3';

  static const _wwbota = 'wwbota';
  static const _overpass = 'overpass';

  /// The last form kept in the clear, `v2` since bus stops stopped
  /// counting as shelters (#338).
  static const _plainPrefix = 'shelterCache.v2.';

  /// What `v1` held still names bus stops as bunkers, so it goes rather
  /// than being shown for another week.
  static const _retiredPrefix = 'shelterCache.v1.';

  /// A week is long enough to bridge a public-service outage, while the UI
  /// always says when this answer was last confirmed.
  static const maxAge = Duration(days: 7);

  /// How many search areas are kept at most, the newest. They are read and
  /// written as one value, the whole of it on every change; until #255
  /// nothing ever removed one, so every square kilometre and radius ever
  /// searched stayed for good.
  static const maxAreas = 10;

  Future<ShelterCacheEntry?> load(GeoBoundingBox bounds) async {
    final json = (await _areas())[_keyFor(bounds)];
    if (json is! Map<String, Object?>) return null;
    final directories = _directoriesOf(json);
    final wwbota = _answerFrom(directories[_wwbota]);
    final overpass = _answerFrom(directories[_overpass]);
    if (wwbota == null && overpass == null) return null;
    return ShelterCacheEntry(wwbota: wwbota, overpass: overpass);
  }

  /// Keeps what a directory answered now. One left out did not answer, and
  /// what is kept from it stays with its own date.
  Future<void> save(
    GeoBoundingBox bounds, {
    List<ClassifiedShelter>? wwbota,
    List<ClassifiedShelter>? overpass,
  }) async {
    if (wwbota == null && overpass == null) return;
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    Map<String, Object?> answer(List<ClassifiedShelter> shelters) => {
      'savedAt': now,
      'shelters': shelters.map(_shelterToJson).toList(growable: false),
    };
    await _update((areas) {
      final kept = areas[_keyFor(bounds)];
      return _pruned({
        ...areas,
        _keyFor(bounds): {
          'savedAt': now,
          'directories': {
            if (kept is Map<String, Object?>) ..._directoriesOf(kept),
            _wwbota: ?(wwbota == null ? null : answer(wwbota)),
            _overpass: ?(overpass == null ? null : answer(overpass)),
          },
        },
      });
    });
  }

  /// The answers in an area, those from before #493 split by the prefix of
  /// their ids. A directory without an entry in the old list may have been
  /// the one that failed, so it is unknown and not "none here".
  static Map<String, Object?> _directoriesOf(Map<String, Object?> area) {
    final directories = area['directories'];
    if (directories is Map<String, Object?>) return directories;
    final shelters = area['shelters'];
    if (shelters is! List) return const {};
    List<Object?> from(String prefix) => [
      for (final shelter in shelters)
        if (shelter is Map && '${shelter['id']}'.startsWith(prefix)) shelter,
    ];
    return {
      for (final (name, found) in [
        (_wwbota, from('wwbota:')),
        (_overpass, from('osm:')),
      ])
        if (found.isNotEmpty)
          name: {'savedAt': area['savedAt'], 'shelters': found},
    };
  }

  static DirectoryAnswer? _answerFrom(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final savedAt = _savedAt(json);
    final shelters = json['shelters'];
    if (savedAt == null || shelters is! List) return null;
    if (DateTime.now().toUtc().difference(savedAt) > maxAge) return null;
    return DirectoryAnswer([
      for (final value in shelters)
        if (value is Map<String, Object?>) ?_shelterFromJson(value),
    ], savedAt: savedAt);
  }

  /// Every cached area, for a household that is deleted (#255): they say,
  /// to a square kilometre, where somebody searched.
  Future<void> clear() async {
    await const PrivatePreferences().remove(_key);
    await _dropPlainKeys(await SharedPreferences.getInstance());
  }

  /// The areas, read without writing -- unless keys from before #342 are
  /// still there to be taken in.
  Future<Map<String, Object?>> _areas() async {
    final prefs = await SharedPreferences.getInstance();
    if (_plainKeys(prefs).isNotEmpty) return _update(_pruned);
    return _decode(await const PrivatePreferences().getString(_key));
  }

  /// Reads the areas, hands them to [change] and writes what comes back,
  /// in one go and in the value's own turn. Areas still kept in the clear
  /// are taken in first, and their keys go once the sealed value holds
  /// them.
  Future<Map<String, Object?>> _update(
    Map<String, Object?> Function(Map<String, Object?> areas) change,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    var changed = const <String, Object?>{};
    await const PrivatePreferences().updateString(_key, (raw) {
      final areas = _decode(raw);
      for (final key in _plainKeys(prefs)) {
        if (!key.startsWith(_plainPrefix)) continue;
        final value = _plainArea(prefs.get(key));
        if (value != null) {
          areas.putIfAbsent(key.substring(_plainPrefix.length), () => value);
        }
      }
      changed = change(areas);
      return changed.isEmpty ? null : jsonEncode(changed);
    });
    await _dropPlainKeys(prefs);
    return changed;
  }

  static List<String> _plainKeys(SharedPreferences prefs) => [
    for (final key in prefs.getKeys())
      if (key.startsWith(_plainPrefix) || key.startsWith(_retiredPrefix)) key,
  ];

  static Future<void> _dropPlainKeys(SharedPreferences prefs) async {
    for (final key in _plainKeys(prefs)) {
      await prefs.remove(key);
    }
  }

  static Map<String, Object?> _decode(String? raw) {
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, Object?> ? {...decoded} : {};
    } on FormatException {
      return {};
    }
  }

  static Map<String, Object?>? _plainArea(Object? raw) {
    if (raw is! String) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, Object?> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  /// Without what has run out, and without all but the [maxAreas] newest.
  static Map<String, Object?> _pruned(Map<String, Object?> areas) {
    final now = DateTime.now().toUtc();
    final kept = <({String key, DateTime savedAt})>[];
    for (final MapEntry(:key, :value) in areas.entries) {
      final savedAt = value is Map ? _savedAt(value) : null;
      if (savedAt != null && now.difference(savedAt) <= maxAge) {
        kept.add((key: key, savedAt: savedAt));
      }
    }
    kept.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return {for (final area in kept.take(maxAreas)) area.key: areas[area.key]};
  }

  static DateTime? _savedAt(Map<dynamic, dynamic> json) {
    final savedAt = json['savedAt'];
    if (savedAt is! int) return null;
    return DateTime.fromMillisecondsSinceEpoch(savedAt, isUtc: true);
  }

  /// Five decimals are approximately a metre. This is deliberate: the map
  /// searches a bounding box, so a nearby search should reuse the matching
  /// answer rather than potentially show shelters from a different radius.
  static String _keyFor(GeoBoundingBox bounds) => [
    bounds.south,
    bounds.west,
    bounds.north,
    bounds.east,
  ].map((value) => value.toStringAsFixed(5)).join(':');

  static Map<String, Object?> _shelterToJson(ClassifiedShelter shelter) => {
    'id': shelter.id,
    'name': shelter.name,
    'lat': shelter.lat,
    'lon': shelter.lon,
    'confidence': shelter.confidence.name,
    'source': shelter.sourceLabel,
    'subtitle': shelter.subtitle,
  };

  static ClassifiedShelter? _shelterFromJson(Map<String, Object?> json) {
    final id = json['id'];
    final name = json['name'];
    final lat = json['lat'];
    final lon = json['lon'];
    final confidence = json['confidence'];
    final source = json['source'];
    if (id is! String ||
        name is! String ||
        lat is! num ||
        lon is! num ||
        confidence is! String ||
        source is! String) {
      return null;
    }
    ShelterConfidence? value;
    for (final candidate in ShelterConfidence.values) {
      if (candidate.name == confidence) {
        value = candidate;
        break;
      }
    }
    if (value == null) return null;
    return ClassifiedShelter(
      id: id,
      name: name,
      lat: lat.toDouble(),
      lon: lon.toDouble(),
      confidence: value,
      sourceLabel: source,
      subtitle: json['subtitle'] as String?,
    );
  }
}
