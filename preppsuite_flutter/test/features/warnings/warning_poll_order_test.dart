import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/features/warnings/application/bbk_client.dart';
import 'package:preppsuite_flutter/features/warnings/application/meteoalarm_client.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_background_worker.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_service.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_status_store.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_relevance.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What a poll has stored and announced when it is ended half way (#373,
/// #491). It used to read the text of every new warning in the country
/// before it stored one, and to announce after MeteoAlarm.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const filter = WarningRegionFilter(countryCode: 'DE', ownRegionKey: '03101');
  late AppDatabase db;
  late _Bbk bbk;
  late List<String> shown;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    bbk = _Bbk();
    shown = [];
  });
  tearDown(() => db.close());

  WarningPollService service({
    Duration detailBudget = const Duration(seconds: 80),
    Duration? networkBudget,
    Future<http.Response> Function()? meteoAlarm,
  }) => WarningPollService(
    database: db,
    bbkClient: BbkClient(httpClient: MockClient(bbk.answer)),
    meteoAlarmClient: MeteoAlarmClient(
      httpClient: MockClient((_) {
        bbk.requested.add('meteoalarm');
        return meteoAlarm?.call() ?? Future.value(http.Response('', 503));
      }),
    ),
    detailBudget: detailBudget,
    networkBudget: networkBudget,
  );

  Future<void> announce(WarningPollService service) async {
    final pending = await service.pendingNotifications(
      isRelevant: (w) => isWarningRelevant(warning: w, filter: filter),
    );
    await service.announce(
      pending,
      filter: filter,
      show: (warning) async => shown.add(warning.externalId),
    );
  }

  /// A poll as both callers run it.
  Future<WarningPollResult> poll(WarningPollService service) async {
    final result = await service.poll(
      countryCode: 'DE',
      kreisSchluessel: '03101',
      regions: filter,
      onStored: () => announce(service),
    );
    await announce(service);
    return result;
  }

  Future<Map<String, Warning>> stored() => db.warningsBySource('bbk');

  test('an extreme warning is announced before the last text and before '
      'MeteoAlarm', () async {
    bbk
      ..mowas.add(_entry('mow.DE-NI-BS-1', 'Extreme'))
      ..dwd.addAll([for (var i = 0; i < 119; i++) _entry('dwdmap.$i')]);
    final storedAt = <int, int>{};
    int? shownAt;
    bbk.onDetail = (count) async {
      storedAt[count] = (await stored()).length;
      if (shown.isNotEmpty) shownAt ??= count;
    };

    await poll(
      service(
        meteoAlarm: () async {
          expect(shown, ['mow.DE-NI-BS-1']);
          return http.Response('', 503);
        },
      ),
    );

    expect(storedAt[1], 1, reason: 'stored before its text was asked for');
    expect(storedAt.keys.last, 120);
    expect(storedAt[100], greaterThan(60), reason: 'stored batch by batch');
    expect(shownAt, 2, reason: 'announced before the next text');
    expect(await stored(), hasLength(120));
  });

  test('the own dashboard is asked before any text, and what it lists is '
      'read first', () async {
    bbk
      ..dwd.addAll([for (var i = 0; i < 40; i++) _entry('dwdmap.$i')])
      ..dashboards['03101'] = [
        for (var i = 0; i < 3; i++) _listed('dwd.own-$i', 'Moderate'),
      ];

    await poll(service());

    final texts = [
      for (final (i, path) in bbk.requested.indexed)
        if (path.contains('/warnings/')) i,
    ];
    final dashboard = bbk.requested.indexWhere(
      (p) => p.contains('/dashboard/'),
    );
    expect(dashboard, lessThan(texts.first));
    expect(
      [for (final i in texts.take(3)) bbk.requested[i].split('/').last]..sort(),
      ['dwd.own-0.json', 'dwd.own-1.json', 'dwd.own-2.json'],
    );
    expect(texts, hasLength(43), reason: 'each of them once');
    expect((await stored())['dwd.own-0']!.regionKey, '03101');
  });

  test('what names no place yet is in nobody\'s banner', () async {
    bbk.dwd.addAll([for (var i = 0; i < 20; i++) _entry('dwdmap.$i')]);
    bbk.onDetail = (_) async {
      expect(
        (await stored()).values.where((w) => w.regionKey == null),
        isEmpty,
      );
    };

    await poll(service());

    // The text says where: Passau, in Bavaria.
    expect((await stored()).values.map((w) => w.regionKey).toSet(), {'BY'});
    expect(shown, isEmpty);
  });

  test('without the time to read where they are for, they wait for the next '
      'poll and this one is incomplete', () async {
    // In force, and gone from the feed with the new ones in it: one of
    // those may be its new version.
    bbk.dwd.add(_entry('dwdmap.old'));
    await poll(service());
    expect((await stored())['dwdmap.old']!.expires, isNull);

    bbk.dwd
      ..clear()
      ..addAll([_entry('dwdmap.new'), _entry('dwdmap.newer')]);
    bbk.mowas.add(_entry('mow.DE-NI-BS-1', 'Severe'));
    final short = await poll(service(detailBudget: Duration.zero));

    expect(short.complete, isFalse);
    expect(short.retired, 0);
    expect(
      (await stored()).keys,
      unorderedEquals(['dwdmap.old', 'mow.DE-NI-BS-1']),
    );
    expect(shown, ['mow.DE-NI-BS-1'], reason: 'placed by its id');

    final next = await poll(service());
    expect(next.retired, 1);
    expect((await stored()).keys, hasLength(4));
    expect((await stored())['dwdmap.old']!.expires, isNotNull);
    expect((await stored())['mow.DE-NI-BS-1']!.description, 'Text');
    expect(shown, ['mow.DE-NI-BS-1'], reason: 'told once');
  });

  test('an update of the DWD is not announced before its text says that it '
      'is one', () async {
    bbk.dashboards['03101'] = [_listed('dwd.first', 'Severe')];
    await poll(service());
    expect(shown, ['dwd.first']);

    bbk.dashboards['03101'] = [_listed('dwd.second', 'Severe')];
    bbk.references['dwd.second'] = 'dwd.first';
    await poll(service());

    expect(shown, ['dwd.first']);
    expect((await stored())['dwd.second']!.notified, isTrue);

    // And a higher level rings again, as soon as it is read.
    bbk.dashboards['03101'] = [_listed('dwd.third', 'Extreme')];
    bbk.references['dwd.third'] = 'dwd.second';
    await poll(service());
    expect(shown, ['dwd.first', 'dwd.third']);
  });

  test('a warning for the whole country does not wait behind the Land it was '
      'sent from', () async {
    bbk
      ..mowas.addAll([
        for (var i = 0; i < 30; i++) _entry('mow.DE-BY-M-$i', 'Severe'),
        _entry('mow.DE-NW-BN-SE030-1', 'Extreme'),
      ])
      ..areas['mow.DE-NW-BN-SE030-1'] = 'Deutschland';
    int? shownAt;
    bbk.onDetail = (count) async {
      if (shown.isNotEmpty) shownAt ??= count;
    };

    await poll(service());

    expect(shown, ['mow.DE-NW-BN-SE030-1']);
    expect(shownAt, 2);
  });

  test('a run that is ended leaves what it had, and the next one goes on '
      'from there', () async {
    bbk
      ..mowas.addAll([
        _entry('mow.DE-NI-BS-1', 'Extreme'),
        _entry('mow.DE-NI-GF-1', 'Severe'),
      ])
      ..dwd.addAll([for (var i = 0; i < 60; i++) _entry('dwdmap.$i')]);
    // Nothing answers any more from the thirtieth text on.
    final ended = Completer<void>();
    bbk.onDetail = (count) {
      if (count < 30) return Future.value();
      if (!ended.isCompleted) ended.complete();
      return Completer<void>().future;
    };
    unawaited(poll(service()));
    await ended.future;
    await pumpEventQueue();

    expect(shown, ['mow.DE-NI-BS-1', 'mow.DE-NI-GF-1']);
    expect((await stored()).length, 2 + 16);

    bbk.onDetail = null;
    await poll(service());
    expect(await stored(), hasLength(62));
    expect(shown, ['mow.DE-NI-BS-1', 'mow.DE-NI-GF-1']);
  });

  test('a notification that fails on the way costs the poll nothing', () async {
    bbk.mowas.add(_entry('mow.DE-NI-BS-1', 'Extreme'));
    final poller = service();
    var calls = 0;

    final result = await poller.poll(
      countryCode: 'DE',
      kreisSchluessel: '03101',
      regions: filter,
      onStored: () async {
        calls++;
        throw StateError('no channel');
      },
    );

    expect(calls, 1, reason: 'the caller tries once more at the end');
    expect(result.fetched, 1);
    expect((await stored())['mow.DE-NI-BS-1']!.description, 'Text');
    await announce(poller);
    expect(shown, ['mow.DE-NI-BS-1']);
  });

  test('a fraction of a second in the feed is no newer version', () async {
    bbk.dashboards['03101'] = [
      _listed('dwd.own', 'Moderate', sent: '2026-12-23T08:00:00.750+01:00'),
    ];
    await poll(service());
    final before = bbk.requested.length;
    await poll(service());

    // Six lists, the dashboard and MeteoAlarm; no text a second time.
    expect(bbk.requested.length - before, 8);
    expect((await stored())['dwd.own']!.regionKey, '03101');
  });

  group('in the seconds iOS gives a run (#491)', () {
    test('MeteoAlarm is not waited for beyond them', () async {
      final clock = Stopwatch()..start();
      final result = await poll(
        service(
          networkBudget: const Duration(milliseconds: 300),
          meteoAlarm: () => Completer<http.Response>().future,
        ),
      );

      expect(clock.elapsed, lessThan(const Duration(seconds: 5)));
      expect(result.complete, isFalse);
      final status = await const WarningPollStatusStore().load();
      expect(status.sourceComplete.keys, ['bbk']);
    });

    test('nor asked when they are over', () async {
      await poll(service(networkBudget: Duration.zero));
      expect(bbk.requested, isNot(contains('meteoalarm')));
    });

    test('nor is a district that does not answer', () async {
      bbk
        ..mowas.add(_entry('mow.DE-NI-BS-1', 'Extreme'))
        ..hangingDashboard = true;
      final clock = Stopwatch()..start();
      final result = await poll(
        service(detailBudget: const Duration(milliseconds: 300)),
      );

      expect(clock.elapsed, lessThan(const Duration(seconds: 5)));
      expect(result.complete, isFalse);
      expect(shown, ['mow.DE-NI-BS-1']);
    });

    test('nor is a text', () async {
      bbk
        ..mowas.add(_entry('mow.DE-NI-BS-1', 'Extreme'))
        ..onDetail = ((_) => Completer<void>().future);
      await poll(service(detailBudget: const Duration(milliseconds: 200)));

      // The household is told without it.
      expect(shown, ['mow.DE-NI-BS-1']);
      expect((await stored())['mow.DE-NI-BS-1']!.description, isNull);
    });

    test('the parts add up', () {
      final limited = backgroundWarningPollService(
        db,
        limited: true,
        spent: const Duration(seconds: 1),
      );
      expect(limited.detailBudget, const Duration(seconds: 11));
      expect(limited.networkBudget, const Duration(seconds: 18));
      // Storing, a notification that does not answer, the widget.
      expect(
        iosWarningNetworkBudget + limited.showTimeout,
        lessThan(iosWarningPollLimit),
      );
      expect(iosWarningPollLimit, lessThan(const Duration(seconds: 26)));
      expect(iosWarningRequestTimeout, lessThan(iosWarningDetailBudget));

      final android = backgroundWarningPollService(db, limited: false);
      expect(android.networkBudget, isNull);
      expect(android.detailBudget, const Duration(seconds: 80));
    });
  });
}

Map<String, Object?> _entry(String id, [String severity = 'Moderate']) => {
  'id': id,
  'startDate': '2026-12-23T08:00:00+01:00',
  'severity': severity,
  'type': 'Alert',
  'i18nTitle': {'de': 'Warnung $id'},
};

/// The same as a district's dashboard lists it.
Map<String, Object?> _listed(
  String id,
  String severity, {
  String sent = '2026-12-23T08:00:00+01:00',
}) => {
  'id': id,
  'sent': sent,
  'i18nTitle': {'de': 'Warnung $id'},
  'payload': {
    'data': {'severity': severity, 'msgType': 'Alert', 'headline': id},
  },
};

/// The BBK, with every request noted in order.
class _Bbk {
  final mowas = <Object>[];
  final dwd = <Object>[];
  final dashboards = <String, List<Object>>{};

  /// The place a text names, Passau unless given here.
  final areas = <String, String>{};

  /// The warning a text says it replaces.
  final references = <String, String>{};

  var hangingDashboard = false;

  final requested = <String>[];
  var details = 0;

  /// Called with the how-manieth text is asked for, before it is answered.
  Future<void> Function(int count)? onDetail;

  Future<http.Response> answer(http.Request request) async {
    final path = request.url.path;
    requested.add(path);
    if (path.endsWith('/mowas/mapData.json')) return _json(mowas);
    if (path.endsWith('/dwd/mapData.json')) return _json(dwd);
    if (path.contains('/dashboard/')) {
      if (hangingDashboard) return Completer<http.Response>().future;
      final district = path.split('/').last.substring(0, 5);
      return _json(dashboards[district] ?? const <Object>[]);
    }
    if (path.contains('/warnings/')) {
      final id = path.split('/').last.replaceAll('.json', '');
      await onDetail?.call(++details);
      return _json({
        'msgType': 'Alert',
        if (references[id] case final earlier?)
          'references': 'sender,$earlier,2026-12-23T08:00:00+01:00',
        'info': [
          {
            'language': 'de',
            'headline': 'Warnung $id',
            'description': 'Text',
            'area': [
              {'areaDesc': areas[id] ?? 'Kreis Passau'},
            ],
          },
        ],
      });
    }
    return _json(const <Object>[]);
  }

  static http.Response _json(Object body) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
}
