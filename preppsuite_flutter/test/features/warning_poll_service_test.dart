import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show Value;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:preppsuite_flutter/features/warnings/application/bbk_client.dart';
import 'package:preppsuite_flutter/features/warnings/application/meteoalarm_client.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_service.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_status_store.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_providers.dart'
    show warningsInForce;
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixture_http_client.dart';

/// Serves bodies in small pieces and counts how much of MeteoAlarm was
/// actually taken, which is the whole point of the head check.
class _ChunkedClient extends http.BaseClient {
  _ChunkedClient(this.bodies);

  final Map<String, String> bodies;
  var meteoAlarmBytes = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = bodies[request.url.toString()];
    if (body == null) return http.StreamedResponse(const Stream.empty(), 404);
    final bytes = utf8.encode(body);
    final metered = request.url.host == 'feeds.meteoalarm.org';

    Stream<List<int>> chunks() async* {
      for (var at = 0; at < bytes.length; at += 512) {
        final piece = bytes.sublist(at, min(at + 512, bytes.length));
        if (metered) meteoAlarmBytes += piece.length;
        yield piece;
      }
    }

    return http.StreamedResponse(chunks(), 200, request: request);
  }
}

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  for (final sameTimestamp in [false, true]) {
    test(
      'an old acknowledgement leaves an escalation pending (same time: $sameTimestamp)',
      () async {
        final service = WarningPollService(database: db);
        final at = DateTime.now().toUtc();
        Future<void> put(String severity, DateTime sent) => db.upsertWarning(
          WarningsCompanion.insert(
            source: 'bbk',
            externalId: 'escalation',
            countryCode: 'DE',
            // Placed, so that it does not wait for a detail (#395).
            regionKey: const Value('NI'),
            severity: severity,
            eventType: 'Test',
            headline: 'Test',
            effective: sent,
            sent: sent,
            updatedAt: sent,
            notified: const Value(false),
          ),
        );
        await put('moderate', at);
        final before = await service.pendingNotifications(
          isRelevant: (_) => true,
        );
        expect(before, hasLength(1));
        await put(
          'extreme',
          sameTimestamp ? at : at.add(const Duration(minutes: 1)),
        );
        await service.markNotified(before);
        final after = await service.pendingNotifications(
          isRelevant: (_) => true,
        );
        expect(after.single.severity, 'extreme');
        await service.markNotified(after);
        expect(
          await service.pendingNotifications(isRelevant: (_) => true),
          isEmpty,
        );
      },
    );
  }

  final mowas = File('test/fixtures/bbk_mowas_sample.json').readAsStringSync();
  final dashboard = File(
    'test/fixtures/bbk_dashboard_sample.json',
  ).readAsStringSync();

  /// The captured MeteoAlarm feed, with its expiry moved to tomorrow.
  ///
  /// The file is a real feed and therefore carries real timestamps --
  /// `2026-08-15T17:00:00+00:00`. `poll` finishes by calling
  /// [AppDatabase.pruneExpiredWarnings], which deletes anything that
  /// expired more than thirty days ago, so a fixture this old is written
  /// and then removed again inside the same call: the warnings simply
  /// stop being there, and the test fails saying MeteoAlarm stored
  /// nothing.
  ///
  /// It happened exactly that way on 2026-09-15. The two tests below had
  /// passed the evening before with under two hours to spare, because
  /// that is when the thirty-day cutoff crossed the fixture's expiry.
  /// Moving the date here rather than editing the file keeps the capture
  /// genuine and takes the clock out of it for good.
  ///
  /// The time the feed was built moves with it, for the same reason: a
  /// build from August is not a current state of the warnings (#490).
  final builtAt = _buildTime('build-1');
  final meteoalarm = File('test/fixtures/meteoalarm_germany_sample.xml')
      .readAsStringSync()
      .replaceAll(
        '2026-08-15T17:00:00+00:00',
        DateTime.now().toUtc().add(const Duration(days: 1)).toIso8601String(),
      )
      .replaceFirst('2026-08-14T09:35:49.797094Z', builtAt);

  const bbkBase = 'https://warnung.bund.de/api31';
  const meteoUrl =
      'https://feeds.meteoalarm.org/feeds/meteoalarm-legacy-atom-germany';

  /// Every BBK source answers; only mowas has content. That is the normal
  /// live shape — most of the six are usually empty.
  Map<String, String> allBbkSources({String mowasBody = ''}) => {
    for (final source in ['mowas', 'dwd', 'katwarn', 'biwapp', 'lhp', 'police'])
      '$bbkBase/$source/mapData.json': source == 'mowas' ? mowasBody : '[]',
  };

  WarningPollService service(Map<String, String> responses) {
    final client = FixtureHttpClient(responses);
    return WarningPollService(
      database: db,
      bbkClient: BbkClient(httpClient: client),
      meteoAlarmClient: MeteoAlarmClient(httpClient: client),
    );
  }

  test(
    'detail budget keeps regional warnings and still polls weather',
    () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime.now().toUtc();
      await db.upsertWarning(
        WarningsCompanion.insert(
          source: 'bbk',
          externalId: 'regional-only',
          countryCode: 'DE',
          regionKey: const Value('05334'),
          severity: 'moderate',
          eventType: 'Test',
          headline: 'Test',
          effective: now,
          sent: now,
          updatedAt: now,
          expires: Value(now.add(const Duration(days: 1))),
        ),
      );
      final requested = <String>[];
      final client = FixtureHttpClient({
        ...allBbkSources(mowasBody: mowas),
        meteoUrl: meteoalarm,
      }, onRequest: requested.add);
      final result = await WarningPollService(
        database: db,
        bbkClient: BbkClient(httpClient: client),
        meteoAlarmClient: MeteoAlarmClient(httpClient: client),
        detailBudget: Duration.zero,
      ).poll(countryCode: 'DE', kreisSchluessel: '05334');
      expect(result.complete, isFalse);
      expect(result.retired, 0);
      expect(requested, contains(meteoUrl));
      expect(
        requested.where(
          (url) => url.contains('/dashboard/') || url.contains('/warnings/'),
        ),
        isEmpty,
      );
      expect(
        (await db.watchAllWarnings().first).any(
          (w) => w.externalId == 'regional-only',
        ),
        isTrue,
      );
      final status = await const WarningPollStatusStore().load();
      expect(status.sourceComplete['meteoalarm'], isNotNull);
      expect(status.sourceComplete['bbk'], isNull);
    },
  );

  test('stores warnings from both feeds', () async {
    final result = await service({
      ...allBbkSources(mowasBody: mowas),
      meteoUrl: meteoalarm,
    }).poll(countryCode: 'DE');

    final stored = await db.watchAllWarnings().first;
    expect(stored.map((w) => w.source).toSet(), {'bbk', 'meteoalarm'});
    expect(result.fetched, stored.length);
    expect(result.complete, isTrue);
  });

  test('polling twice does not announce the same warning again', () async {
    // The property that keeps the channel worth listening to: the feeds
    // reissue unchanged warnings constantly.
    final responses = {
      ...allBbkSources(mowasBody: mowas),
      meteoUrl: meteoalarm,
    };

    final first = await service(responses).poll(countryCode: 'DE');
    final second = await service(responses).poll(countryCode: 'DE');

    expect(first.newsworthy, isNotEmpty);
    expect(second.newsworthy, isEmpty);
  });

  test('a country without a MeteoAlarm feed still polls BBK', () async {
    final result = await service(
      allBbkSources(mowasBody: mowas),
    ).poll(countryCode: 'DE');

    expect(result.fetched, greaterThan(0));
  });

  test('a non-German country does not hit the BBK feeds at all', () async {
    // BBK is Germany-only; asking it about Austria would be pointless
    // traffic against a public API.
    final requested = <String>[];
    final client = FixtureHttpClient({
      'https://feeds.meteoalarm.org/feeds/meteoalarm-legacy-atom-austria':
          meteoalarm,
    }, onRequest: requested.add);

    await WarningPollService(
      database: db,
      bbkClient: BbkClient(httpClient: client),
      meteoAlarmClient: MeteoAlarmClient(httpClient: client),
    ).poll(countryCode: 'AT');

    expect(requested.every((url) => !url.contains('warnung.bund.de')), isTrue);
  });

  test('a failing BBK source leaves warnings standing', () async {
    // The whole point of tracking completeness: an unreachable source
    // looks exactly like an empty one, and retiring on that would end
    // warnings that are still running.
    await service({
      ...allBbkSources(mowasBody: mowas),
    }).poll(countryCode: 'DE');
    final before = (await db.watchAllWarnings().first).length;

    // Now only one source answers — the rest 404.
    final result = await service({
      '$bbkBase/mowas/mapData.json': '[]',
    }).poll(countryCode: 'DE');

    expect(result.complete, isFalse);
    expect(result.retired, 0);
    expect(await db.watchAllWarnings().first, hasLength(before));
  });

  test('a broken MeteoAlarm feed does not cost the BBK warnings', () async {
    // MeteoAlarm is asked last, after BBK has been stored. A feed that
    // timed out or arrived cut off used to throw out of the whole poll,
    // so the run was reported as failed and the status never recorded —
    // although every German warning had arrived (#46).
    final result = await service({
      ...allBbkSources(mowasBody: mowas),
      meteoUrl: '<feed><entry>',
    }).poll(countryCode: 'DE');

    final stored = await db.watchAllWarnings().first;
    expect(stored.map((w) => w.source).toSet(), {'bbk'});
    expect(result.complete, isFalse);
  });

  group('status per feed (#92)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('MeteoAlarm down leaves the BBK current', () async {
      await service({
        ...allBbkSources(mowasBody: mowas),
        meteoUrl: '<feed><entry>',
      }).poll(countryCode: 'DE');

      final status = await const WarningPollStatusStore().load();
      expect(status.lastComplete, isNull);
      expect(status.currentAt('DE'), status.lastAttempt);
      expect(status.lagging('DE'), ['meteoalarm']);
    });

    test(
      'an HTTP error from MeteoAlarm is an outage, not an empty feed',
      () async {
        // The fixture client answers 404 for a URL it does not know.
        final result = await service({
          ...allBbkSources(mowasBody: mowas),
        }).poll(countryCode: 'DE');

        expect(result.complete, isFalse);
        final status = await const WarningPollStatusStore().load();
        expect(status.lagging('DE'), ['meteoalarm']);
      },
    );

    test('both answering makes the whole run current', () async {
      await service({
        ...allBbkSources(mowasBody: mowas),
        meteoUrl: meteoalarm,
      }).poll(countryCode: 'DE');

      final status = await const WarningPollStatusStore().load();
      expect(status.lastComplete, status.lastAttempt);
      expect(status.lagging('DE'), isEmpty);
    });
  });

  group('a feed that has not changed (#299)', () {
    final stamp = builtAt;
    final newer = _buildTime('build-2');
    late _ChunkedClient client;
    late WarningPollService poller;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      client = _ChunkedClient({
        ...allBbkSources(mowasBody: mowas),
        meteoUrl: meteoalarm,
      });
      poller = WarningPollService(
        database: db,
        bbkClient: BbkClient(httpClient: client),
        meteoAlarmClient: MeteoAlarmClient(httpClient: client),
      );
    });

    Future<WarningPollResult> pollAgain() {
      client.meteoAlarmBytes = 0;
      return poller.poll(countryCode: 'DE');
    }

    Future<int> stored() async => (await db.watchAllWarnings().first).length;

    test('is left after its head, and counts as answered', () async {
      await poller.poll(countryCode: 'DE');
      final whole = client.meteoAlarmBytes;
      final before = await stored();

      final again = await pollAgain();

      expect(client.meteoAlarmBytes, lessThan(whole));
      expect(client.meteoAlarmBytes, lessThanOrEqualTo(1024));
      expect(await stored(), before);
      expect(again.complete, isTrue);
      final status = await const WarningPollStatusStore().load();
      expect(status.lagging('DE'), isEmpty);
    });

    test('a new stamp reads it and stores what changed', () async {
      await poller.poll(countryCode: 'DE');
      final before = await stored();
      final identifier = RegExp(
        '<cap:identifier>([^<]+)<',
      ).firstMatch(meteoalarm)!.group(1)!;
      client.bodies[meteoUrl] = meteoalarm
          .replaceAll(stamp, newer)
          .replaceFirst(identifier, 'neue-meldung');

      await pollAgain();

      expect(await stored(), before + 1);
      expect(await const WarningPollStatusStore().feedStamp('germany'), newer);
    });

    test('a stamp from over an hour ago does not stand in for it', () async {
      await poller.poll(countryCode: 'DE');
      final whole = client.meteoAlarmBytes;
      await const WarningPollStatusStore().saveFeedStamp(
        'germany',
        stamp,
        now: DateTime.now().toUtc().subtract(const Duration(hours: 2)),
      );

      await pollAgain();

      expect(client.meteoAlarmBytes, whole);
    });

    test('a table that was emptied is filled again', () async {
      await poller.poll(countryCode: 'DE');
      final before = await stored();
      await db.delete(db.warnings).go();

      await pollAgain();

      expect(await stored(), before);
    });

    test('a feed that arrived broken leaves the stamp alone', () async {
      await poller.poll(countryCode: 'DE');
      client.bodies[meteoUrl] = meteoalarm
          .replaceAll(stamp, newer)
          .substring(0, 1500);

      final broken = await pollAgain();

      expect(broken.complete, isFalse);
      expect(await const WarningPollStatusStore().feedStamp('germany'), stamp);
    });

    test('each country has its own stamp', () async {
      const store = WarningPollStatusStore();
      await store.saveFeedStamp('germany', stamp);

      expect(await store.feedStamp('germany'), stamp);
      expect(await store.feedStamp('austria'), isNull);
    });

    test('the stamp is the feed\'s, not its first entry\'s', () {
      expect(meteoAlarmFeedStamp('<feed><updated>a</updated><entry>'), 'a');
      expect(meteoAlarmFeedStamp('<feed><entry><updated>b</updated>'), isNull);
      expect(meteoAlarmFeedStamp('<feed><title>Alerting'), isNull);
      expect(meteoAlarmFeedStamp('<feed><updated>2026-08'), isNull);
    });
  });

  test('a warning that drops out of a complete poll is ended', () async {
    await service({
      ...allBbkSources(mowasBody: mowas),
    }).poll(countryCode: 'DE');

    // MeteoAlarm answers too, with nothing in force: since #92 a feed that
    // is not there at all (the fixture client's 404) is an outage and
    // leaves the run incomplete.
    final result = await service({
      ...allBbkSources(mowasBody: '[]'),
      meteoUrl: _meteoFeed('build-1', []),
    }).poll(countryCode: 'DE');

    expect(result.complete, isTrue);
    expect(result.retired, greaterThan(0));
    final stored = await db.watchAllWarnings().first;
    expect(stored.every((w) => w.expires != null), isTrue);
  });

  test('the per-Kreis fetch is used when a region is known', () async {
    final requested = <String>[];
    final client = FixtureHttpClient({
      ...allBbkSources(mowasBody: mowas),
      '$bbkBase/dashboard/053340000000.json': dashboard,
    }, onRequest: requested.add);

    await WarningPollService(
      database: db,
      bbkClient: BbkClient(httpClient: client),
      meteoAlarmClient: MeteoAlarmClient(httpClient: client),
    ).poll(countryCode: 'DE', kreisSchluessel: '05334000');

    expect(requested, contains('$bbkBase/dashboard/053340000000.json'));
    final precise = (await db.watchAllWarnings().first).where(
      (w) => w.regionKey == '05334',
    );
    expect(precise, isNotEmpty);
  });

  test(
    'every followed additional district receives a precise BBK fetch',
    () async {
      final requested = <String>[];
      final client = FixtureHttpClient({
        ...allBbkSources(mowasBody: mowas),
        '$bbkBase/dashboard/053340000000.json': dashboard,
        '$bbkBase/dashboard/031010000000.json': dashboard,
      }, onRequest: requested.add);

      await WarningPollService(
        database: db,
        bbkClient: BbkClient(httpClient: client),
        meteoAlarmClient: MeteoAlarmClient(httpClient: client),
      ).poll(
        countryCode: 'DE',
        kreisSchluessel: '05334',
        extraKreisSchluessel: const ['03101', '05334'],
      );

      expect(requested, contains('$bbkBase/dashboard/053340000000.json'));
      expect(requested, contains('$bbkBase/dashboard/031010000000.json'));
    },
  );

  test('a warning the own district did not answer for once goes back to it '
      'from a followed district (#461)', () async {
    SharedPreferences.setMockInitialValues({});
    final quiet = _meteoFeed('build-1', []);
    Future<WarningPollResult> pollWith(Map<String, String> responses) =>
        service(responses).poll(
          countryCode: 'DE',
          kreisSchluessel: '05334',
          extraKreisSchluessel: const ['03101'],
        );
    Future<Set<String?>> keys() async => {
      for (final w in await db.watchAllWarnings().first) w.regionKey,
    };

    // The own district's dashboard is not there this time (404, which the
    // client throws for); the followed one lists the same warnings.
    final first = await pollWith({
      ...allBbkSources(),
      '$bbkBase/dashboard/031010000000.json': dashboard,
      meteoUrl: quiet,
    });
    expect(first.complete, isFalse);
    expect(await keys(), {'03101'});
    await db.markWarningsNotified(await db.watchAllWarnings().first);

    final second = await pollWith({
      ...allBbkSources(),
      '$bbkBase/dashboard/053340000000.json': dashboard,
      '$bbkBase/dashboard/031010000000.json': dashboard,
      meteoUrl: quiet,
    });
    expect(await keys(), {'05334'});
    expect(second.newsworthy, isEmpty);
    expect(
      (await db.watchAllWarnings().first).every((w) => w.notified),
      isTrue,
    );
  });

  test('a poll lets go of other places\' ended warnings after a day, '
      'and keeps the household\'s (#301)', () async {
    SharedPreferences.setMockInitialValues({});
    final ended = DateTime.now().toUtc().subtract(const Duration(days: 5));
    for (final (id, region) in [('own', '03101'), ('other', '09162')]) {
      await db.upsertWarning(
        WarningsCompanion.insert(
          source: 'bbk',
          externalId: id,
          countryCode: 'DE',
          regionKey: Value(region),
          severity: 'severe',
          eventType: 'Test',
          headline: 'Test',
          effective: ended,
          expires: Value(ended),
          sent: ended,
          updatedAt: ended,
        ),
      );
    }

    await service({
      ...allBbkSources(),
      meteoUrl: _meteoFeed('build-1', []),
    }).poll(
      countryCode: 'DE',
      regions: const WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '03101',
      ),
    );

    expect((await db.watchAllWarnings().first).map((w) => w.externalId), [
      'own',
    ]);
  });

  group('a warning that dropped out once (#250)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    final quiet = _meteoFeed('build-1', []);

    Future<WarningPollResult> pollWith(Map<String, String> responses) =>
        service(responses).poll(countryCode: 'DE', kreisSchluessel: '05334');

    Future<List<Warning>> district() async => [
      for (final w in await db.watchAllWarnings().first)
        if (w.regionKey == '05334') w,
    ];

    test('a district dashboard that does not answer keeps its warnings, '
        'and the nationwide sweep still ends the others', () async {
      await pollWith({
        ...allBbkSources(mowasBody: mowas),
        '$bbkBase/dashboard/053340000000.json': dashboard,
        meteoUrl: quiet,
      });
      expect(await district(), isNotEmpty);

      // The nationwide feed answers in full and empty; the district's own
      // dashboard is not there (the fixture client answers 404).
      final result = await pollWith({
        ...allBbkSources(mowasBody: '[]'),
        meteoUrl: quiet,
      });

      // Not everything was asked, and the poll says so (#371); what may
      // end still goes by what answered.
      expect(result.complete, isFalse);
      expect(
        (await district()).every((w) => w.expires == null),
        isTrue,
        reason: 'only the district knew them, and it did not answer',
      );
      final national = [
        for (final w in await db.watchAllWarnings().first)
          if (w.regionKey != '05334') w,
      ];
      expect(national, isNotEmpty);
      expect(national.every((w) => w.expires != null), isTrue);
    });

    test('an empty dashboard that does answer ends them', () async {
      await pollWith({
        ...allBbkSources(mowasBody: mowas),
        '$bbkBase/dashboard/053340000000.json': dashboard,
        meteoUrl: quiet,
      });

      await pollWith({
        ...allBbkSources(mowasBody: '[]'),
        '$bbkBase/dashboard/053340000000.json': '[]',
        meteoUrl: quiet,
      });

      expect((await district()).every((w) => w.expires != null), isTrue);
    });

    test('a warning ended here and back in the feed as it was is in force '
        'again, and not announced twice', () async {
      final responses = {...allBbkSources(mowasBody: mowas), meteoUrl: quiet};
      final first = await service(responses).poll(countryCode: 'DE');
      expect(first.newsworthy, isNotEmpty);
      await service(
        responses,
      ).markNotified(await db.watchAllWarnings().first);

      // One poll in which the source flickered: answered, but empty.
      await service({
        ...allBbkSources(mowasBody: '[]'),
        meteoUrl: quiet,
      }).poll(countryCode: 'DE');
      expect(
        (await db.watchAllWarnings().first).every((w) => w.expires != null),
        isTrue,
      );

      final back = await service(responses).poll(countryCode: 'DE');

      final stored = await db.watchAllWarnings().first;
      expect(stored, isNotEmpty);
      expect(stored.every((w) => w.expires == null), isTrue);
      expect(back.newsworthy, isEmpty);
      expect(stored.every((w) => w.notified), isTrue);
    });
  });

  group('the detail behind a warning (#177)', () {
    // The bomb disposal in Braunschweig on 2026-10-16, as the feeds carried
    // it: in the nationwide MoWaS map, in the district dashboard, and with
    // its CAP detail -- HTML line breaks and all -- behind both.
    const id = 'mow.DE-NI-BS-SE129-20261016-157-000';
    const title =
        'Entschärfung einer Weltkriegsbombe - Braunschweig Leiferde/Stöckheim';
    const sent = '2026-10-16T09:49:32+02:00';
    final mapData = jsonEncode([
      {
        'id': id,
        'version': 1,
        'startDate': sent,
        'severity': 'Minor',
        'type': 'Alert',
        'i18nTitle': {'de': title},
      },
    ]);
    final districtDashboard = jsonEncode([
      {
        'id': id,
        'sent': sent,
        'i18nTitle': {'de': title},
        'payload': {
          'data': {'severity': 'Minor', 'headline': title},
        },
      },
    ]);
    final detail = jsonEncode({
      'identifier': id,
      'sender': 'DE-NI-BS-SE129',
      'info': [
        {
          'language': 'DE',
          'description':
              'Im Bereich Braunschweig Leiferde/Stöckheim kommt es zu einer '
              'Entschärfung einer Weltkriegsbombe.<br/>Aus '
              'Sicherheitsgründen ist das Gebiet in einem Umkreis von 1000 '
              'Meter unverzüglich zu verlassen.',
          'instruction':
              'Meiden Sie das betroffene Gebiet.<br/>Verlassen Sie sofort '
              'das betroffene Gebiet.',
          'area': [
            {'areaDesc': 'Braunschweig Leiferde/Stöckheim'},
          ],
        },
      ],
    });
    const dashboardUrl = '$bbkBase/dashboard/031010000000.json';
    const detailUrl = '$bbkBase/warnings/$id.json';

    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<Warning> stored() async => (await db.warningsBySource('bbk'))[id]!;

    test(
      'the district pass keeps the text the nationwide pass fetched',
      () async {
        await service({
          ...allBbkSources(mowasBody: mapData),
          dashboardUrl: districtDashboard,
          detailUrl: detail,
        }).poll(countryCode: 'DE', kreisSchluessel: '03101');

        final warning = await stored();
        expect(warning.regionKey, '03101');
        expect(warning.areaDescription, 'Braunschweig Leiferde/Stöckheim');
        expect(
          warning.description,
          'Im Bereich Braunschweig Leiferde/Stöckheim kommt es zu einer '
          'Entschärfung einer Weltkriegsbombe.\nAus Sicherheitsgründen ist '
          'das Gebiet in einem Umkreis von 1000 Meter unverzüglich zu '
          'verlassen.',
        );
        expect(
          warning.instruction,
          'Meiden Sie das betroffene Gebiet.\n'
          'Verlassen Sie sofort das betroffene Gebiet.',
        );
      },
    );

    test('a detail that failed is asked for again on the next poll', () async {
      final feeds = {
        ...allBbkSources(mowasBody: mapData),
        dashboardUrl: districtDashboard,
      };
      await service(feeds).poll(countryCode: 'DE', kreisSchluessel: '03101');
      expect((await stored()).instruction, isNull);

      await service({
        ...feeds,
        detailUrl: detail,
      }).poll(countryCode: 'DE', kreisSchluessel: '03101');

      final warning = await stored();
      expect(warning.instruction, contains('Verlassen Sie sofort'));
      expect(warning.regionKey, '03101');
    });

    test('asking again is capped per poll', () async {
      final many = jsonEncode([
        for (var i = 0; i < 30; i++)
          {
            'id': 'mow.DE-NI-BS-SE129-20261016-157-${100 + i}',
            'startDate': sent,
            'severity': 'Minor',
            'i18nTitle': {'de': title},
          },
      ]);
      await service(allBbkSources(mowasBody: many)).poll(countryCode: 'DE');

      final asked = <String>[];
      final client = FixtureHttpClient(
        allBbkSources(mowasBody: many),
        onRequest: asked.add,
      );
      await WarningPollService(
        database: db,
        bbkClient: BbkClient(httpClient: client),
        meteoAlarmClient: MeteoAlarmClient(httpClient: client),
      ).poll(countryCode: 'DE');

      expect(
        asked.where((url) => url.contains('/warnings/')),
        hasLength(WarningPollService.detailRetriesPerPoll),
      );
    });
  });

  group('pendingNotifications', () {
    /// The captured feeds contain only `Minor` entries, so anything that
    /// has to be announced is written directly. Polling first and hoping
    /// for a severe warning would make these tests pass whether the filter
    /// worked or not.
    Future<void> storeWarning({
      required String externalId,
      String severity = 'severe',
      DateTime? expires,
    }) {
      return db.upsertWarning(
        WarningsCompanion.insert(
          source: 'bbk',
          externalId: externalId,
          countryCode: 'DE',
          severity: severity,
          eventType: 'Test',
          headline: 'Warnung $externalId',
          effective: DateTime.utc(2026),
          expires: Value(expires),
          sent: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
        ),
      );
    }

    test('minor warnings are never announced', () async {
      // Exactly what the captured feeds contain, which is also the normal
      // live case: most of what BBK carries is minor.
      await service({
        ...allBbkSources(mowasBody: mowas),
        meteoUrl: meteoalarm,
      }).poll(countryCode: 'DE');

      final pending = await service(
        {},
      ).pendingNotifications(isRelevant: (_) => true);

      expect(await db.watchAllWarnings().first, isNotEmpty);
      expect(pending, isEmpty);
    });

    test('a severe warning is announced', () async {
      await storeWarning(externalId: 'severe-1');

      final pending = await service(
        {},
      ).pendingNotifications(isRelevant: (_) => true);

      expect(pending.map((w) => w.externalId), ['severe-1']);
    });

    test('a level not given is announced like a moderate one (#308)', () async {
      await storeWarning(externalId: 'no-level', severity: 'unknown');

      final pending = await service(
        {},
      ).pendingNotifications(isRelevant: (_) => true);

      expect(pending.map((w) => w.externalId), ['no-level']);
    });

    test('an already expired warning is not announced', () async {
      await storeWarning(
        externalId: 'over',
        expires: DateTime.now().toUtc().subtract(const Duration(hours: 2)),
      );

      final pending = await service(
        {},
      ).pendingNotifications(isRelevant: (_) => true);

      expect(pending, isEmpty);
    });

    test('respects the relevance predicate', () async {
      await storeWarning(externalId: 'elsewhere');

      final pending = await service(
        {},
      ).pendingNotifications(isRelevant: (_) => false);

      expect(pending, isEmpty);
    });

    test('an announced warning is not offered twice', () async {
      await storeWarning(externalId: 'severe-1');
      final poller = service({});

      final first = await poller.pendingNotifications(isRelevant: (_) => true);
      await poller.markNotified(first);
      final second = await poller.pendingNotifications(isRelevant: (_) => true);

      expect(first, hasLength(1));
      expect(second, isEmpty);
    });
  });

  // The foreground timer and the Android background worker, each with its
  // own connection to the same file, both read the pending rows before
  // either marked them, and both rang (#463).
  group('two polls announcing at once (#463)', () {
    late Directory dir;
    late AppDatabase other;
    const filter = WarningRegionFilter(countryCode: 'DE');

    setUp(() async {
      await db.close();
      dir = await Directory.systemTemp.createTemp('warning_claim_');
      final file = File('${dir.path}/app.sqlite');
      db = AppDatabase.forTesting(NativeDatabase(file));
      other = AppDatabase.forTesting(NativeDatabase(file));
      final at = DateTime.utc(2026);
      for (final id in ['severe-1', 'severe-2']) {
        await db.upsertWarning(
          WarningsCompanion.insert(
            source: 'bbk',
            externalId: id,
            countryCode: 'DE',
            regionKey: const Value('NI'),
            severity: 'severe',
            eventType: 'Test',
            headline: 'Warnung $id',
            effective: at,
            sent: at,
            updatedAt: at,
          ),
        );
      }
    });
    tearDown(() async {
      await other.close();
      await dir.delete(recursive: true);
    });

    test('show each warning once', () async {
      final foreground = WarningPollService(database: db);
      final background = WarningPollService(database: other);
      final inForeground = await foreground.pendingNotifications(
        isRelevant: (_) => true,
      );
      final inBackground = await background.pendingNotifications(
        isRelevant: (_) => true,
      );
      expect(inForeground, hasLength(2));
      expect(inBackground, hasLength(2));

      final shown = <String>[];
      Future<void> show(Warning warning) async => shown.add(warning.externalId);
      // One after the other: in the app they are two isolates, and the
      // second claim waits for the first one's write lock.
      await foreground.announce(inForeground, filter: filter, show: show);
      await background.announce(inBackground, filter: filter, show: show);

      expect(shown..sort(), ['severe-1', 'severe-2']);
      expect(
        await foreground.pendingNotifications(isRelevant: (_) => true),
        isEmpty,
      );
    });

    test('an escalation written in between stays pending', () async {
      final foreground = WarningPollService(database: db);
      final pending = await foreground.pendingNotifications(
        isRelevant: (_) => true,
      );
      // The other poll rewrites one of them a level up, same timestamp.
      final at = DateTime.utc(2026);
      await other.upsertWarning(
        WarningsCompanion.insert(
          source: 'bbk',
          externalId: 'severe-1',
          countryCode: 'DE',
          regionKey: const Value('NI'),
          severity: 'extreme',
          eventType: 'Test',
          headline: 'Warnung severe-1',
          effective: at,
          sent: at,
          updatedAt: at,
        ),
      );

      final shown = await foreground.announce(
        pending,
        filter: filter,
        show: (_) async {},
      );

      expect(shown.map((w) => w.externalId), ['severe-2']);
      expect(
        (await foreground.pendingNotifications(
          isRelevant: (_) => true,
        )).map((w) => w.externalId),
        ['severe-1'],
      );
    });

    test('a notification that fails is given back', () async {
      final foreground = WarningPollService(database: db);
      final pending = await foreground.pendingNotifications(
        isRelevant: (_) => true,
      );
      var calls = 0;

      await expectLater(
        foreground.announce(
          pending,
          filter: filter,
          show: (_) async {
            if (calls++ == 1) throw StateError('no channel');
          },
        ),
        throwsStateError,
      );

      // The first was shown and stays told; the one that failed is
      // pending again.
      expect(
        await foreground.pendingNotifications(isRelevant: (_) => true),
        hasLength(1),
      );
    });
  });

  // In 3.1.0 a poll booked everything pending as told and only then showed
  // it, one after the other: whatever ended the app in between lost the
  // rest for good (#479).
  group('a poll that is ended while it announces (#479)', () {
    late Directory dir;
    late File file;
    const filter = WarningRegionFilter(countryCode: 'DE');
    final start = DateTime.utc(2026, 12, 23, 6);
    final lapsed = start.add(AppDatabase.warningClaimHoldsFor);

    WarningsCompanion row(
      String id, {
      String severity = 'extreme',
      bool notified = false,
    }) => WarningsCompanion.insert(
      source: 'bbk',
      externalId: id,
      countryCode: 'DE',
      regionKey: const Value('NI'),
      severity: severity,
      eventType: 'Test',
      headline: 'Warnung $id',
      effective: DateTime.utc(2026),
      sent: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      notified: Value(notified),
    );

    /// The app as it is started again: its own connection to the file.
    WarningPollService startedAgain({required DateTime at}) {
      final again = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(again.close);
      return WarningPollService(database: again, now: () => at);
    }

    setUp(() async {
      await db.close();
      dir = await Directory.systemTemp.createTemp('warning_ended_');
      addTearDown(() => dir.delete(recursive: true));
      file = File('${dir.path}/app.sqlite');
      db = AppDatabase.forTesting(NativeDatabase(file));
      for (var i = 1; i <= 5; i++) {
        await db.upsertWarning(row('extreme-$i'));
      }
    });

    test('loses none of the warnings it had not shown', () async {
      final service = WarningPollService(database: db, now: () => start);
      final pending = await service.pendingNotifications(
        isRelevant: (_) => true,
      );
      final shown = <String>[];
      final ended = Completer<void>();
      unawaited(
        service.announce(
          pending,
          filter: filter,
          show: (warning) async {
            if (shown.length == 1) {
              ended.complete();
              // Nothing comes back from here: the process is gone.
              return Completer<void>().future;
            }
            shown.add(warning.externalId);
          },
        ),
      );
      await ended.future;

      final atOnce = await startedAgain(
        at: start,
      ).pendingNotifications(isRelevant: (_) => true);
      expect(atOnce, hasLength(3), reason: 'only the one under way is held');

      final later = await startedAgain(
        at: lapsed,
      ).pendingNotifications(isRelevant: (_) => true);
      expect(shown, ['extreme-1']);
      expect(later.map((w) => w.externalId), [
        for (var i = 2; i <= 5; i++) 'extreme-$i',
      ]);

      // And the next poll shows exactly those, and is done.
      final next = startedAgain(at: lapsed);
      await next.announce(
        later,
        filter: filter,
        show: (warning) async => shown.add(warning.externalId),
      );
      expect(shown, [for (var i = 1; i <= 5; i++) 'extreme-$i']);
      expect(
        await next.pendingNotifications(isRelevant: (_) => true),
        isEmpty,
      );
    });

    test(
      'a claim from a clock that was ahead does not hold for ever',
      () async {
        // Claimed at 2030, then the clock is put right: measured as it
        // stands, the claim would have ended in four years.
        final ahead = DateTime.utc(2030);
        final pending = await db.unnotifiedWarnings(now: ahead);
        expect(
          await db.claimWarningsForNotification(pending, now: ahead),
          hasLength(5),
        );

        expect(await db.unnotifiedWarnings(now: ahead), isEmpty);
        expect(await db.unnotifiedWarnings(now: start), hasLength(5));
        // A second or two is the same clock being trimmed.
        expect(
          await db.unnotifiedWarnings(
            now: ahead.subtract(const Duration(seconds: 2)),
          ),
          isEmpty,
        );
      },
    );

    test('a notification that never answers holds up nobody else', () async {
      final service = WarningPollService(
        database: db,
        now: () => start,
        showTimeout: const Duration(milliseconds: 50),
      );
      final late = Completer<void>();
      final shown = <String>[];
      final pending = await service.pendingNotifications(
        isRelevant: (_) => true,
      );

      await expectLater(
        service.announce(
          pending,
          filter: filter,
          show: (warning) {
            if (warning.externalId == 'extreme-2') return late.future;
            shown.add(warning.externalId);
            return Future.value();
          },
        ),
        throwsA(isA<TimeoutException>()),
      );
      expect(shown, ['extreme-1', 'extreme-3', 'extreme-4', 'extreme-5']);

      // It went up after all, so it is not shown a second time.
      late.complete();
      await pumpEventQueue();
      expect(
        await service.pendingNotifications(isRelevant: (_) => true),
        isEmpty,
      );
      expect((await db.findWarning('bbk', 'extreme-2'))!.notified, isTrue);
    });

    test('a plugin that answers nothing is not waited for each time', () async {
      final service = WarningPollService(
        database: db,
        now: () => start,
        showTimeout: const Duration(milliseconds: 20),
      );
      var calls = 0;
      await expectLater(
        service.announce(
          await service.pendingNotifications(isRelevant: (_) => true),
          filter: filter,
          show: (_) {
            calls++;
            return Completer<void>().future;
          },
        ),
        throwsA(isA<TimeoutException>()),
      );
      expect(calls, 2);
      expect(await db.unnotifiedWarnings(now: start), hasLength(3));
      expect(await db.unnotifiedWarnings(now: lapsed), hasLength(5));
    });

    test('one that fails costs only itself', () async {
      final service = WarningPollService(database: db, now: () => start);
      await expectLater(
        service.announce(
          await service.pendingNotifications(isRelevant: (_) => true),
          filter: filter,
          show: (warning) async {
            if (warning.externalId == 'extreme-1') throw StateError('no icon');
          },
        ),
        throwsStateError,
      );
      expect(
        (await db.unnotifiedWarnings(now: start)).map((w) => w.externalId),
        ['extreme-1'],
      );
    });

    test('a locked database costs one message, not the rest (#553)', () async {
      final locked = _LockedAtTimes(file);
      addTearDown(locked.close);
      final service = WarningPollService(database: locked, now: () => start);
      final pending = await service.pendingNotifications(
        isRelevant: (_) => true,
      );
      Future<List<String>> announce() async {
        final shown = <String>[];
        await expectLater(
          service.announce(
            pending,
            filter: filter,
            show: (warning) async => shown.add(warning.externalId),
          ),
          throwsStateError,
        );
        return shown;
      }

      locked.failures = 1;
      expect(await announce(), hasLength(4));
      // Locked for good: not five seconds for each of what may be dozens.
      locked
        ..failures = 99
        ..asked = 0;
      expect(await announce(), isEmpty);
      expect(locked.asked, 2);
    });

    test('the most severe goes first', () async {
      await db.upsertWarning(row('a-moderate', severity: 'moderate'));
      await db.upsertWarning(row('b-severe', severity: 'severe'));
      final service = WarningPollService(database: db, now: () => start);
      final shown = await service.announce(
        await service.pendingNotifications(isRelevant: (_) => true),
        filter: filter,
        show: (_) async {},
      );
      expect(shown.map((w) => w.severity), [
        ...List.filled(5, 'extreme'),
        'severe',
        'moderate',
      ]);
    });

    test('a rise in level while one is going up is not held back', () async {
      await db.upsertWarnings([row('rising', severity: 'severe')]);
      final service = WarningPollService(database: db, now: () => start);
      final pending = [
        for (final warning in await service.pendingNotifications(
          isRelevant: (_) => true,
        ))
          if (warning.externalId == 'rising') warning,
      ];
      await service.announce(
        pending,
        filter: filter,
        // The other poll stores the higher level just now.
        show: (_) => db.upsertWarnings([row('rising')]),
      );

      final after = await db.findWarning('bbk', 'rising');
      expect(after!.severity, 'extreme');
      expect(after.notified, isFalse, reason: 'nobody was told of this one');
      expect(after.claimedAt, isNull);
      expect(
        (await db.unnotifiedWarnings(
          now: start,
        )).map((w) => w.externalId),
        contains('rising'),
      );
    });

    test('what another poll announced since it was read stays told', () async {
      // Both polls read the feed before either wrote. The first stores,
      // shows and books; the second still thinks the warning is new.
      final service = WarningPollService(database: db, now: () => start);
      await service.announce(
        await service.pendingNotifications(isRelevant: (_) => true),
        filter: filter,
        show: (_) async {},
      );
      await db.upsertWarnings([row('extreme-1'), row('extreme-6')]);

      expect(
        (await db.unnotifiedWarnings(now: start)).map((w) => w.externalId),
        ['extreme-6'],
      );

      // And one it is showing at this moment stays its.
      final open = await db.unnotifiedWarnings(now: start);
      await db.claimWarningsForNotification(open, now: start);
      await db.upsertWarnings([row('extreme-6')]);
      expect(await db.unnotifiedWarnings(now: start), isEmpty);
    });

    test('two isolates at the same moment show each warning once', () async {
      await db.close();
      void waiting(dynamic raw) =>
          // ignore: avoid_dynamic_calls
          raw.execute('PRAGMA busy_timeout = 5000');
      final databases = [
        for (var i = 0; i < 2; i++)
          _AsksAgain(NativeDatabase.createInBackground(file, setup: waiting)),
      ];
      await databases.first.upsertWarnings([
        for (var i = 6; i <= 30; i++) row('extreme-$i'),
      ]);
      final shown = <String>[];
      final services = [
        for (final database in databases)
          WarningPollService(database: database, now: () => start),
      ];
      final pending = [
        for (final service in services)
          await service.pendingNotifications(isRelevant: (_) => true),
      ];
      await Future.wait([
        for (final (i, service) in services.indexed)
          service.announce(
            pending[i],
            filter: filter,
            show: (warning) async {
              await Future<void>.delayed(const Duration(milliseconds: 1));
              shown.add(warning.externalId);
            },
          ),
      ]);

      expect(shown, hasLength(30));
      expect(shown.toSet(), hasLength(30));
      expect(await databases.first.unnotifiedWarnings(now: lapsed), isEmpty);
      for (final database in databases) {
        await database.close();
      }
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });
  });

  group('a warning that names no place, without its detail (#395)', () {
    // A DWD warning as the nationwide map carries it: no Land in the id,
    // and nothing else until the detail is read.
    const id =
        'dwdmap.2.49.0.0.276.0.DWD.PVW.1795681620000.'
        '9690190b-af72-47aa-b370-0036c57d2679.MUL';
    final sent = DateTime.now().toUtc().subtract(const Duration(minutes: 2));
    final mapData = jsonEncode([
      {
        'id': id,
        'version': 22,
        'startDate': sent.toIso8601String(),
        'severity': 'Severe',
        'type': 'Alert',
        'i18nTitle': {'de': 'Amtliche UNWETTERWARNUNG vor SCHNEEFALL'},
      },
    ]);
    final detail = jsonEncode({
      'identifier': id,
      'sender': 'dwd-sender',
      'msgType': 'Alert',
      'info': [
        {
          'language': 'de-DE',
          'event': 'SCHNEEFALL',
          'headline': 'Amtliche UNWETTERWARNUNG vor SCHNEEFALL',
          'description': 'Es tritt oberhalb 800 m Schneefall auf.',
          'area': [
            {'areaDesc': 'Gemeinde Mittenwald, Gemeinde Krün'},
          ],
        },
      ],
    });
    Map<String, String> feeds({bool withDetail = false}) => {
      for (final source in [
        'mowas',
        'dwd',
        'katwarn',
        'biwapp',
        'lhp',
        'police',
      ])
        '$bbkBase/$source/mapData.json': source == 'dwd' ? mapData : '[]',
      if (withDetail) '$bbkBase/warnings/$id.json': detail,
    };

    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<List<Warning>> pending() =>
        service({}).pendingNotifications(isRelevant: (_) => true);

    test('waits for it rather than going to the whole country', () async {
      // The detail request fails: the fixture client answers 404.
      await service(feeds()).poll(countryCode: 'DE');

      final stored = (await db.warningsBySource('bbk'))[id]!;
      expect(stored.regionKey, isNull);
      expect(stored.areaDescription, isNull);
      expect(await pending(), isEmpty);
    });

    test('and is announced once the next poll brings it', () async {
      await service(feeds()).poll(countryCode: 'DE');
      expect(await pending(), isEmpty);

      await service(feeds(withDetail: true)).poll(countryCode: 'DE');

      final waiting = await pending();
      expect(waiting.map((w) => w.externalId), [id]);
      expect(waiting.single.areaDescription, contains('Mittenwald'));
    });

    test('not for longer than half an hour', () async {
      await service(feeds()).poll(countryCode: 'DE');
      final stored = (await db.warningsBySource('bbk'))[id]!;
      await db.upsertWarning(
        stored
            .copyWith(
              updatedAt: DateTime.now().toUtc().subtract(
                WarningPollService.unplacedDetailWait,
              ),
            )
            .toCompanion(false),
      );

      expect((await pending()).map((w) => w.externalId), [id]);
    });

    test('a warning whose id names its Land does not wait', () async {
      await db.upsertWarning(
        WarningsCompanion.insert(
          source: 'bbk',
          externalId: 'mow.DE-NI-BS-SE129-20261016-157-000',
          countryCode: 'DE',
          regionKey: const Value('NI'),
          severity: 'severe',
          eventType: 'Test',
          headline: 'Test',
          effective: sent,
          sent: sent,
          updatedAt: DateTime.now().toUtc(),
        ),
      );

      expect(await pending(), hasLength(1));
    });
  });

  group('a MeteoAlarm version the feed no longer has (#395)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    // To the second, as the feed has it and the database keeps it.
    final now = DateTime.fromMillisecondsSinceEpoch(
      DateTime.now().millisecondsSinceEpoch ~/ 1000 * 1000,
      isUtc: true,
    );
    // The live shape of 2026-11-26: the DWD replaced a moderate snowfall
    // warning for Passau with a minor one, under a new identifier, and the
    // old one left the feed.
    final snowfall = _meteoEntry(
      identifier: '2.49.0.0.276.0.DWD.PVW.1795610940000.3c94f30c.MUL',
      area: 'Kreis und Stadt Passau',
      event: 'snowfall',
      severity: 'Moderate',
      sent: now.subtract(const Duration(hours: 20)),
      expires: now.add(const Duration(hours: 14)),
    );
    final lighter = _meteoEntry(
      identifier: '2.49.0.0.276.0.DWD.PVW.1795681620000.f49c40a9.MUL',
      area: 'Kreis und Stadt Passau',
      event: 'light snowfall',
      severity: 'Minor',
      messageType: 'Update',
      sent: now.subtract(const Duration(minutes: 5)),
      expires: now.add(const Duration(hours: 15)),
    );

    Future<WarningPollResult> pollWith(
      String feed, {
      String country = 'DE',
    }) => service({
      ...allBbkSources(),
      meteoUrl: feed,
      'https://feeds.meteoalarm.org/feeds/meteoalarm-legacy-atom-austria': feed,
    }).poll(countryCode: country);

    Future<List<String>> inForce() async => [
      for (final w in await warningsInForce(db.watchActiveWarnings()).first)
        if (w.source == 'meteoalarm') w.eventType,
    ];

    test('ends once a feed read to its end does not have it', () async {
      await pollWith(_meteoFeed('build-1', [snowfall]));
      expect(await inForce(), ['snowfall']);

      final result = await pollWith(_meteoFeed('build-2', [lighter]));

      expect(await inForce(), ['light snowfall']);
      expect(result.retired, 1);
      // Ended, not deleted: it is still in the list, as over.
      final all = await db.warningsBySource('meteoalarm');
      expect(all, hasLength(2));

      // And what has ended keeps the end it has.
      final ended = all.values.singleWhere((w) => w.eventType == 'snowfall');
      final again = await pollWith(_meteoFeed('build-3', [lighter]));
      expect(again.retired, 0);
      final still = (await db.warningsBySource('meteoalarm')).values
          .singleWhere((w) => w.eventType == 'snowfall');
      expect(still.expires, ended.expires);
    });

    test('a feed left after its head ends nothing', () async {
      await pollWith(_meteoFeed('build-1', [snowfall]));

      // The same build again: the feed is not read past its stamp, so it
      // says nothing about what is missing.
      await pollWith(_meteoFeed('build-1', [lighter]));

      expect(await inForce(), ['snowfall']);
    });

    test('a broken feed ends nothing', () async {
      await pollWith(_meteoFeed('build-1', [snowfall]));

      final result = await pollWith(
        _meteoFeed('build-2', [lighter]).substring(0, 600),
      );

      expect(result.complete, isFalse);
      expect(await inForce(), ['snowfall']);
    });

    test('back in the feed, it has its own end again', () async {
      await pollWith(_meteoFeed('build-1', [snowfall]));
      await pollWith(_meteoFeed('build-2', [lighter]));

      await pollWith(_meteoFeed('build-3', [snowfall, lighter]));

      expect(await inForce(), unorderedEquals(['snowfall', 'light snowfall']));
    });

    test('another country\'s feed ends nothing here', () async {
      await pollWith(_meteoFeed('build-1', [snowfall]));

      await pollWith(_meteoFeed('build-2', [lighter]), country: 'AT');

      final german = [
        for (final w in await warningsInForce(db.watchActiveWarnings()).first)
          if (w.countryCode == 'DE') w.eventType,
      ];
      expect(german, ['snowfall']);
    });
  });

  // Any answer with status 200 used to count as the feed, whatever was in
  // it, and what it did not list was over (#490). Outside Germany there is
  // no other source.
  group('an answer that is not the current feed ends nothing (#490)', () {
    final now = DateTime.now().toUtc();
    const austria =
        'https://feeds.meteoalarm.org/feeds/meteoalarm-legacy-atom-austria';

    String entry({String identifier = 'AT.1', String? sent}) {
      final at = now.subtract(const Duration(hours: 1));
      final whole = _meteoEntry(
        identifier: identifier,
        area: 'Wien',
        areaCode: 'AT001',
        event: 'storm',
        severity: 'Severe',
        sent: at,
        expires: now.add(const Duration(hours: 10)),
      );
      return sent == null
          ? whole
          : whole.replaceFirst(
              '<cap:sent>${at.toIso8601String()}</cap:sent>',
              sent,
            );
    }

    Future<WarningPollResult> pollWith(String body) =>
        service({austria: body}).poll(countryCode: 'AT');

    Future<List<String>> inForce() async => [
      for (final w in await warningsInForce(db.watchActiveWarnings()).first)
        w.externalId,
    ];

    Future<DateTime?> current() async =>
        (await const WarningPollStatusStore().load()).currentAt('AT');

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final first = await pollWith(_meteoFeed('build-1', [entry()]));
      expect(first.complete, isTrue);
      expect(await inForce(), ['AT.1#AT001']);
      expect(await current(), isNotNull);
      // Without the first poll's own time, so that what a second one
      // writes is visible.
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('warningPollLastComplete.meteoalarm');
      await prefs.remove('warningPollLastComplete');
    });

    final threeDaysOld = now.subtract(const Duration(days: 3));
    final unusable = {
      'a page that is well-formed XML':
          '<?xml version="1.0"?><html xmlns="http://www.w3.org/1999/xhtml">'
          '<head><title>Maintenance</title></head><body><p>Back soon</p>'
          '</body></html>',
      'a page that is well-formed XML and has a time of its own':
          '<page><updated>${now.toIso8601String()}</updated></page>',
      'a feed in another version of CAP': _meteoFeed('build-2', [
        entry(),
      ], capVersion: '1.3'),
      'an empty feed built three days ago': _meteoFeed(
        threeDaysOld.toIso8601String(),
        [],
      ),
      'a feed without the time it was built':
          '<feed xmlns="http://www.w3.org/2005/Atom"></feed>',
      'a feed whose time cannot be read': _meteoFeed('yesterday', []),
      'an error as JSON': '{"error":"gone"}',
    };
    for (final MapEntry(key: name, value: body) in unusable.entries) {
      test(name, () async {
        final result = await pollWith(body);

        expect(await inForce(), ['AT.1#AT001']);
        expect(result.retired, 0);
        expect(result.complete, isFalse);
        expect(await current(), isNull);
      });
    }

    test('an entry without its time leaves the others and ends nothing, '
        'for as long as it is there', () async {
      final feed = _meteoFeed('build-2', [
        entry(identifier: 'AT.2'),
        entry(identifier: 'AT.3', sent: ''),
      ]);

      final result = await pollWith(feed);

      expect(await inForce(), unorderedEquals(['AT.1#AT001', 'AT.2#AT001']));
      expect(result.retired, 0);
      expect(result.complete, isFalse);
      expect(await current(), isNull);

      // The next poll leaves the feed after its head, because it is the
      // same build: it is not complete for that.
      final again = await pollWith(feed);
      expect(again.fetched, 0);
      expect(again.complete, isFalse);
      expect(await current(), isNull);

      // And once the entry is gone or mended, what is over ends.
      final mended = await pollWith(
        _meteoFeed('build-3', [entry(identifier: 'AT.2')]),
      );
      expect(mended.complete, isTrue);
      expect(await inForce(), ['AT.2#AT001']);
      expect(await current(), isNotNull);
    });

    test('an old feed still brings what it holds', () async {
      final result = await pollWith(
        _meteoFeed(
          now.subtract(const Duration(hours: 4)).toIso8601String(),
          [entry(identifier: 'AT.2')],
        ),
      );

      expect(await inForce(), unorderedEquals(['AT.1#AT001', 'AT.2#AT001']));
      expect(result.complete, isFalse);
      expect(await current(), isNull);
    });

    test('an empty feed built just now ends it', () async {
      final result = await pollWith(_meteoFeed('build-2', []));

      expect(await inForce(), isEmpty);
      expect(result.retired, 1);
      expect(result.complete, isTrue);
      expect(await current(), isNotNull);
    });

    test('a clock that is behind makes no feed an old one', () async {
      final result = await WarningPollService(
        database: db,
        meteoAlarmClient: MeteoAlarmClient(
          httpClient: FixtureHttpClient({austria: _meteoFeed('build-2', [])}),
        ),
        now: () => DateTime.utc(2020),
      ).poll(countryCode: 'AT');

      expect(result.complete, isTrue);
    });
  });

  group('an update of a warning that was announced (#395)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    final now = DateTime.fromMillisecondsSinceEpoch(
      DateTime.now().millisecondsSinceEpoch ~/ 1000 * 1000,
      isUtc: true,
    );

    Future<List<Warning>> pending() =>
        service({}).pendingNotifications(isRelevant: (_) => true);

    /// Announces whatever is pending, as the controller and the worker do.
    Future<List<Warning>> announce() async {
      final told = await pending();
      await service({}).markNotified(told);
      return told;
    }

    group('from MeteoAlarm', () {
      String icy({
        required String identifier,
        String event = 'significant icy surfaces',
        String severity = 'Moderate',
        String messageType = 'Alert',
        Duration sentAgo = Duration.zero,
        Duration startsIn = Duration.zero,
        Duration endsIn = const Duration(hours: 8),
      }) => _meteoEntry(
        identifier: '2.49.0.0.276.0.DWD.PVW.$identifier.MUL',
        area: 'Kreis Steinburg',
        areaCode: 'DE158',
        event: event,
        severity: severity,
        messageType: messageType,
        sent: now.subtract(sentAgo),
        onset: now.subtract(sentAgo).add(startsIn),
        expires: now.add(endsIn),
      );
      final first = icy(
        identifier: '1795662600000.1b0489cc',
        sentAgo: const Duration(hours: 3),
      );

      Future<void> pollWith(String stamp, List<String> entries) => service({
        ...allBbkSources(),
        meteoUrl: _meteoFeed(stamp, entries),
      }).poll(countryCode: 'DE');

      test('at the same level is not announced again', () async {
        await pollWith('build-1', [first]);
        expect(await announce(), hasLength(1));

        await pollWith('build-2', [
          icy(identifier: '1795681440000.63963189', messageType: 'Update'),
        ]);

        expect(await pending(), isEmpty);
        final stored = await db.warningsBySource('meteoalarm');
        expect(stored.values.every((w) => w.notified), isTrue);
      });

      test('nor is one that carries it on while it is in force', () async {
        await pollWith('build-1', [first]);
        await announce();

        await pollWith('build-2', [
          first,
          icy(
            identifier: '1795681440000.63963189',
            startsIn: const Duration(hours: 7),
            endsIn: const Duration(hours: 14),
          ),
        ]);

        expect(await pending(), isEmpty);
      });

      test('at a higher level it is', () async {
        await pollWith('build-1', [first]);
        await announce();

        await pollWith('build-2', [
          icy(
            identifier: '1795681440000.63963189',
            severity: 'Severe',
            messageType: 'Update',
          ),
        ]);

        expect((await pending()).single.severity, 'severe');
      });

      test('and so is another event, and one after a pause', () async {
        await pollWith('build-1', [first]);
        await announce();

        await pollWith('build-2', [
          first,
          icy(identifier: '1795681440000.63963189', event: 'fog'),
          icy(
            identifier: '1795681440000.7cef54ab',
            startsIn: const Duration(hours: 9),
            endsIn: const Duration(hours: 16),
          ),
        ]);

        expect(await pending(), hasLength(2));
      });

      test('one that was never announced does not stand in', () async {
        // Not marked as told: notifications off, or not relevant then.
        await pollWith('build-1', [first]);

        await pollWith('build-2', [
          icy(identifier: '1795681440000.63963189', messageType: 'Update'),
        ]);

        expect(
          (await pending()).map((w) => w.externalId),
          contains(startsWith('2.49.0.0.276.0.DWD.PVW.1795681440000')),
        );
      });
    });

    group('from the BBK, for the DWD', () {
      const before =
          'dwdmap.2.49.0.0.276.0.DWD.PVW.1795610940000.'
          '1dcc04fd-4c8e-4b67-a27c-9cf84911b6ec.MUL';
      const after =
          'dwdmap.2.49.0.0.276.0.DWD.PVW.1795681620000.'
          '9690190b-af72-47aa-b370-0036c57d2679.MUL';

      Map<String, String> feeds(
        String id, {
        String severity = 'Moderate',
        String? references,
      }) {
        final sent = id == before
            ? now.subtract(const Duration(hours: 20))
            : now.subtract(const Duration(minutes: 5));
        return {
          ...allBbkSources(mowasBody: '[]'),
          '$bbkBase/dwd/mapData.json': jsonEncode([
            {
              'id': id,
              'startDate': sent.toIso8601String(),
              'severity': severity,
              'type': references == null ? 'Alert' : 'Update',
              'i18nTitle': {'de': 'Amtliche WARNUNG vor SCHNEEFALL'},
            },
          ]),
          '$bbkBase/warnings/$id.json': jsonEncode({
            'identifier': id,
            'sender': 'dwd-sender',
            'msgType': references == null ? 'Alert' : 'Update',
            'references': ?references,
            'info': [
              {
                'language': 'de-DE',
                'event': 'SCHNEEFALL',
                'headline': 'Amtliche WARNUNG vor SCHNEEFALL',
                'severity': severity,
                'area': [
                  {'areaDesc': 'Gemeinde Mittenwald, Gemeinde Krün'},
                ],
              },
            ],
          }),
        };
      }

      const replacing = 'dwd-sender,$before,2026-11-25T12:49:00-00:00';

      test('the version its detail names is not announced again', () async {
        await service(feeds(before)).poll(countryCode: 'DE');
        expect(await announce(), hasLength(1));

        await service(
          feeds(after, references: replacing),
        ).poll(countryCode: 'DE');

        expect(await pending(), isEmpty);
        final stored = await db.warningsBySource('bbk');
        expect(stored[after]!.notified, isTrue);
        expect(stored[before]!.expires, isNotNull, reason: 'it left the map');
      });

      test('a higher level is', () async {
        await service(feeds(before)).poll(countryCode: 'DE');
        await announce();

        await service(
          feeds(after, severity: 'Severe', references: replacing),
        ).poll(countryCode: 'DE');

        expect((await pending()).map((w) => w.externalId), [after]);
      });

      test('nor does one name a version that was never told', () async {
        await service(feeds(before)).poll(countryCode: 'DE');

        await service(
          feeds(after, references: replacing),
        ).poll(countryCode: 'DE');

        expect(
          (await pending()).map((w) => w.externalId),
          containsAll([after]),
        );
      });
    });
  });
}

/// One MeteoAlarm entry in the live shape of 2026-11-26.
String _meteoEntry({
  required String identifier,
  required String area,
  required String event,
  required String severity,
  required DateTime sent,
  required DateTime expires,
  DateTime? onset,
  String areaCode = 'DE066',
  String messageType = 'Alert',
}) =>
    '''
  <entry>
    <cap:geocode>
      <valueName>EMMA_ID</valueName>
      <value>$areaCode</value>
    </cap:geocode>
    <cap:areaDesc>$area</cap:areaDesc>
    <cap:event>$event</cap:event>
    <cap:sent>${sent.toIso8601String()}</cap:sent>
    <cap:expires>${expires.toIso8601String()}</cap:expires>
    <cap:onset>${(onset ?? sent).toIso8601String()}</cap:onset>
    <cap:severity>$severity</cap:severity>
    <cap:message_type>$messageType</cap:message_type>
    <cap:identifier>$identifier</cap:identifier>
    <title>$severity $event warning issued for Germany - $area</title>
  </entry>''';

/// A whole MeteoAlarm feed of [entries], built at [stamp].
///
/// `build-3` is a build of a few seconds ago, later than `build-2` and the
/// same whenever it is asked for; anything else is written as it is.
String _meteoFeed(
  String stamp,
  List<String> entries, {
  String capVersion = '1.2',
}) =>
    '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom" xmlns:cap="urn:oasis:names:tc:emergency:cap:$capVersion">
  <updated>${_buildTime(stamp)}</updated>
${entries.join('\n')}
</feed>
''';

String _buildTime(String stamp) => stamp.startsWith('build-')
    ? _firstBuild
          .add(Duration(seconds: int.parse(stamp.substring(6))))
          .toIso8601String()
    : stamp;

final _firstBuild = DateTime.now().toUtc().subtract(const Duration(minutes: 5));

/// A database that asks again while another holds the lock (#554).
///
/// SQLite waits five seconds for a lock, but counts the pauses it meant to
/// make and not the time that went by. `flutter test` runs with the
/// profiler on, whose signals end each of these pauses under Linux at once:
/// the five seconds were over after 0.06, and one run in many failed with
/// "database is locked". Released builds have no profiler. What the test
/// expects stays as strict as it was: a step that failed has done nothing.
class _AsksAgain extends AppDatabase {
  _AsksAgain(super.executor) : super.forTesting();

  Future<T> _patiently<T>(Future<T> Function() step) async {
    final waited = Stopwatch()..start();
    while (true) {
      try {
        return await step();
      } on Object catch (error) {
        if (!'$error'.contains('database is locked') ||
            waited.elapsed > const Duration(seconds: 20)) {
          rethrow;
        }
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
    }
  }

  @override
  Future<List<Warning>> claimWarningsForNotification(
    List<Warning> pending, {
    required DateTime now,
  }) => _patiently(() => super.claimWarningsForNotification(pending, now: now));

  @override
  Future<void> confirmWarningNotifications(
    List<Warning> claimed, {
    required DateTime claimedAt,
  }) => _patiently(
    () => super.confirmWarningNotifications(claimed, claimedAt: claimedAt),
  );
}

/// A database that is locked when a warning is claimed, [failures] times.
class _LockedAtTimes extends AppDatabase {
  _LockedAtTimes(File file) : super.forTesting(NativeDatabase(file));

  var failures = 0;
  var asked = 0;

  @override
  Future<List<Warning>> claimWarningsForNotification(
    List<Warning> pending, {
    required DateTime now,
  }) {
    asked++;
    if (failures-- > 0) throw StateError('database is locked');
    return super.claimWarningsForNotification(pending, now: now);
  }
}
