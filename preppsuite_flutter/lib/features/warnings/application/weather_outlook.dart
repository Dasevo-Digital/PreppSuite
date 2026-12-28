import 'dart:convert';

import '../../household/application/german_states.dart';
import 'warning_region_filter.dart';

/// One of the seventeen areas the DWD writes its outlook for.
///
/// A state each, except Bayern: two texts, and no file says where one ends
/// and the other begins, so both are offered.
class OutlookArea {
  const OutlookArea(this.file, this.name, this.stateCode);

  /// The area as the file name spells it.
  final String file;

  final String name;

  /// The state's two letters, as [GermanState.bbkCode].
  final String stateCode;
}

const outlookAreas = <OutlookArea>[
  OutlookArea('Schleswig-Holstein', 'Schleswig-Holstein', 'SH'),
  OutlookArea('Hamburg', 'Hamburg', 'HH'),
  OutlookArea('Niedersachsen', 'Niedersachsen', 'NI'),
  OutlookArea('Bremen', 'Bremen', 'HB'),
  OutlookArea('Nordrhein-Westfalen', 'Nordrhein-Westfalen', 'NW'),
  OutlookArea('Hessen', 'Hessen', 'HE'),
  OutlookArea('Rheinland-Pfalz', 'Rheinland-Pfalz', 'RP'),
  OutlookArea('Baden-Wuerttemberg', 'Baden-Württemberg', 'BW'),
  OutlookArea('Nordbayern', 'Nordbayern', 'BY'),
  OutlookArea('Suedbayern', 'Südbayern', 'BY'),
  OutlookArea('Saarland', 'Saarland', 'SL'),
  OutlookArea('Berlin', 'Berlin', 'BE'),
  OutlookArea('Brandenburg', 'Brandenburg', 'BB'),
  OutlookArea('Mecklenburg-Vorpommern', 'Mecklenburg-Vorpommern', 'MV'),
  OutlookArea('Sachsen', 'Sachsen', 'SN'),
  OutlookArea('Sachsen-Anhalt', 'Sachsen-Anhalt', 'ST'),
  OutlookArea('Thueringen', 'Thüringen', 'TH'),
];

/// The areas for the places a household follows, its own state first, each
/// once. Empty outside Germany and without a place in it: the outlook is
/// for where somebody is, and a text for the wrong state is worse than
/// none.
List<OutlookArea> outlookAreasFor(WarningRegionFilter filter) {
  if (filter.countryCode != 'DE') return const [];
  final own = filter.ownKreisSchluessel;
  final states = <String>{
    if (own != null) ?germanStateForKreisSchluessel(own)?.bbkCode,
    for (final region in filter.extraRegions)
      if (region.isPlaced)
        ?switch (region.kind) {
          WarningRegionKind.kreis => germanStateForKreisSchluessel(
            region.value,
          )?.bbkCode,
          WarningRegionKind.bundesland => region.value,
        },
  };
  return [
    for (final state in states)
      for (final area in outlookAreas)
        if (area.stateCode == state) area,
  ];
}

/// One stretch of time and what the DWD writes about it.
class OutlookSection {
  const OutlookSection({required this.until, this.text});

  /// The end of the stretch.
  final DateTime until;

  /// The DWD's own words, or null where it sent none. That is not "nothing
  /// expected": the DWD writes a sentence when it expects nothing.
  final String? text;

  Map<String, Object?> toJson() => {
    'until': until.toUtc().toIso8601String(),
    'text': ?text,
  };

  static OutlookSection? fromJson(
    Object? json, {
    required DateTime issued,
    required Duration reach,
  }) {
    if (json is! Map) return null;
    final until = parseOutlookTime(json['until']);
    final text = json['text'];
    if (until == null) return null;
    return OutlookSection(
      // Versions up to 3.3.0 stored the DWD's end as it came (#541).
      until: endOf(until, issued: issued, reach: reach),
      text: text is String ? text : null,
    );
  }

  /// The end the DWD gives, or [reach] after [issued] where it gives none
  /// that can be one.
  ///
  /// On 28 December 2026 all its files had the outlook for the third and
  /// fourth day end on 1 January 2026: the old year on a date in the new
  /// one (#541). Taken at its word that was over, and with it went what
  /// the DWD expected for New Year.
  static DateTime endOf(
    DateTime? end, {
    required DateTime issued,
    required Duration reach,
  }) => end != null && end.isAfter(issued) ? end : issued.add(reach);
}

/// The DWD's "Warnlage" for one area: what weather it may come to warn
/// about, over the next four days (#484).
///
/// A forecast in prose, written by a forecaster several times a day. It is
/// kept and shown as text, because that is all it is: there is no level in
/// it, and reading one out of the words would be this app's guess.
class WeatherOutlook {
  const WeatherOutlook({
    required this.area,
    required this.issued,
    required this.checkedAt,
    required this.shortRange,
    required this.mediumRange,
    this.etag,
  });

  /// [OutlookArea.file].
  final String area;

  /// When the DWD issued it.
  final DateTime issued;

  /// When this device last heard from the DWD that it is the newest one.
  final DateTime checkedAt;

  /// Up to 48 hours after [issued], and the two days after that.
  final OutlookSection shortRange;
  final OutlookSection mediumRange;

  static const _shortReach = Duration(hours: 48);
  static const _mediumReach = Duration(hours: 96);

  /// Asks for the file only if it has changed since.
  final String? etag;

  /// From here on the text is marked as old.
  ///
  /// The DWD writes it anew several times a day; over two days in December
  /// 2026 the longest pause between two was ten and a half hours, in the
  /// north. What is older is either from this device's store or from a
  /// service that has stopped.
  static const staleAfter = Duration(hours: 14);

  bool isStale(DateTime now) => now.difference(issued) > staleAfter;

  WeatherOutlook checkedAgain(DateTime at) => WeatherOutlook(
    area: area,
    issued: issued,
    checkedAt: at,
    shortRange: shortRange,
    mediumRange: mediumRange,
    etag: etag,
  );

  Map<String, Object?> toJson() => {
    'area': area,
    'issued': issued.toUtc().toIso8601String(),
    'checkedAt': checkedAt.toUtc().toIso8601String(),
    'shortRange': shortRange.toJson(),
    'mediumRange': mediumRange.toJson(),
    'etag': ?etag,
  };

  static WeatherOutlook? fromJson(Object? json) {
    if (json is! Map) return null;
    final area = json['area'];
    final issued = parseOutlookTime(json['issued']);
    final checkedAt = parseOutlookTime(json['checkedAt']);
    final etag = json['etag'];
    if (area is! String || issued == null || checkedAt == null) return null;
    final shortRange = OutlookSection.fromJson(
      json['shortRange'],
      issued: issued,
      reach: _shortReach,
    );
    final mediumRange = OutlookSection.fromJson(
      json['mediumRange'],
      issued: issued,
      reach: _mediumReach,
    );
    if (shortRange == null || mediumRange == null) return null;
    return WeatherOutlook(
      area: area,
      issued: issued,
      checkedAt: checkedAt,
      shortRange: shortRange,
      mediumRange: mediumRange,
      etag: etag is String ? etag : null,
    );
  }

  /// Reads a `VHDL01` file.
  ///
  /// Everything beside the two sections and the time of issue may change
  /// or go without this noticing. What may not is their both being gone:
  /// that is a file this app does not understand, a [FormatException], and
  /// never an outlook with nothing in it.
  static WeatherOutlook parse(
    String body, {
    required String area,
    required DateTime checkedAt,
    String? etag,
  }) {
    final json = jsonDecode(body);
    if (json is! Map) throw const FormatException('no object');
    final issued = parseOutlookTime(json['issued']);
    if (issued == null) throw const FormatException('no time of issue');

    OutlookSection section(String id, Duration reach) {
      final sections = json['sections'];
      for (final entry in sections is List ? sections : const []) {
        if (entry is! Map || entry['id'] != id) continue;
        final range = entry['timeRange'];
        return OutlookSection(
          until: OutlookSection.endOf(
            range is Map ? parseOutlookTime(range['to']) : null,
            issued: issued,
            reach: reach,
          ),
          text: _textOf(entry['area']),
        );
      }
      return OutlookSection(until: issued.add(reach));
    }

    final shortRange = section('WARND1', _shortReach);
    final mediumRange = section('WARND3', _mediumReach);
    if (shortRange.text == null && mediumRange.text == null) {
      throw const FormatException('neither section has a text');
    }
    return WeatherOutlook(
      area: area,
      issued: issued,
      checkedAt: checkedAt,
      shortRange: shortRange,
      mediumRange: mediumRange,
      etag: etag,
    );
  }
}

/// The texts of a section, or null where there is none.
String? _textOf(Object? areas) {
  final texts = <String>[
    for (final area in areas is List ? areas : const <Object?>[])
      if (area is Map)
        for (final element
            in area['elements'] is List
                ? area['elements'] as List
                : const <Object?>[])
          if (element is Map)
            if (element['text'] case final String text)
              // A forecaster with nothing to add sends "/" (Berlin, 22
              // December 2026). A text has a letter in it.
              if (_letter.hasMatch(text)) _paragraphs(text),
  ];
  return texts.isEmpty ? null : texts.join('\n\n');
}

final _letter = RegExp(r'\p{L}', unicode: true);

/// The file runs the paragraphs of the bulletin together with two or three
/// spaces between them. Each begins with what it is about, in capitals and
/// with a colon; that is where the break goes back in. No word is touched.
String _paragraphs(String text) => text
    .trim()
    .replaceAll(RegExp(r'\s{2,}(?=[A-ZÄÖÜ][A-ZÄÖÜ/ -]{2,}:)'), '\n\n')
    .replaceAll(RegExp(' {2,}'), ' ');

/// A time out of the file or the store. The DWD's are UTC and say so with a
/// `Z`; one that has lost it is still UTC and not this device's time.
DateTime? parseOutlookTime(Object? value) {
  final time = value is String ? DateTime.tryParse(value) : null;
  if (time == null || time.isUtc) return time;
  return DateTime.utc(
    time.year,
    time.month,
    time.day,
    time.hour,
    time.minute,
    time.second,
  );
}
