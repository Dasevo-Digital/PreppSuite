import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/features/warnings/application/weather_outlook.dart';
import 'package:preppsuite_flutter/features/warnings/application/weather_outlook_client.dart';
import 'package:preppsuite_flutter/features/warnings/application/weather_outlook_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers of opendata.dwd.de from 22 and 23 December 2026, as they came,
/// without the office's contact address. Source: Deutscher Wetterdienst.
String fixture(String name) =>
    File('test/fixtures/dwd_outlook_$name.json').readAsStringSync();

/// The words of section [id] as the file has them, white space evened out.
String wordsIn(String body, String id) {
  final sections = (jsonDecode(body) as Map)['sections'] as List;
  final section = sections.cast<Map>().firstWhere((s) => s['id'] == id);
  final area = (section['area'] as List).first as Map;
  final element = (area['elements'] as List).first as Map;
  return evened(element['text'] as String);
}

String evened(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ');

void main() {
  final now = DateTime.utc(2026, 12, 23, 13);

  WeatherOutlook parse(String body) =>
      WeatherOutlook.parse(body, area: 'Berlin', checkedAt: now);

  /// [name] with [change] applied to it.
  String changed(String name, void Function(Map<String, Object?>) change) {
    final json = jsonDecode(fixture(name)) as Map<String, Object?>;
    change(json);
    return jsonEncode(json);
  }

  group('what is read', () {
    test('a quiet stretch is the sentence that says so', () {
      final outlook = parse(fixture('quiet'));
      expect(outlook.issued, DateTime.utc(2026, 12, 23, 9, 27, 54));
      expect(outlook.shortRange.text, startsWith('WIND: Ab Donnerstag'));
      expect(
        outlook.shortRange.until.difference(outlook.issued).inHours,
        closeTo(48, 1),
      );
      expect(
        outlook.mediumRange.text,
        'Ab Freitagmittag (1. Weihnachtsfeiertag) bis einschließlich '
        'Samstag (2. Weihnachtsfeiertag) keine warnrelevanten '
        'Wettererscheinungen.',
      );
    });

    test('severe weather keeps every word, one paragraph to a hazard', () {
      final body = fixture('severe');
      final outlook = parse(body);
      final text = outlook.shortRange.text!;
      expect(text, contains('60 bis 100 l/qm (UNWETTER)'));
      expect(
        [for (final part in text.split('\n\n')) part.split(':').first],
        ['WIND/STURM', 'ERGIEBIGER DAUERREGEN', 'SCHNEE/SCHNEEVERWEHUNGEN'],
      );
      expect(evened(text), wordsIn(body, 'WARND1'));
      expect(evened(outlook.mediumRange.text!), wordsIn(body, 'WARND3'));
    });

    test('a section with a "/" in it, or none, is one without a text', () {
      expect(parse(fixture('gap')).shortRange.text, startsWith('NEBEL'));
      expect(parse(fixture('gap')).mediumRange.text, isNull);

      final missing = parse(
        changed('severe', (json) {
          (json['sections']! as List).removeWhere(
            (section) => (section as Map)['id'] == 'WARND3',
          );
        }),
      );
      expect(missing.shortRange.text, isNotNull);
      expect(missing.mediumRange.text, isNull);
      expect(
        missing.mediumRange.until,
        missing.issued.add(const Duration(hours: 96)),
      );
    });

    test('a time that has lost its Z is still UTC', () {
      final outlook = parse(
        changed('quiet', (json) => json['issued'] = '2026-12-23T09:27:54'),
      );
      expect(outlook.issued, DateTime.utc(2026, 12, 23, 9, 27, 54));
    });

    test('an end in the year that is over is not one (#541)', () {
      // The dates of the file for Schleswig-Holstein of 28 December 2026.
      String turnOfTheYear(String issued, String shortEnd, String mediumEnd) =>
          changed('quiet', (json) {
            json['issued'] = issued;
            for (final section in (json['sections']! as List).cast<Map>()) {
              section['timeRange'] = switch (section['id']) {
                'WARND1' => {'from': issued, 'to': shortEnd},
                'WARND3' => {'from': shortEnd, 'to': mediumEnd},
                _ => section['timeRange'],
              };
            }
          });

      final before = parse(
        turnOfTheYear(
          '2026-12-28T05:18:47Z',
          '2026-12-30T05:18:47Z',
          '2026-01-01T05:18:47Z',
        ),
      );
      expect(before.shortRange.until, DateTime.utc(2026, 12, 30, 5, 18, 47));
      expect(before.mediumRange.until, DateTime.utc(2027, 1, 1, 5, 18, 47));
      expect(before.mediumRange.text, isNotNull);

      // Two days on, the first section would be hit as well.
      final eve = parse(
        turnOfTheYear(
          '2026-12-30T05:18:47Z',
          '2026-01-01T05:18:47Z',
          '2026-01-03T05:18:47Z',
        ),
      );
      expect(eve.shortRange.until, DateTime.utc(2027, 1, 1, 5, 18, 47));
      expect(eve.mediumRange.until, DateTime.utc(2027, 1, 3, 5, 18, 47));
    });

    test('nor is one that an earlier version stored (#541)', () {
      final stored = parse(fixture('quiet')).toJson()
        ..['issued'] = '2026-12-28T05:18:47.000Z'
        ..['shortRange'] = {'until': '2026-12-30T05:18:47.000Z', 'text': 'a'}
        ..['mediumRange'] = {'until': '2026-01-01T05:18:47.000Z', 'text': 'b'};
      final outlook = WeatherOutlook.fromJson(stored)!;
      expect(outlook.shortRange.until, DateTime.utc(2026, 12, 30, 5, 18, 47));
      expect(outlook.mediumRange.until, DateTime.utc(2027, 1, 1, 5, 18, 47));
      expect(outlook.mediumRange.text, 'b');
    });

    test('what is no outlook is an error and never an empty one', () {
      for (final body in [
        '',
        '<html>Wartung</html>',
        '[]',
        '{}',
        '{"issued":"2026-12-23T09:27:54Z"}',
        '{"issued":"2026-12-23T09:27:54Z","sections":[]}',
        changed('quiet', (json) => json.remove('issued')),
        changed('quiet', (json) => json['issued'] = 'heute'),
        // The sections under other names, or their text in another shape.
        fixture('quiet').replaceAll('WARND', 'WARNUNG'),
        fixture('quiet').replaceAll('"text"', '"wert"'),
        changed('quiet', (json) => json['sections'] = 'keine'),
      ]) {
        expect(
          () => parse(body),
          throwsFormatException,
          reason: body.length > 80 ? body.substring(0, 80) : body,
        );
      }
    });

    test('it is old after fourteen hours', () {
      final outlook = parse(fixture('quiet'));
      expect(outlook.isStale(outlook.issued), isFalse);
      expect(
        outlook.isStale(outlook.issued.add(const Duration(hours: 11))),
        isFalse,
      );
      expect(
        outlook.isStale(outlook.issued.add(const Duration(hours: 15))),
        isTrue,
      );
    });
  });

  group('what is asked', () {
    test('the file of the area, and again only if it changed', () async {
      final requests = <http.BaseRequest>[];
      final client = WeatherOutlookClient(
        httpClient: MockClient((request) async {
          requests.add(request);
          return request.headers['If-None-Match'] == '"a1"'
              ? http.Response('', 304)
              : http.Response.bytes(
                  utf8.encode(fixture('severe')),
                  200,
                  headers: {'etag': '"a1"'},
                );
        }),
      );
      final first = await client.fetch('Suedbayern', now: now);
      expect(
        '${requests.single.url}',
        'https://opendata.dwd.de/weather/text_forecasts/json/'
            'VHDL01_Suedbayern_latest.json',
      );
      expect(requests.single.headers, isNot(contains('If-None-Match')));
      expect(first.shortRange.text, contains('stürmische Böen'));

      final later = now.add(const Duration(hours: 2));
      final again = await client.fetch('Suedbayern', now: later, kept: first);
      expect(again.issued, first.issued);
      expect(again.checkedAt, later);

      // Another area's mark says nothing about this one.
      await client.fetch('Nordbayern', now: later, kept: first);
      expect(requests.last.headers, isNot(contains('If-None-Match')));
    });

    test('no answer, and one that is too long, are errors', () async {
      Future<WeatherOutlook> answer(http.Response response) =>
          WeatherOutlookClient(
            httpClient: MockClient((_) async => response),
          ).fetch('Berlin', now: now);

      await expectLater(
        answer(http.Response('', 404)),
        throwsA(isA<http.ClientException>()),
      );
      // Not asked for conditionally, so not an answer either.
      await expectLater(
        answer(http.Response('', 304)),
        throwsA(isA<http.ClientException>()),
      );
      await expectLater(
        answer(
          http.Response(
            changed('quiet', (json) => json['mehr'] = 'x' * 70000),
            200,
          ),
        ),
        throwsFormatException,
      );
    });
  });

  group('whose outlook', () {
    List<String> areas({
      String country = 'DE',
      String? own,
      List<WarningRegion> extra = const [],
    }) => [
      for (final area in outlookAreasFor(
        WarningRegionFilter(
          countryCode: country,
          ownRegionKey: own,
          extraRegions: extra,
        ),
      ))
        area.file,
    ];

    test('the own state first, then those followed, each once', () {
      expect(areas(own: '03101'), ['Niedersachsen']);
      expect(
        areas(
          own: '03101',
          extra: const [
            WarningRegion(kind: WarningRegionKind.bundesland, value: 'TH'),
            WarningRegion(kind: WarningRegionKind.kreis, value: '03102'),
            WarningRegion(kind: WarningRegionKind.kreis, value: '08111'),
          ],
        ),
        ['Niedersachsen', 'Thueringen', 'Baden-Wuerttemberg'],
      );
    });

    test('Bayern is two', () {
      expect(areas(own: '09162'), ['Nordbayern', 'Suedbayern']);
    });

    test('none without a place, for a postcode, or abroad', () {
      expect(areas(), isEmpty);
      expect(areas(own: '77756'), isEmpty);
      expect(areas(own: '03101', country: 'AT'), isEmpty);
    });

    test('every state has one', () {
      expect(outlookAreas, hasLength(17));
      expect({for (final area in outlookAreas) area.stateCode}, hasLength(16));
    });
  });

  group('what is kept', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    const store = WeatherOutlookStore();

    WeatherOutlook outlookOf(String area, String name) => WeatherOutlook.parse(
      fixture(name),
      area: area,
      checkedAt: now,
      etag: '"$area"',
    );

    test('comes back as it was, the missing text too', () async {
      await store.save(outlookOf('Berlin', 'gap'), areas: ['Berlin']);
      final kept = (await store.load()).outlooks['Berlin']!;
      expect(kept.toJson(), outlookOf('Berlin', 'gap').toJson());
      expect(kept.issued.isUtc, isTrue);
      expect(kept.mediumRange.text, isNull);
    });

    test('for the areas still followed, with the one chosen', () async {
      const both = ['Nordbayern', 'Suedbayern'];
      await store.save(outlookOf('Nordbayern', 'quiet'), areas: both);
      await store.save(outlookOf('Suedbayern', 'severe'), areas: both);
      await store.choose('Suedbayern');
      var kept = await store.load();
      expect(kept.outlooks.keys, both);
      expect(kept.chosen, 'Suedbayern');

      await store.save(outlookOf('Berlin', 'quiet'), areas: ['Berlin']);
      kept = await store.load();
      expect(kept.outlooks.keys, ['Berlin']);

      await store.clear();
      expect((await store.load()).outlooks, isEmpty);
    });

    test('a value that is no longer one is nothing kept', () async {
      SharedPreferences.setMockInitialValues({
        'weatherOutlook.v1': '{"outlooks":{"Berlin":{"area":"Berlin"}}}',
      });
      expect((await store.load()).outlooks, isEmpty);
      SharedPreferences.setMockInitialValues({'weatherOutlook.v1': '[]'});
      expect((await store.load()).outlooks, isEmpty);
    });
  });
}
