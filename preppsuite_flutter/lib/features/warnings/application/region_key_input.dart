/// What somebody typed into a region key field, read leniently (#433).
///
/// The fields took exactly five or twelve digits (and "Weitere Orte" only
/// five), while what a person finds when looking a key up is written in
/// other ways: the eight-digit Gemeindeschlüssel (`02000000`), or a key
/// with spaces in it the way the statistics offices print it
/// (`02 0 00 000`, `02 0 00 0000 000`). All of them name a district in
/// their first five digits, and the district is all the warnings ever go
/// by, so all of them are taken and reduced to it.
library;

import 'warning_region_filter.dart' show isGermanRegionKey;

/// Why a typed key cannot be stored.
enum RegionKeyProblem {
  /// Not 5, 8 or 12 digits once the separators are gone, or characters
  /// that belong in no key.
  shape,

  /// Letters: a place name, typed to search for one, and none of the
  /// suggestions picked.
  name,

  /// Five, eight or twelve digits, but no district begins with them: a
  /// postcode, typically (#349).
  noDistrict,
}

/// A typed key, read.
class RegionKeyReading {
  const RegionKeyReading._({this.district, this.problem});

  /// The five-digit district key, where the input names a district.
  final String? district;

  final RegionKeyProblem? problem;

  /// Nothing typed: "show me everything" where the field is optional.
  bool get isEmpty => district == null && problem == null;
}

/// Spaces of every width, dots, slashes, commas, underscores and every
/// kind of dash: what a key is printed or copied with.
final _separators = RegExp(r"[\s.,;:/_'’·\-‐‑‒–—―−]");

/// The lengths a German key has: Kreisschlüssel, amtlicher
/// Gemeindeschlüssel (AGS) and amtlicher Regionalschlüssel (ARS).
const regionKeyLengths = {5, 8, 12};

/// [input] without the characters a key is written with but does not
/// consist of.
String withoutKeySeparators(String input) => input.replaceAll(_separators, '');

/// Reads [input] as a Kreisschlüssel, Gemeindeschlüssel or
/// Regionalschlüssel and returns the district it names.
RegionKeyReading readRegionKey(String input) {
  final digits = withoutKeySeparators(input);
  if (digits.isEmpty) return const RegionKeyReading._();
  if (isPlaceNameInput(input)) {
    return const RegionKeyReading._(problem: RegionKeyProblem.name);
  }
  if (!RegExp(r'^\d+$').hasMatch(digits) ||
      !regionKeyLengths.contains(digits.length)) {
    return const RegionKeyReading._(problem: RegionKeyProblem.shape);
  }
  if (!isGermanRegionKey(digits)) {
    return const RegionKeyReading._(problem: RegionKeyProblem.noDistrict);
  }
  return RegionKeyReading._(district: digits.substring(0, 5));
}

/// Whether [input] holds a letter, which makes it a place to search for
/// rather than a key.
bool isPlaceNameInput(String input) => _letter.hasMatch(input);

final _letter = RegExp(r'\p{L}', unicode: true);

/// The district the first five digits of [input] would name, while it is
/// still being typed: so the name can appear under the field as soon as
/// there are five digits, and stay while the rest of a longer key is
/// typed. Null while there are fewer, or anything but digits.
String? districtKeyBeingTyped(String input) {
  final digits = withoutKeySeparators(input);
  if (digits.length < 5 || !RegExp(r'^\d+$').hasMatch(digits)) return null;
  return digits.substring(0, 5);
}
