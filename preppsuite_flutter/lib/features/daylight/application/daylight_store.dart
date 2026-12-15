import '../../../core/number_input.dart';
import '../../../core/private_preferences.dart';

/// The place the almanac is worked out for.
class DaylightPlace {
  const DaylightPlace({
    required this.latitude,
    required this.longitude,
    this.name,
  });

  final double latitude;
  final double longitude;

  /// What the user called it. Optional — coordinates are the fact, a name
  /// is a convenience.
  final String? name;
}

/// Remembers that place.
///
/// Kept rather than asked for each time, and this is the point: the
/// screen exists for the day the position lookup has nothing to talk to
/// either. A place set once on a good day still works on a bad one.
///
/// Kept sealed, like the other private settings (#342): it is usually
/// where the household lives, often from the position fix itself, and it
/// lay in the preferences file in the clear beside the encrypted
/// database. A value from before is read and sealed on the way.
class DaylightStore {
  const DaylightStore();

  static const _latitudeKey = 'daylightLatitude';
  static const _longitudeKey = 'daylightLongitude';
  static const _nameKey = 'daylightPlaceName';

  Future<DaylightPlace?> load() async {
    const store = PrivatePreferences();
    final latitude = await store.getDouble(_latitudeKey);
    final longitude = await store.getDouble(_longitudeKey);
    if (latitude == null ||
        longitude == null ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude.abs() > 90 ||
        longitude.abs() > 180) {
      return null;
    }
    return DaylightPlace(
      latitude: latitude,
      longitude: longitude,
      name: await store.getString(_nameKey),
    );
  }

  Future<void> save(DaylightPlace place) async {
    if (!place.latitude.isFinite ||
        !place.longitude.isFinite ||
        place.latitude.abs() > 90 ||
        place.longitude.abs() > 180) {
      throw ArgumentError('Invalid coordinates');
    }
    const store = PrivatePreferences();
    await store.setDouble(_latitudeKey, place.latitude);
    await store.setDouble(_longitudeKey, place.longitude);
    final name = place.name;
    if (name == null || name.isEmpty) {
      await store.remove(_nameKey);
    } else {
      await store.setString(_nameKey, name);
    }
  }
}

/// Reads "52.2689, 10.5268" — and the handful of other ways people write
/// the same thing.
///
/// Returns null rather than throwing: a half-typed coordinate is the
/// normal state of a text field, not an error.
DaylightPlace? parseCoordinates(String input, {String? name}) {
  // Comma as a separator and comma as a decimal point both occur, and on
  // a German keyboard the second is the likely one. A semicolon, a comma
  // followed by a space, or a space alone settles it outright; otherwise
  // the number of commas does. Two commas means one number carries a
  // decimal point, four halves means both do. The space was promised
  // here and not kept: "52,2689 10,5268" went down the comma count and
  // was refused.
  final cleaned = input.trim().replaceAll('°', '');
  final List<String> parts;
  if (cleaned.contains(';')) {
    parts = cleaned.split(';');
  } else if (cleaned.contains(RegExp(r',\s'))) {
    parts = cleaned.split(RegExp(r'\s*,\s+'));
  } else if (cleaned.contains(RegExp(r'\s'))) {
    parts = cleaned.split(RegExp(r'\s+'));
  } else if (cleaned.contains(',')) {
    final pieces = cleaned.split(',');
    parts = switch (pieces.length) {
      // "52.2689, 10.5268"
      2 => pieces,
      // "52,2689, 10.5268" — the first number's decimal point is a comma.
      3 => ['${pieces[0]}.${pieces[1]}', pieces[2]],
      // "52,2689, 10,5268" — the form a German keyboard produces.
      4 => ['${pieces[0]}.${pieces[1]}', '${pieces[2]}.${pieces[3]}'],
      _ => const [],
    };
  } else {
    parts = [cleaned];
  }

  if (parts.length != 2) return null;
  // Finite first, which `readFiniteNumber` sees to: `double.tryParse`
  // also reads "NaN" and "Infinity", and NaN is neither below -90 nor
  // above 90 -- it passed the range check, and [DaylightStore.save] then
  // refused it (#260). The app's one reading of a typed number (#323).
  final latitude = readFiniteNumber(parts[0]);
  final longitude = readFiniteNumber(parts[1]);
  if (latitude == null || longitude == null) return null;
  if (latitude < -90 || latitude > 90) return null;
  if (longitude < -180 || longitude > 180) return null;

  return DaylightPlace(
    latitude: latitude,
    longitude: longitude,
    name: name == null || name.trim().isEmpty ? null : name.trim(),
  );
}
