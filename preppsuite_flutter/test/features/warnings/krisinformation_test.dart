import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/features/household/application/swedish_counties.dart';
import 'package:preppsuite_flutter/features/warnings/application/krisinformation_client.dart';
import 'package:preppsuite_flutter/features/warnings/application/meteoalarm_client.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_freshness.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_http.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_service.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_status_store.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_relevance.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_translations.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A message as `VmaAlertResponse` describes it, the identifier, headline,
/// area and times in the form the published ones have.
Map<String, Object?> _message({
  String identifier = 'SRCAP20260827211643I',
  String county = 'Västra Götalands län',
  String text = 'Kraftig rök från en industribrand. Gå inomhus.',
  String published = '2026-08-27T21:16:43+02:00',
  String? updated,
  String? event = 'Alert',
  Object? isTest = false,
}) => {
  'identifier': identifier,
  'pushMessage': text,
  'updated': updated ?? published,
  'published': published,
  'headline': 'Viktigt meddelande till allmänheten i $county',
  'preamble': text,
  'bodyText': '',
  'area': [
    {'type': 'County', 'description': county, 'coordinate': '13.1,59.7 0'},
  ],
  'web': null,
  'language': 'sv-SE',
  'event': event,
  'senderName': 'Sveriges Radio',
  'bodyLinks': null,
  'sourceID': 0,
  'isTest': isTest,
};

/// Sweden's messages to the public (#531).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  http.Response answer(Object? body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);

  KrisinformationClient client(
    FutureOr<http.Response> Function() respond, {
    List<Uri>? asked,
  }) => KrisinformationClient(
    httpClient: MockClient((request) async {
      asked?.add(request.url);
      return respond();
    }),
  );

  group('reading the answer', () {
    test('asks for the whole country and sends no place', () async {
      final asked = <Uri>[];
      await client(() => answer([]), asked: asked).fetchAll();

      expect(asked.single.host, 'api.krisinformation.se');
      expect(asked.single.path, '/v3/vmas');
      expect(asked.single.queryParameters, {
        'language': 'sv',
        'allCounties': 'true',
      });
    });

    test('a message has its text once, its time and its area', () async {
      final read = await client(() => answer([_message()])).fetchAll();

      expect(read.unreadable, 0);
      final message = read.messages.single;
      expect(message.identifier, 'SRCAP20260827211643I');
      expect(message.text, 'Kraftig rök från en industribrand. Gå inomhus.');
      expect(message.published, DateTime.utc(2026, 8, 27, 19, 16, 43));
      expect(message.areas, ['Västra Götalands län']);
      expect(message.sender, 'Sveriges Radio');
    });

    test('a body beyond the preamble is kept, in plain text', () async {
      final read = await client(
        () => answer([
          _message(text: 'Brand i Heden.')
            ..['bodyText'] = '<p>Stäng fönster.</p>',
        ]),
      ).fetchAll();

      expect(read.messages.single.text, 'Brand i Heden.\n\nStäng fönster.');
    });

    test('the earlier spelling of the names is read as well', () async {
      final read = await client(
        () => answer([
          {
            for (final MapEntry(:key, :value) in _message().entries)
              '${key[0].toUpperCase()}${key.substring(1)}': value,
          },
        ]),
      ).fetchAll();

      expect(read.messages.single.identifier, 'SRCAP20260827211643I');
      expect(read.unreadable, 0);
    });

    test('tests and exercises are left out, and are not unreadable', () async {
      final read = await client(
        () => answer([
          // As the service's own test answers had it, archived in 2024.
          _message(
            identifier: 'CAP-53e22f59-8ff8-4d15-a74c-84d18f789344',
            text: 'Test test',
            isTest: true,
          ),
          _message(identifier: 'SRCAP20261207140004E', county: 'Sverige'),
          _message(identifier: 'SRCAP20261207140004T', county: 'Sverige'),
          // The siren test, had neither of the two marks been set.
          _message(
            identifier: 'SRCAP20261207140004I',
            county: 'Sverige',
            text:
                'Idag kl 15.00 testas Signalen Viktigt meddelande via de '
                'utomhusaggregat (tyfoner) som finns i de flesta städer.',
          ),
        ]),
      ).fetchAll();

      expect(read.messages, isEmpty);
      expect(read.unreadable, 0);
    });

    test('a warning that speaks of a test is no test', () async {
      final read = await client(
        () => answer([
          _message(
            text:
                'Vattnet är förorenat. Koka vattnet tills nya tester är '
                'klara. Signalen Faran över ljuder när faran är över.',
          ),
        ]),
      ).fetchAll();

      expect(read.messages, hasLength(1));
    });

    test('an entry without identifier, time or words is counted', () async {
      final read = await client(
        () => answer([
          _message(),
          _message()..['identifier'] = null,
          _message()
            ..['updated'] = null
            ..['published'] = 'igår',
          _message()
            ..['headline'] = null
            ..['preamble'] = null
            ..['pushMessage'] = null,
          'något annat',
        ]),
      ).fetchAll();

      expect(read.messages, hasLength(1));
      expect(read.unreadable, 4);
    });

    test('more messages than anybody could read are not all read', () async {
      final read = await client(
        () => answer([
          for (var i = 0; i < krisinformationMaxMessages + 3; i++)
            _message(identifier: 'SRCAP${i}I'),
        ]),
      ).fetchAll();

      expect(read.messages, hasLength(krisinformationMaxMessages));
      expect(read.unreadable, 3);
    });

    test('anything that is not the list is no empty list', () async {
      await expectLater(
        client(() => answer([], 503)).fetchAll(),
        throwsA(isA<KrisinformationUnavailable>()),
      );
      await expectLater(
        client(() => answer({'message': 'ok'})).fetchAll(),
        throwsA(isA<KrisinformationNotAList>()),
      );
      await expectLater(
        client(() => http.Response('<html></html>', 200)).fetchAll(),
        throwsA(isA<KrisinformationNotAList>()),
      );
      await expectLater(
        client(
          () => http.Response.bytes(
            List.filled(warningResponseMaxBytes + 1, 32),
            200,
          ),
        ).fetchAll(),
        throwsA(isA<WarningResponseTooLarge>()),
      );
    });

    test('its page is opened only for an identifier of its own', () {
      const base =
          'https://www.krisinformation.se/aktuellt/'
          'viktigt-meddelande-till-allmanheten-vma/';
      expect(
        '${krisinformationPage('SRCAP20260827211643I')}',
        '${base}SRCAP20260827211643I',
      );
      expect('${krisinformationPage('../../annat?x=1')}', base);
    });
  });

  group('the county', () {
    test('is found in the words for the area', () {
      expect(swedishRegionKey(['Uppsala län']), 'SE-03');
      expect(
        swedishRegionKey(['Skåne län', 'Hallands län']),
        'SE-12,SE-13',
      );
      expect(
        swedishRegionKey(['Dorotea kommun (Västerbottens län)']),
        'SE-24',
      );
    });

    test('an area that names none makes it a message for everyone', () {
      expect(swedishRegionKey(['Sverige']), isNull);
      expect(swedishRegionKey(['Uppsala län', 'Mälaren']), isNull);
      expect(swedishRegionKey(['']), isNull);
      expect(swedishRegionKey([]), isNull);
    });
  });

  group('polling', () {
    late AppDatabase db;
    late List<Object?> list;
    late int status;
    late List<String> asked;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase.forTesting(NativeDatabase.memory());
      list = [];
      status = 200;
      asked = [];
    });
    tearDown(() => db.close());

    WarningPollService service({
      Future<http.Response> Function()? messages,
      Duration? networkBudget,
      int weatherStatus = 200,
    }) => WarningPollService(
      database: db,
      krisinformationClient: KrisinformationClient(
        httpClient: MockClient((_) async {
          asked.add('vma');
          return await messages?.call() ?? answer(list, status);
        }),
      ),
      meteoAlarmClient: MeteoAlarmClient(
        httpClient: MockClient((_) async {
          asked.add('weather');
          return http.Response(
            '<feed xmlns="http://www.w3.org/2005/Atom"><updated>'
            '${DateTime.now().toUtc().toIso8601String()}</updated></feed>',
            weatherStatus,
          );
        }),
      ),
      networkBudget: networkBudget,
    );

    WarningRegionFilter household([SwedishCounty? county]) =>
        WarningRegionFilter(countryCode: 'SE', ownRegionKey: county?.key);

    Future<List<String>> told(
      WarningPollService service,
      WarningRegionFilter filter,
    ) async {
      final shown = <String>[];
      await service.announce(
        await service.pendingNotifications(
          isRelevant: (w) => isWarningRelevant(warning: w, filter: filter),
        ),
        filter: filter,
        show: (warning) async => shown.add(warning.externalId),
      );
      return shown;
    }

    Future<Map<String, Warning>> stored() =>
        db.warningsBySource('krisinformation');

    SwedishCounty county(String name) =>
        swedishCounties.singleWhere((county) => county.name == name);

    test('only a Swedish household asks', () async {
      await service().poll(countryCode: 'NO');
      expect(asked, ['weather']);

      asked.clear();
      await service().poll(countryCode: 'SE');
      expect(asked, ['vma', 'weather']);
    });

    test('a message is a severe warning, in force until it is gone', () async {
      list = [_message()];
      await service().poll(countryCode: 'SE');

      final row = (await stored()).values.single;
      expect(row.countryCode, 'SE');
      expect(row.regionKey, 'SE-14');
      expect(row.severity, 'severe');
      expect(row.eventType, 'VMA');
      expect(row.description, contains('industribrand'));
      expect(row.areaDescription, 'Västra Götalands län');
      expect(row.expires, isNull);

      list = [];
      final result = await service().poll(countryCode: 'SE');
      expect(result.complete, isTrue);
      expect(result.retired, 1);
      expect((await stored()).values.single.expires, isNotNull);
    });

    test('it is announced once, to its county and to who named none', () async {
      list = [_message()];
      final first = service();
      await first.poll(countryCode: 'SE');
      expect(await told(first, household(county('Skåne län'))), isEmpty);
      expect(
        await told(first, household(county('Västra Götalands län'))),
        hasLength(1),
      );

      await first.poll(countryCode: 'SE');
      expect(await told(first, household()), isEmpty);
    });

    test('an update has its own identifier, is announced and ends the '
        'earlier one', () async {
      list = [_message()];
      final poll = service();
      await poll.poll(countryCode: 'SE');
      await told(poll, household());

      list = [
        _message(
          identifier: 'SRCAP20260827234500I',
          text: 'Röken driver norrut.',
          published: '2026-08-27T23:45:00+02:00',
          event: 'Update',
        ),
      ];
      await poll.poll(countryCode: 'SE');

      expect(await told(poll, household()), ['SRCAP20260827234500I']);
      final rows = await stored();
      expect(rows['SRCAP20260827211643I']!.expires, isNotNull);
      expect(rows['SRCAP20260827234500I']!.expires, isNull);
    });

    test('a new version under the same identifier brings its text', () async {
      list = [_message()];
      await service().poll(countryCode: 'SE');
      list = [
        _message(
          text: 'Nu gäller det även Backa.',
          updated: '2026-08-27T22:30:00+02:00',
        ),
      ];
      await service().poll(countryCode: 'SE');

      final row = (await stored()).values.single;
      expect(row.description, 'Nu gäller det även Backa.');
      expect(row.sent.toUtc(), DateTime.utc(2026, 8, 27, 20, 30));
    });

    test('a cancellation is an all-clear, in a German app too', () async {
      list = [_message(event: 'Cancel', text: 'Faran är över.')];
      await service().poll(countryCode: 'SE');

      final row = (await stored()).values.single;
      expect(row.isAllClear, isTrue);
      expect(
        row.titleIn('de', allClear: (title) => 'Entwarnung: $title'),
        startsWith('Entwarnung: Viktigt meddelande'),
      );
    });

    test('a failed answer ends nothing and is said to have failed', () async {
      list = [_message()];
      await service().poll(countryCode: 'SE');
      await Future<void>.delayed(const Duration(milliseconds: 5));

      status = 503;
      final result = await service().poll(countryCode: 'SE');

      expect(result.complete, isFalse);
      expect((await stored()).values.single.expires, isNull);
      final now = await const WarningPollStatusStore().load();
      expect(now.lagging('SE'), ['krisinformation']);
      expect(asked, ['vma', 'weather', 'vma', 'weather']);
    });

    test('an entry nobody can read ends nothing either', () async {
      list = [_message()];
      await service().poll(countryCode: 'SE');
      list = [_message()..['identifier'] = null];
      final result = await service().poll(countryCode: 'SE');

      expect(result.complete, isFalse);
      expect((await stored()).values.single.expires, isNull);
    });

    test('silence leaves the weather its half of a limited run', () async {
      final result = await service(
        messages: () => Completer<http.Response>().future,
        networkBudget: const Duration(milliseconds: 400),
      ).poll(countryCode: 'SE');

      expect(asked, ['vma', 'weather']);
      expect(result.complete, isFalse);
      final now = await const WarningPollStatusStore().load();
      expect(now.sourceComplete.keys, ['meteoalarm']);
    });
  });

  group('who it concerns', () {
    Warning warning(String? regionKey) {
      final at = DateTime.utc(2026, 8, 27);
      return Warning(
        source: 'krisinformation',
        externalId: 'SRCAP1I',
        countryCode: 'SE',
        regionKey: regionKey,
        severity: 'severe',
        eventType: 'VMA',
        headline: 'VMA',
        effective: at,
        sent: at,
        updatedAt: at,
        notified: false,
      );
    }

    WarningRelevance relevance(String? regionKey, String? own) =>
        warningRelevance(
          warning: warning(regionKey),
          filter: WarningRegionFilter(countryCode: 'SE', ownRegionKey: own),
        );

    test('the own county, one of several, another, the whole country', () {
      expect(relevance('SE-12', 'SE-12'), WarningRelevance.ownCounty);
      expect(relevance('SE-12,SE-13', 'SE-13'), WarningRelevance.ownCounty);
      expect(relevance('SE-12', 'SE-03'), WarningRelevance.otherRegion);
      expect(relevance(null, 'SE-03'), WarningRelevance.nationwide);
    });

    test('without a county, or with a German key left over, everything', () {
      for (final own in [null, '', '03101', 'SE-99']) {
        final filter = WarningRegionFilter(
          countryCode: 'SE',
          ownRegionKey: own,
          extraRegions: const [
            WarningRegion(kind: WarningRegionKind.kreis, value: '03101'),
          ],
        );
        expect(filter.hasAnyRegion, isFalse, reason: '$own');
        expect(
          isWarningRelevant(warning: warning('SE-12'), filter: filter),
          isTrue,
          reason: '$own',
        );
      }
    });

    test('another county is kept out of the banner, the own one is in it', () {
      List<Warning> banner(String own) => bannerWarnings(
        warnings: [warning('SE-12')],
        filter: WarningRegionFilter(countryCode: 'SE', ownRegionKey: own),
        now: DateTime.utc(2026, 8, 28),
      );
      expect(banner('SE-12'), hasLength(1));
      expect(banner('SE-03'), isEmpty);
    });
  });

  group('how old it is', () {
    final attempt = DateTime.utc(2026, 12, 27, 8);
    final earlier = DateTime.utc(2026, 12, 27, 6);
    final l10n = lookupAppLocalizations(const Locale('de'));

    test('as old as the older of the two feeds', () {
      for (final (vma, weather) in [(earlier, attempt), (attempt, earlier)]) {
        final status = WarningPollStatus(
          lastAttempt: attempt,
          sourceComplete: {'krisinformation': vma, 'meteoalarm': weather},
        );
        expect(status.currentAt('SE'), earlier);
        expect(
          warningFreshness(status, countryCode: 'SE', now: attempt).freshness,
          WarningFreshness.stale,
        );
      }
    });

    test('unknown until both have answered', () {
      final status = WarningPollStatus(
        lastAttempt: attempt,
        // From a version that only knew the weather.
        lastComplete: attempt,
        sourceComplete: {'meteoalarm': attempt},
      );
      expect(status.currentAt('SE'), isNull);
      expect(status.currentAt('NO'), attempt);
    });

    test('each feed that failed is named, without the BBK', () {
      List<String> texts(String country, Map<String, DateTime> answered) =>
          laggingFeedTexts(
            l10n,
            WarningPollStatus(lastAttempt: attempt, sourceComplete: answered),
            countryCode: country,
          );

      expect(
        texts('SE', {'krisinformation': earlier, 'meteoalarm': attempt}),
        [l10n.warningSourceLaggingKrisinformation],
      );
      expect(
        texts('SE', {'krisinformation': attempt, 'meteoalarm': earlier}),
        [l10n.warningSourceLaggingWeather],
      );
      expect(
        texts('SE', {'krisinformation': attempt, 'meteoalarm': attempt}),
        isEmpty,
      );
      expect(texts('SE', {'bbk': earlier}).join(), isNot(contains('BBK')));
      expect(texts('NO', {'meteoalarm': earlier}), isEmpty);
      expect(
        texts('DE', {'bbk': attempt, 'meteoalarm': earlier}),
        [l10n.warningSourceLaggingMeteoAlarm],
      );
    });
  });
}
