import '../../warnings/application/warning_region_key.dart';

/// The 21 Swedish counties (län), by the code of Statistics Sweden (SCB,
/// list for 2026).
///
/// Sweden's messages to the public name the county they are for, so this
/// is how a household there says which of them are its own (#531), as a
/// German one does with its district.
class SwedishCounty {
  const SwedishCounty(this.number, this.name);

  /// SCB's two digits.
  final String number;

  /// The Swedish name, the way the messages write it.
  final String name;

  /// What a profile and a warning are stored with. The country in front
  /// keeps it from being taken for a German key, which is digits only.
  String get key => '$_prefix$number';
}

const _prefix = 'SE-';

const swedishCounties = <SwedishCounty>[
  SwedishCounty('01', 'Stockholms län'),
  SwedishCounty('03', 'Uppsala län'),
  SwedishCounty('04', 'Södermanlands län'),
  SwedishCounty('05', 'Östergötlands län'),
  SwedishCounty('06', 'Jönköpings län'),
  SwedishCounty('07', 'Kronobergs län'),
  SwedishCounty('08', 'Kalmar län'),
  SwedishCounty('09', 'Gotlands län'),
  SwedishCounty('10', 'Blekinge län'),
  SwedishCounty('12', 'Skåne län'),
  SwedishCounty('13', 'Hallands län'),
  SwedishCounty('14', 'Västra Götalands län'),
  SwedishCounty('17', 'Värmlands län'),
  SwedishCounty('18', 'Örebro län'),
  SwedishCounty('19', 'Västmanlands län'),
  SwedishCounty('20', 'Dalarnas län'),
  SwedishCounty('21', 'Gävleborgs län'),
  SwedishCounty('22', 'Västernorrlands län'),
  SwedishCounty('23', 'Jämtlands län'),
  SwedishCounty('24', 'Västerbottens län'),
  SwedishCounty('25', 'Norrbottens län'),
];

/// The county stored as [key], or null where it names none.
SwedishCounty? swedishCountyByKey(String? key) {
  if (key == null || !key.startsWith(_prefix)) return null;
  for (final county in swedishCounties) {
    if (county.key == key) return county;
  }
  return null;
}

/// The region of a message for [areas], as its publisher words them.
///
/// Every county named, joined by commas. Null, which means "concerns
/// everyone", as soon as one of the areas names no county ("Sverige", or
/// something nobody has seen yet), or where there is none at all: a
/// message whose place cannot be told is shown rather than kept back.
/// A municipality is written with its county behind it ("Dorotea kommun
/// (Västerbottens län)"), so the name is looked for anywhere in the area.
String? swedishRegionKey(Iterable<String> areas) {
  final keys = <String>{};
  for (final area in areas) {
    final text = area.toLowerCase();
    final named = [
      for (final county in swedishCounties)
        if (text.contains(county.name.toLowerCase())) county.key,
    ];
    if (named.isEmpty) return null;
    keys.addAll(named);
  }
  return joinRegionKeys(keys);
}

/// Whether the region [regionKey] of a message includes [county].
bool swedishRegionIncludes(String regionKey, SwedishCounty county) =>
    regionKeysOf(regionKey).contains(county.key);
