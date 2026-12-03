import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/warnings/application/dwd_areas.dart';
import 'package:preppsuite_flutter/features/warnings/application/dwd_areas_provider.dart';
import 'package:preppsuite_flutter/features/warnings/application/german_district_keys.dart';
import 'package:preppsuite_flutter/features/warnings/application/region_key_input.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations_de.dart';

/// A postcode in the region field hid the warnings for the household's own
/// district and state (#349).
void main() {
  final l10n = AppLocalizationsDe();
  final areas = DwdAreas.parse(
    File('assets/dwd_warncells.csv').readAsStringSync(),
  );

  group('a stored key', () {
    test('that cannot be a district counts as none', () {
      const filter = WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '77756',
      );
      expect(filter.hasAnyRegion, isFalse, reason: 'everything is shown');
      expect(filter.ownKreisSchluessel, isNull);
    });

    test('a district key still is one, at five or twelve digits', () {
      for (final key in ['08317', '083170000000', '03101']) {
        final filter = WarningRegionFilter(
          countryCode: 'DE',
          ownRegionKey: key,
        );
        expect(filter.hasAnyRegion, isTrue, reason: key);
        expect(filter.ownKreisSchluessel, key.substring(0, 5));
      }
    });

    test('a key counts only where a district has it', () {
      expect(isGermanRegionKey('01001'), isTrue);
      expect(isGermanRegionKey('16051'), isTrue);
      expect(isGermanRegionKey('00123'), isFalse);
      expect(isGermanRegionKey('17123'), isFalse);
      expect(isGermanRegionKey('abcde'), isFalse);
      // Postcodes that begin like a state: Leipzig like Bremen, Dresden
      // like Schleswig-Holstein, Berlin-Mitte like Berlin.
      for (final postcode in ['04109', '01067', '10115', '04103', '06108']) {
        expect(isGermanRegionKey(postcode), isFalse, reason: postcode);
      }
    });

    test('a postcode in Leipzig does not make Bremen the own state', () {
      const filter = WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '04109',
      );
      expect(filter.ownKreisSchluessel, isNull);
      expect(filter.hasAnyRegion, isFalse, reason: 'everything is shown');
    });

    test('a postcode beside a followed place still shows everything', () {
      const filter = WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '77756',
        extraRegions: [
          WarningRegion(kind: WarningRegionKind.kreis, value: '05334'),
        ],
      );
      expect(
        filter.hasAnyRegion,
        isFalse,
        reason: 'the followed place alone would hide where the household is',
      );
    });

    test('a followed postcode is no place', () {
      const postcode = WarningRegionFilter(
        countryCode: 'DE',
        extraRegions: [
          WarningRegion(kind: WarningRegionKind.kreis, value: '77756'),
        ],
      );
      expect(postcode.hasAnyRegion, isFalse);
      expect(postcode.followedKreisSchluessel, isEmpty);

      const district = WarningRegionFilter(
        countryCode: 'DE',
        extraRegions: [
          WarningRegion(kind: WarningRegionKind.kreis, value: '05334'),
          WarningRegion(kind: WarningRegionKind.bundesland, value: 'BY'),
        ],
      );
      expect(district.hasAnyRegion, isTrue);
      expect(district.followedKreisSchluessel, ['05334']);
    });

    test('the list in the code is the district table', () {
      final fromTable = {
        for (final line in File(
          'assets/dwd_warncells.csv',
        ).readAsLinesSync().where((line) => !line.startsWith('#')))
          if (line.split(';') case [_, final key, ...] when key.isNotEmpty) key,
      };
      expect(
        germanDistrictKeys,
        fromTable,
        reason: 'run tool/german_district_keys.py after the table changed',
      );
      for (final key in germanDistrictKeys) {
        expect(areas.describeDistrict(key), isNotNull, reason: key);
      }
    });
  });

  group('the forms', () {
    test('refuse a postcode, also one that begins like a state', () {
      for (final postcode in ['77756', '04109', '10115']) {
        expect(
          regionKeyProblem(postcode, l10n: l10n),
          l10n.regionKeyUnknown,
          reason: postcode,
        );
      }
    });

    test('accept a district and an empty field', () {
      expect(regionKeyProblem('08317', l10n: l10n), isNull);
      expect(regionKeyProblem('083170000000', l10n: l10n), isNull);
      expect(regionKeyProblem('', l10n: l10n), isNull);
    });

    test('refuse what has the wrong shape', () {
      for (final key in ['1234', '031010', '0310100', '0310100000', '#3101']) {
        expect(
          regionKeyProblem(key, l10n: l10n),
          l10n.settingsRegionKeyInvalid,
          reason: key,
        );
      }
    });

    test('ask for a key where one is required and nothing is typed', () {
      expect(
        regionKeyProblem(' ', l10n: l10n, required: true),
        l10n.regionKeyPickSuggestion,
      );
      expect(regionKeyProblem(' ', l10n: l10n), isNull);
    });

    test('tell a key of the wrong shape from one no district has', () {
      // A postcode with a space in it is still five digits: the problem
      // is the district, and the message says it is no postcode (#349).
      expect(regionKeyProblem('21 073', l10n: l10n), l10n.regionKeyUnknown);
      expect(regionKeyProblem('21073000', l10n: l10n), l10n.regionKeyUnknown);
      expect(
        regionKeyProblem('2107', l10n: l10n),
        l10n.settingsRegionKeyInvalid,
      );
    });
  });

  // Hamburg-Harburg's key could not be given in the forms in which it is
  // found: as the Gemeindeschlüssel, or printed with spaces (#433).
  group('a typed key is read leniently', () {
    String? district(String input) => readRegionKey(input).district;

    test('five, eight and twelve digits name their district', () {
      expect(district('03101'), '03101');
      expect(district('03101000'), '03101');
      expect(district('031010000000'), '03101');
      expect(district('083170001001'), '08317', reason: 'a municipality ARS');
      expect(district('09779139'), '09779', reason: 'Harburg (Schwaben)');
    });

    test('every way Hamburg is written is Hamburg', () {
      for (final hamburg in [
        '02000',
        '02000000',
        '020000000000',
        '02 0 00 000',
        '02 0 00 0000 000',
        ' 02 000 ',
        '02.0.00.000',
        '02-0-00-0000-000',
        '02 0 00 000',
        '02 0 00 000',
        '02–000–000',
        '02/000/000',
      ]) {
        final reading = readRegionKey(hamburg);
        expect(reading.district, '02000', reason: hamburg);
        expect(reading.problem, isNull, reason: hamburg);
        expect(regionKeyProblem(hamburg, l10n: l10n), isNull, reason: hamburg);
      }
    });

    test('other lengths are no key', () {
      for (final input in [
        '0200',
        '020000',
        '0200000',
        '020000000',
        '02000000000',
        '0200000000000',
      ]) {
        expect(
          readRegionKey(input).problem,
          RegionKeyProblem.shape,
          reason: input,
        );
      }
    });

    test('characters that belong in no key make it none', () {
      for (final input in ['02+000', '#02000', '02000*']) {
        expect(
          readRegionKey(input).problem,
          RegionKeyProblem.shape,
          reason: input,
        );
      }
    });

    test('letters are a name to search for, not a key', () {
      for (final input in ['Harburg', '02000x', 'Hamburg 02000', 'Prüm']) {
        expect(
          readRegionKey(input).problem,
          RegionKeyProblem.name,
          reason: input,
        );
        expect(
          regionKeyProblem(input, l10n: l10n),
          l10n.regionKeyPickSuggestion,
          reason: input,
        );
      }
    });

    test('a postcode is refused however it is written', () {
      // 21073 is Hamburg-Harburg's postcode, and no district begins so.
      for (final postcode in ['21073', '21 073', '77756', '04109', '10115']) {
        expect(
          readRegionKey(postcode).problem,
          RegionKeyProblem.noDistrict,
          reason: postcode,
        );
      }
    });

    test('a district that does not exist is refused at every length', () {
      for (final key in ['09999', '09999000', '099990000000', '17000']) {
        expect(
          readRegionKey(key).problem,
          RegionKeyProblem.noDistrict,
          reason: key,
        );
      }
    });

    test('nothing typed is nothing, not a problem', () {
      for (final input in ['', '  ', ' . - ']) {
        expect(readRegionKey(input).isEmpty, isTrue, reason: input);
      }
    });

    test('the name appears from the fifth digit on', () {
      expect(districtKeyBeingTyped('0200'), isNull);
      expect(districtKeyBeingTyped('02 0 00'), '02000');
      expect(districtKeyBeingTyped('02 0 00 00'), '02000');
      expect(districtKeyBeingTyped('Harburg'), isNull);
    });
  });
}
