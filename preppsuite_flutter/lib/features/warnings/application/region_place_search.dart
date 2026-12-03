/// Finding a region key by the name of a place (#433).
///
/// Nobody knows their district key by heart, and the place a person
/// thinks of is often not a district: Hamburg-Harburg is a Bezirk of
/// Hamburg and has no key of its own, while the Kreis Harburg in
/// Niedersachsen, which does, is somewhere else. The DWD's warncell table
/// that the app ships names some eleven thousand places with the district
/// each lies in, so a typed name can be offered as the key it leads to,
/// with the district and the state beside it to tell the two Harburgs
/// apart.
library;

import '../../household/application/german_states.dart';
import 'dwd_areas.dart';

/// A place that can be picked for a region key field.
class RegionPlace {
  const RegionPlace({
    required this.name,
    required this.districtKey,
    required this.districtName,
    this.state,
  });

  /// As the DWD's table writes it: "Hamburg-Harburg", "Kreis Harburg".
  final String name;

  /// The five-digit key picking it fills in.
  final String districtKey;

  /// The district's own name, e.g. "Stadt Hamburg".
  final String districtName;

  /// Two-letter state code.
  final String? state;

  /// Whether the place is the district itself rather than a part of it.
  bool get isDistrict => name == districtName;

  /// Where the place leads, to show beside its name: the state for a
  /// district ("Niedersachsen"), the district and its state for a town
  /// in one ("Kreis Donau-Ries · Bayern"), and for a city-state only the
  /// city, which is its state ("Hamburg").
  String get area {
    final stateName = state == null
        ? null
        : germanStateByBbkCode(state!)?.nameDe;
    if (stateName == null) return districtName;
    if (isDistrict || _isCityState(stateName)) return stateName;
    return '$districtName · $stateName';
  }

  /// "Stadt Hamburg" in Hamburg, "Stadt Berlin" in Berlin, "Stadt Bremen"
  /// in Bremen: a district that is its state, where naming both would
  /// say the same word twice.
  bool _isCityState(String stateName) =>
      DwdAreas.areaNameCore(districtName) == stateName.toLowerCase();
}

/// The key a city-state's Bezirk or Ortsteil leads to, which the DWD's
/// table leaves without one.
///
/// Hamburg and Berlin are each a single district, so every Bezirk of
/// Hamburg ("Hamburg-Harburg") and every Ortsteil of Berlin ("Berl. -
/// Adlershof") is in 02000 or 11000. Bremen has two, the city of Bremen
/// and Bremerhaven, and a row is placed only where its name says which.
/// Anything else without a key -- the Alster, lakes, mountains, coasts,
/// sea areas, regions spanning districts, the parts of other cities -- is
/// not offered: there is no district to lead to, or none that the name
/// settles.
String? cityStateDistrictKey(String name, String? state) => switch (state) {
  'HH' when name.startsWith('Hamburg-') => '02000',
  'BE' when name.startsWith(_berlinPrefix) => '11000',
  'HB' when name.contains('Bremerhaven') => '04012',
  'HB' when name == 'Stadt Bremen' || name.startsWith('Stadt Bremen-') =>
    '04011',
  _ => null,
};

/// How the DWD's table names Berlin's Ortsteile.
const _berlinPrefix = 'Berl. - ';

/// [text] in lower case with umlauts written out and other accents
/// dropped: "Göggingen" and "Goeggingen" are the same word, and so are
/// "Straße" and "Strasse".
String foldPlaceName(String text) {
  final buffer = StringBuffer();
  for (final rune in text.toLowerCase().runes) {
    // A decomposed umlaut: the vowel is already written, the two dots
    // become the e.
    if (rune == 0x0308) {
      buffer.write('e');
      continue;
    }
    // Any other combining accent.
    if (rune >= 0x0300 && rune <= 0x036f) continue;
    final char = String.fromCharCode(rune);
    buffer.write(_folded[char] ?? char);
  }
  return buffer.toString();
}

const _folded = {
  'ä': 'ae',
  'ö': 'oe',
  'ü': 'ue',
  'ß': 'ss',
  'ẞ': 'ss',
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'å': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ç': 'c',
  'ñ': 'n',
};

/// A folded word with its written-out umlauts taken back to one letter.
///
/// A keyboard without umlauts types "Munchen", and some names that look
/// like it have none ("Raesfeld" is spelt so). Matching on this as well
/// finds those, ranked behind the exact spellings.
String _collapsed(String folded) =>
    folded.replaceAll('ae', 'a').replaceAll('oe', 'o').replaceAll('ue', 'u');

final _wordBreak = RegExp('[^a-z0-9]+');

List<String> _words(String folded) =>
    folded.split(_wordBreak).where((word) => word.isNotEmpty).toList();

class _Entry {
  _Entry(this.place, this.words, this.core);

  final RegionPlace place;

  /// The words of the name, folded, and the same collapsed.
  final List<String> words;

  /// The name without its administrative prefix ("Kreis", "Stadt",
  /// "Berl. -"), folded: what a match at the start of counts for.
  final List<String> core;

  late final List<String> collapsedWords = [
    for (final word in words) _collapsed(word),
  ];
  late final List<String> collapsedCore = [
    for (final word in core) _collapsed(word),
  ];
}

/// The table's places, searchable by name.
class RegionPlaceSearch {
  RegionPlaceSearch._(this._entries);

  /// Built once per table: the table is loaded once, and folding eleven
  /// thousand names on every keystroke would be wasted work.
  static RegionPlaceSearch of(DwdAreas areas) =>
      _built[areas] ??= RegionPlaceSearch._(_index(areas));

  static final _built = Expando<RegionPlaceSearch>();

  final List<_Entry> _entries;

  /// How many suggestions a field shows.
  static const defaultLimit = 6;

  static List<_Entry> _index(DwdAreas areas) {
    final entries = <_Entry>[];
    final seen = <String, int>{};
    for (final row in areas.rows) {
      final key = row.district ?? cityStateDistrictKey(row.name, row.state);
      if (key == null) continue;
      final district = areas.describeDistrict(key);
      if (district == null) continue;

      final place = RegionPlace(
        name: row.name,
        districtKey: key,
        districtName: district.name,
        state: row.state ?? district.state,
      );
      final berlin = row.name.startsWith(_berlinPrefix);
      final core = _words(
        foldPlaceName(
          berlin
              ? row.name.substring(_berlinPrefix.length)
              : DwdAreas.areaNameCore(row.name),
        ),
      );
      final words = [
        ..._words(foldPlaceName(row.name)),
        // "Berlin-Adlershof" finds "Berl. - Adlershof".
        if (berlin) 'berlin',
      ];
      if (core.isEmpty || words.isEmpty) continue;

      // "Berlin" and "Stadt Berlin", "Stadt Bremen" twice: one place,
      // and the district's own name where it is one of them.
      final identity = '${core.join(' ')}|$key';
      final earlier = seen[identity];
      if (earlier != null) {
        if (place.isDistrict && !entries[earlier].place.isDistrict) {
          entries[earlier] = _Entry(place, words, core);
        }
        continue;
      }
      seen[identity] = entries.length;
      entries.add(_Entry(place, words, core));
    }
    return entries;
  }

  /// The places whose name has a word beginning with each word of
  /// [query], best first: the name itself, then names that begin with it,
  /// then names that only contain it; exact spellings before ones that
  /// only match with umlauts taken back to one letter. Case, umlauts and
  /// accents do not matter.
  List<RegionPlace> search(String query, {int limit = defaultLimit}) {
    final typed = _words(foldPlaceName(query));
    if (typed.join().length < 2) return const [];
    final typedCollapsed = [for (final word in typed) _collapsed(word)];

    final ranked = <(int, _Entry)>[];
    for (final entry in _entries) {
      final exact = _rank(typed, entry.words, entry.core);
      if (exact != null) {
        ranked.add((exact, entry));
        continue;
      }
      final loose = _rank(
        typedCollapsed,
        entry.collapsedWords,
        entry.collapsedCore,
      );
      if (loose != null) ranked.add((loose + 3, entry));
    }

    ranked.sort((a, b) {
      final byRank = a.$1.compareTo(b.$1);
      if (byRank != 0) return byRank;
      final first = a.$2.place;
      final second = b.$2.place;
      if (first.isDistrict != second.isDistrict) {
        return first.isDistrict ? -1 : 1;
      }
      final byLength = first.name.length.compareTo(second.name.length);
      if (byLength != 0) return byLength;
      return first.name.compareTo(second.name);
    });
    return [for (final (_, entry) in ranked.take(limit)) entry.place];
  }

  /// 0 where [typed] is the whole name, 1 where the name begins with it,
  /// 2 where every typed word begins some word of the name, null where
  /// one does not.
  static int? _rank(
    List<String> typed,
    List<String> words,
    List<String> core,
  ) {
    for (final word in typed) {
      if (!words.any((candidate) => candidate.startsWith(word))) return null;
    }
    final joined = typed.join(' ');
    if (core.join(' ') == joined || words.join(' ') == joined) return 0;
    if (core.first.startsWith(typed.first)) return 1;
    return 2;
  }
}
