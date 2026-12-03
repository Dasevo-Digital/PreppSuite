import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/warnings/application/dwd_areas.dart';
import 'package:preppsuite_flutter/features/warnings/application/german_district_keys.dart';
import 'package:preppsuite_flutter/features/warnings/application/region_place_search.dart';

/// Hamburg-Harburg has no key of its own, and the app offered no way to
/// find the one it has (#433). The search runs on the table the app
/// ships, so these are the real places.
void main() {
  final areas = DwdAreas.parse(
    File('assets/dwd_warncells.csv').readAsStringSync(),
  );
  final search = RegionPlaceSearch.of(areas);

  RegionPlace? named(List<RegionPlace> places, String name) =>
      places.where((place) => place.name == name).firstOrNull;

  group('"Harburg"', () {
    final places = search.search('Harburg');

    test('offers the Bezirk of Hamburg, with Hamburg\'s key', () {
      final bezirk = named(places, 'Hamburg-Harburg');
      expect(bezirk, isNotNull);
      expect(bezirk!.districtKey, '02000');
      expect(bezirk.isDistrict, isFalse);
      expect(bezirk.area, 'Hamburg');
    });

    test('offers the Kreis in Niedersachsen, and says where it is', () {
      final kreis = named(places, 'Kreis Harburg');
      expect(kreis, isNotNull);
      expect(kreis!.districtKey, '03353');
      expect(kreis.isDistrict, isTrue);
      expect(kreis.area, 'Niedersachsen');
    });

    test('offers the town in Schwaben, with the district it lies in', () {
      final town = named(places, 'Stadt Harburg (Schwaben)');
      expect(town, isNotNull);
      expect(town!.districtKey, '09779');
      expect(town.area, 'Kreis Donau-Ries · Bayern');
    });

    test('puts the place called just that first', () {
      expect(places.map((place) => place.name), [
        'Kreis Harburg',
        'Stadt Harburg (Schwaben)',
        'Hamburg-Harburg',
      ]);
    });
  });

  test('a town in a Region is shown in the Region, not in another town', () {
    final hannover = named(search.search('Hannover'), 'Stadt Hannover');
    expect(hannover?.districtKey, '03241');
    expect(hannover?.area, 'Region Hannover · Niedersachsen');
  });

  test('a Berlin Ortsteil leads to Berlin, however it is written', () {
    for (final query in [
      'Adlershof',
      'adlershof',
      'Berl. - Adlershof',
      'Berlin-Adlershof',
      'Berlin Adlershof',
    ]) {
      final places = search.search(query);
      expect(places, isNotEmpty, reason: query);
      expect(places.first.name, 'Berl. - Adlershof', reason: query);
      expect(places.first.districtKey, '11000', reason: query);
      expect(places.first.area, 'Berlin', reason: query);
    }
  });

  test('umlauts and ß may be written out, left out or typed', () {
    for (final query in ['Göggingen', 'Goeggingen', 'goggingen', 'GÖGG']) {
      expect(
        search.search(query).map((place) => place.name),
        contains('Gemeinde Göggingen'),
        reason: query,
      );
    }
    for (final query in [
      'München',
      'Muenchen',
      'munchen',
      'MÜNCHEN',
      'München',
    ]) {
      final city = named(search.search(query), 'Stadt München');
      expect(city?.districtKey, '09162', reason: query);
    }
    expect(
      search.search('Strasse').map((place) => place.name),
      contains('Stadt Steinau an der Straße'),
    );
  });

  test('an exact spelling comes before a loose one', () {
    // "Neuenkirchen" collapses to "Neunkirchen"; the places really
    // called Neuenkirchen come first.
    final places = search.search('Neuenkirchen');
    expect(places.first.name, 'Gemeinde Neuenkirchen');
  });

  test('words are matched from their start, not inside them', () {
    expect(search.search('arburg'), isEmpty, reason: 'Marburg, Harburg');
    expect(
      search.search('Harb').map((place) => place.name),
      containsAll(['Kreis Harburg', 'Hamburg-Harburg']),
    );
  });

  test('a handful at most, and nothing for a single letter', () {
    expect(search.search('Stadt').length, RegionPlaceSearch.defaultLimit);
    expect(search.search('H'), isEmpty);
    expect(search.search(' '), isEmpty);
  });

  group('rows the table leaves without a key', () {
    final keyless = [
      for (final row in areas.rows)
        if (row.district == null) row,
    ];

    test(
      'every Bezirk of Hamburg is 02000, every Ortsteil of Berlin 11000',
      () {
        final hamburg = keyless.where((row) => row.state == 'HH').toList();
        final berlin = keyless.where((row) => row.state == 'BE').toList();
        expect(hamburg, hasLength(10));
        expect(berlin, hasLength(97));
        for (final row in hamburg) {
          expect(
            cityStateDistrictKey(row.name, row.state),
            row.name == 'Alster' ? isNull : '02000',
            reason: row.name,
          );
        }
        for (final row in berlin) {
          expect(cityStateDistrictKey(row.name, row.state), '11000');
        }
      },
    );

    test('Bremen is placed only where the name says which district', () {
      expect(cityStateDistrictKey('Stadt Bremen-Nord', 'HB'), '04011');
      expect(cityStateDistrictKey('Stadt Bremen', 'HB'), '04011');
      expect(cityStateDistrictKey('Stadt Bremerhaven', 'HB'), '04012');
      expect(
        named(search.search('Bremen-Nord'), 'Stadt Bremen-Nord')?.area,
        'Bremen',
      );
      for (final row in keyless.where((row) => row.state == 'HB')) {
        expect(cityStateDistrictKey(row.name, row.state), isNotNull);
      }
    });

    test('every key a city-state row is given is a district', () {
      for (final row in keyless) {
        final key = cityStateDistrictKey(row.name, row.state);
        if (key != null) expect(germanDistrictKeys, contains(key));
      }
    });

    test('lakes, coasts, regions and other cities\' parts are not offered', () {
      for (final query in [
        'Alster',
        'Deutsche Bucht',
        'Schwabing',
        'Leipzig-Mitte',
      ]) {
        expect(search.search(query), isEmpty, reason: query);
      }
      // Places on the lake are, the lake itself is not.
      expect(
        search.search('Ammersee').map((place) => place.name),
        isNot(contains('Ammersee')),
      );

      final keyed = {
        for (final row in areas.rows)
          if (row.district != null) row.name,
      };
      for (final row in keyless) {
        if (keyed.contains(row.name)) continue;
        if (cityStateDistrictKey(row.name, row.state) != null) continue;
        expect(
          search.search(row.name, limit: 1000).map((place) => place.name),
          isNot(contains(row.name)),
          reason: row.name,
        );
      }
    });

    test('nothing offered leads to a key that is not a district', () {
      for (final query in ['Ha', 'Be', 'Br', 'Ge', 'St', 'Kr', 'Mü']) {
        for (final place in search.search(query, limit: 1000)) {
          expect(germanDistrictKeys, contains(place.districtKey));
        }
      }
    });
  });

  test('a city-state is named once, not as itself twice', () {
    final berlin = search.search('Berlin').first;
    expect(berlin.name, 'Stadt Berlin');
    expect(berlin.area, 'Berlin');
    expect(
      search.search('Berlin').where((place) => place.name == 'Berlin'),
      isEmpty,
      reason: '"Berlin" and "Stadt Berlin" are one place',
    );
    final hamburg = named(search.search('Hamburg'), 'Stadt Hamburg');
    expect(hamburg?.area, 'Hamburg');
    expect(hamburg?.districtKey, '02000');
  });
}
