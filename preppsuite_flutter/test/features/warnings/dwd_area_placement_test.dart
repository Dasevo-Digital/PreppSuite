import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/household/application/german_states.dart';
import 'package:preppsuite_flutter/features/warnings/application/dwd_areas.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_key.dart';

/// Placing a warning whose id says nothing about where it applies, and
/// naming a district key back to the person who typed it.
///
/// The case that forced both: KATWARN ids carry no state, so an
/// earthquake near Worms was placed nowhere — which the relevance rule
/// reads as everywhere — and it reached a household in Braunschweig.
void main() {
  // Enough of the real table to exercise every branch: two districts in
  // one state, one in another, a district whose own name has no "Kreis"
  // in front of it, a Gemeinde-level row sharing a district with its
  // Kreis, and a row with no district at all.
  final areas = DwdAreas.parse('''
# name;district;state
Kreis Alzey-Worms;07331;RP
Kreis Bad Dürkheim;07332;RP
Rhein-Pfalz-Kreis;07338;RP
Stadt Worms;07319;RP
Stadt Braunschweig;03101;NI
Kreis Göttingen;03159;NI
Kreis Kassel;06633;HE
Stadt Dülmen;05558;NW
Westerwaldkreis;07143;RP
Gemeinde Aying;09184;BY
Kreis München;09184;BY
Stadt Garching b. München;09184;BY
Stadt München;09162;BY
Insel Borkum;;NI
''');

  group('reducing a name to its place', () {
    test('the two feeds spell the same district differently', () {
      // This is the whole reason the reduction exists.
      expect(DwdAreas.areaNameCore('Kreis Alzey-Worms'), 'alzey-worms');
      expect(DwdAreas.areaNameCore('LKr. Alzey-Worms'), 'alzey-worms');
      expect(DwdAreas.areaNameCore('Landkreis Alzey-Worms'), 'alzey-worms');
      expect(
        DwdAreas.areaNameCore('Teile von LKr. Alzey-Worms'),
        'alzey-worms',
      );
    });

    test('a name that carries "kreis" inside it keeps it', () {
      // Stripping it would make Westerwaldkreis look like "wald" and
      // Rhein-Pfalz-Kreis like "rhein-pfalz" — two districts turned into
      // places that are not them.
      expect(DwdAreas.areaNameCore('Westerwaldkreis'), 'westerwaldkreis');
      expect(DwdAreas.areaNameCore('Rhein-Pfalz-Kreis'), 'rhein-pfalz-kreis');
    });

    test('a prefix on its own leaves nothing rather than itself', () {
      expect(DwdAreas.areaNameCore('Stadt'), '');
      expect(DwdAreas.areaNameCore('  '), '');
    });
  });

  group('placing a free-text area description', () {
    test('the earthquake near Worms is placed in Rheinland-Pfalz', () {
      // Verbatim from the live feed on 2026-09-10, warning
      // kat.6aa2cd02995efd5eae120ffb_public_topics.
      expect(
        areas.statesForAreaNames(
          'Teile von LKr. Alzey-Worms, LKr. Bad Dürkheim, '
          'Rhein-Pfalz-Kreis und Umland',
        ),
        'RP',
      );
    });

    test('a single town is placed in its state', () {
      expect(areas.statesForAreaNames('Stadt Dülmen'), 'NW');
      expect(areas.statesForAreaNames('Stadt Braunschweig'), 'NI');
    });

    test('districts spanning two states place it in both (#549)', () {
      expect(
        areas.statesForAreaNames('Kreis Kassel und Kreis Göttingen'),
        'HE,NI',
      );
    });

    test('text naming no known place stays unplaced', () {
      expect(areas.statesForAreaNames('das gesamte Stadtgebiet'), isNull);
      expect(areas.statesForAreaNames(''), isNull);
      expect(areas.statesForAreaNames('und Umland'), isNull);
    });

    test('filler around a real name does not spoil the match', () {
      expect(areas.statesForAreaNames('Stadt Worms und Umland'), 'RP');
    });

    test('a name shared by two states would be unanimous for neither', () {
      // Guards the rule rather than the data: `_statesByCore` holds a set
      // per name for exactly this reason.
      final ambiguous = DwdAreas.parse('''
# name;district;state
Stadt Neustadt;07316;RP
Stadt Neustadt;09573;BY
''');
      expect(ambiguous.statesForAreaNames('Stadt Neustadt'), isNull);
      // The DWD means one the table has, whichever it is (#549).
      expect(
        ambiguous.statesForAreaNames('Stadt Neustadt', asListed: true),
        'BY,RP',
      );
    });

    group('with names that several states have (#509)', () {
      final table = DwdAreas.parse('''
# name;district;state
Gemeinde Rimbach;09372;BY
Gemeinde Rimbach;06431;HE
Gemeinde Lam;09372;BY
Gemeinde Grainet;09272;BY
Stadt Grafenau;09272;BY
Gemeinde Grafenau;08115;BW
Stadt Auerbach/Vogtl.;14523;SN
Gemeinde Auerbach;09271;BY
Gemeinde Auerbach;14521;SN
Kreis Bergstraße;06431;HE
''');

      test('one of them goes along with the names around it', () {
        expect(
          table.statesForAreaNames(
            'Gemeinde Grainet, Gemeinde Rimbach, Gemeinde Lam '
            'und 14 weitere.',
          ),
          'BY',
        );
      });

      test('it is no majority, and in prose it places nothing', () {
        const names = 'Gemeinde Rimbach, Gemeinde Lam';
        expect(table.statesForAreaNames(names), isNull);
        expect(table.statesForAreaNames(names, asListed: true), 'BY,HE');
      });

      test('it goes along with either of two states', () {
        const names = 'Gemeinde Rimbach, Gemeinde Lam, Kreis Bergstraße';
        expect(table.statesForAreaNames(names), 'BY,HE');
        expect(table.statesForAreaNames(names, asListed: true), 'BY,HE');
      });

      test('one that is not in the state of the others may be any of its '
          'own', () {
        const names =
            'Stadt Auerbach/Vogtl., Gemeinde Rimbach, Stadt Auerbach/Vogtl.';
        expect(table.statesForAreaNames(names), isNull);
        expect(table.statesForAreaNames(names, asListed: true), 'BY,HE,SN');
      });

      test('the full name says more than the bare place', () {
        expect(table.statesForAreaNames('Stadt Grafenau'), 'BY');
        expect(table.statesForAreaNames('Gemeinde Grafenau'), 'BW');
        expect(table.statesForAreaNames('LKr. Grafenau'), isNull);
        expect(table.statesForAreaNames('Stadt Auerbach/Vogtl.'), 'SN');
      });
    });

    test("the DWD's own lists of 2026-12-23 are each placed in their "
        'state (#509)', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final real = DwdAreas.parse(
        await rootBundle.loadString(DwdAreas.assetPath),
      );
      // Verbatim, shortened to the first names. All four went out as
      // concerning the whole country.
      const lists = {
        'Mitgliedsgemeinde in Verwaltungsgemeinschaft Hinterschmiding, '
                'Gemeinde Hohenau, Stadt Grafenau, Gemeinde Grainet, '
                'Gemeinde Haidmühle und 127 weitere.':
            'BY',
        'Gemeinde Grainet, Gemeinde Haidmühle, Stadt Zwiesel, '
                'Gemeinde Rimbach, Gemeinde Neukirchen b. Hl. Blut, '
                'Gemeinde Sankt Englmar und 14 weitere.':
            'BY',
        'Gemeinde Marisfeld, Stadt Wasungen, Stadt Hildburghausen, '
                'Gemeinde Geratal, Gemeinde Allendorf, Stadt Schleusingen '
                'und 68 weitere.':
            'TH',
        'Stadt Auerbach/Vogtl., Gemeinde Gornsdorf, '
                'Gemeinde Neustadt/Vogtl., Stadt Lichtenstein/Sa., '
                'Stadt Thalheim/Erzgeb. und 55 weitere.':
            'SN',
      };
      for (final MapEntry(key: names, value: state) in lists.entries) {
        for (final asListed in [true, false]) {
          expect(
            real.statesForAreaNames(names, asListed: asListed),
            state,
            reason: names,
          );
        }
      }
    });

    test('and those of 2026-12-30 across a border in both (#549)', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final real = DwdAreas.parse(
        await rootBundle.loadString(DwdAreas.assetPath),
      );
      // Verbatim, shortened to the first names. All went out as concerning
      // the whole country.
      const lists = {
        'Stadt Ludwigsstadt, Stadt Zella-Mehlis, Stadt Bad Blankenburg, '
                'Gemeinde Geratal, Gemeinde Großbreitenbach, '
                'Gemeinde Oberstadt, Gemeinde Cursdorf und 35 weitere.':
            'BY,TH',
        'Gemeinde Eitorf, Stadt Heiligenhaus, Stadt Hennef (Sieg), '
                'Essen-Süd, Stadt Lohmar, Gemeinde Forst, '
                'Gemeinde Friesenhagen, Stadt Leverkusen und 52 weitere.':
            'NW,RP',
      };
      for (final MapEntry(key: names, value: states) in lists.entries) {
        expect(
          real.statesForAreaNames(names, asListed: true),
          states,
          reason: names,
        );
      }
    });

    test('the sea goes to its coast (#549)', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final real = DwdAreas.parse(
        await rootBundle.loadString(DwdAreas.assetPath),
      );
      expect(real.regionKeyFor('Östlich Rügen'), 'MV');
      expect(real.regionKeyFor('Flensburg bis Fehmarn'), 'SH');
      expect(
        real.statesForAreaNames('Östlich Fehmarn bis Rügen, Helgoland'),
        'MV,SH',
      );
      for (final row in real.rows) {
        expect(real.regionKeyFor(row.name), isNotNull, reason: row.name);
        if (row.district != null || row.state != null) continue;
        expect(
          regionKeysOf(
            real.regionKeyFor(row.name),
          ).map((key) => germanStateByBbkCode(key)?.nameDe),
          everyElement(isNotNull),
          reason: row.name,
        );
      }
    });
  });

  group('naming a district key', () {
    test('a Kreisschluessel resolves to its district and state', () {
      final found = areas.describeDistrict('07319');
      expect(found?.name, 'Stadt Worms');
      expect(found?.state, 'RP');
    });

    test('the twelve-digit form is accepted, since that is what BBK uses', () {
      // What the app actually stores: the ARS with seven zeroes on the
      // end. Refusing it would leave the one shape people have.
      expect(
        areas.describeDistrict('031010000000')?.name,
        'Stadt Braunschweig',
      );
    });

    test('a district is named after itself, not after a town in it', () {
      // 09184 carries "Gemeinde Aying" and "Stadt Garching b. München"
      // as well; neither is the district.
      expect(areas.describeDistrict('09184')?.name, 'Kreis München');
      // And a kreisfreie Stadt, which has no "Kreis" row at all.
      expect(areas.describeDistrict('09162')?.name, 'Stadt München');
    });

    test('a district whose name has no Kreis prefix is still itself', () {
      expect(areas.describeDistrict('07143')?.name, 'Westerwaldkreis');
    });

    test('an unknown or too-short key answers nothing', () {
      expect(areas.describeDistrict('99999'), isNull);
      expect(areas.describeDistrict('031'), isNull);
    });
  });

  group('against the table the app actually ships', () {
    setUpAll(TestWidgetsFlutterBinding.ensureInitialized);

    test('every district in it resolves to a name and a state', () async {
      final real = DwdAreas.parse(
        await rootBundle.loadString(DwdAreas.assetPath),
      );

      // Spot checks first: these are the ones a wrong rule gets wrong.
      expect(real.describeDistrict('03101')?.name, 'Stadt Braunschweig');
      expect(real.describeDistrict('07319')?.name, 'Stadt Worms');
      expect(real.describeDistrict('07143')?.name, 'Westerwaldkreis');
      expect(real.describeDistrict('07232')?.name, 'Eifelkreis Bitburg-Prüm');
      expect(real.describeDistrict('09184')?.name, 'Kreis München');
      expect(real.describeDistrict('11000')?.name, 'Stadt Berlin');
      // The three regions, which have no "Kreis" row either, and were
      // named after their shortest town until #433: 03241 read "Stadt
      // Lehrte".
      expect(real.describeDistrict('03241')?.name, 'Region Hannover');
      expect(real.describeDistrict('05334')?.name, 'StädteRegion Aachen');
      expect(
        real.describeDistrict('10041')?.name,
        'Regionalverband Saarbrücken',
      );

      expect(real.describeDistrict('03101')?.state, 'NI');
      expect(real.describeDistrict('07319')?.state, 'RP');
    });

    test('the live KATWARN wording is placed off the real table', () async {
      final real = DwdAreas.parse(
        await rootBundle.loadString(DwdAreas.assetPath),
      );
      expect(
        real.statesForAreaNames(
          'Teile von LKr. Alzey-Worms, LKr. Bad Dürkheim, '
          'Rhein-Pfalz-Kreis und Umland',
        ),
        'RP',
      );
    });
  });
}
