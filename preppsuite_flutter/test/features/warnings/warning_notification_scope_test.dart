import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/core/notification_service.dart';
import 'package:preppsuite_flutter/features/warnings/application/bbk_client.dart';
import 'package:preppsuite_flutter/features/warnings/application/meteoalarm_client.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_announcer.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_notification_scope.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_service.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_status_store.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_relevance.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/categories.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which warnings ring and which stay in the app (#546).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final stored = DateTime.utc(2026, 12, 30, 12);
  const cityOnly = WarningNotificationScope(
    ownState: false,
    followedPlaces: false,
  );
  const braunschweig = WarningRegionFilter(
    countryCode: 'DE',
    ownRegionKey: '031010000000',
    extraRegions: [
      WarningRegion(kind: WarningRegionKind.kreis, value: '03153'),
      WarningRegion(kind: WarningRegionKind.bundesland, value: 'TH'),
    ],
  );

  Warning warning(
    String? regionKey, {
    String source = 'bbk',
    String id = 'mow.DE-NI-1',
    String country = 'DE',
    String severity = 'severe',
    String? messageType,
  }) => Warning(
    source: source,
    externalId: id,
    countryCode: country,
    regionKey: regionKey,
    severity: severity,
    messageType: messageType,
    eventType: 'Hochwasser',
    headline: 'Hochwasser',
    effective: stored,
    sent: stored,
    updatedAt: stored,
    notified: false,
  );

  bool rings(
    WarningNotificationScope scope,
    Warning warning, {
    WarningRegionFilter filter = braunschweig,
    Duration? dashboardReadAfter = const Duration(minutes: 1),
  }) => scope.concerns(
    warning,
    filter: filter,
    districtReadAt: dashboardReadAfter == null
        ? null
        : stored.add(dashboardReadAfter),
  );

  group('by place', () {
    test('as it is set up, everything the list carries', () {
      for (final key in [
        '03101',
        '03454',
        'NI',
        '03153',
        'TH',
        '16051',
        null,
      ]) {
        expect(
          rings(const WarningNotificationScope(), warning(key)),
          isWarningRelevant(warning: warning(key), filter: braunschweig),
          reason: '$key',
        );
      }
      expect(
        rings(const WarningNotificationScope(), warning('09162')),
        isFalse,
      );
    });

    test('only the city: its own and the nationwide ones', () {
      expect(rings(cityOnly, warning('03101')), isTrue);
      expect(rings(cityOnly, warning(null)), isTrue);
      for (final key in ['03454', 'NI', '03153', 'TH', '16051', '09162']) {
        expect(rings(cityOnly, warning(key)), isFalse, reason: key);
      }
    });

    test('only the city, warned together with the district around it '
        '(#548)', () {
      for (final own in ['09162', '09184']) {
        final filter = WarningRegionFilter(
          countryCode: 'DE',
          ownRegionKey: own,
        );
        final both = warning('09162,09184', source: 'meteoalarm');
        expect(rings(cityOnly, both, filter: filter), isTrue, reason: own);
        expect(
          rings(cityOnly, warning('09162'), filter: filter),
          own == '09162',
        );
      }
    });

    test('along a border, for the Länder it names and no others (#549)', () {
      const usual = WarningNotificationScope();
      final byItself = usual.copyWith(followedPlaces: false);
      Warning gale(String key) => warning(key, id: 'dwdmap.2.49.0.0.276.0.1');
      expect(rings(usual, gale('BY,NI')), isTrue);
      expect(rings(usual, gale('BY,SN')), isFalse);
      expect(rings(usual, gale('BY,TH')), isTrue, reason: 'followed');
      expect(rings(byItself, gale('BY,NI')), isTrue);
      expect(rings(byItself, gale('BY,TH')), isFalse);
      expect(rings(cityOnly, gale('BY,NI')), isFalse);
    });

    test('city and Land, without the places followed elsewhere', () {
      final scope = cityOnly.copyWith(ownState: true);
      for (final key in ['03101', 'NI', '03454', '03153', null]) {
        expect(rings(scope, warning(key)), isTrue, reason: '$key');
      }
      for (final key in ['TH', '16051']) {
        final there = warning(key, id: 'mow.DE-TH-1');
        expect(rings(scope, there), isFalse, reason: key);
      }
    });

    test('the city and the followed places, one of them in the same Land', () {
      final scope = cityOnly.copyWith(followedPlaces: true);
      for (final key in ['03101', '03153', 'TH', '16051', null]) {
        expect(rings(scope, warning(key)), isTrue, reason: '$key');
      }
      expect(rings(scope, warning('03454')), isFalse);
      expect(rings(scope, warning('NI')), isFalse);
    });

    test('in Hamburg and Berlin the Land is the city', () {
      const hamburg = WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '02000',
      );
      expect(rings(cityOnly, warning('HH'), filter: hamburg), isTrue);
      expect(WarningNotificationScope.districtIsItsState('11000'), isTrue);
      expect(WarningNotificationScope.districtIsItsState('04011'), isFalse);
      expect(WarningNotificationScope.districtIsItsState('03101'), isFalse);
    });

    test('nothing to narrow to leaves nobody without a warning', () {
      // No district of one's own: followed places are all there is.
      const onlyFollowed = WarningRegionFilter(
        countryCode: 'DE',
        extraRegions: [
          WarningRegion(kind: WarningRegionKind.bundesland, value: 'TH'),
        ],
      );
      expect(rings(cityOnly, warning('TH'), filter: onlyFollowed), isTrue);
      const nowhere = WarningRegionFilter(countryCode: 'DE');
      expect(rings(cityOnly, warning('09162'), filter: nowhere), isTrue);
      const austria = WarningRegionFilter(
        countryCode: 'AT',
        ownRegionKey: '03101',
      );
      expect(
        rings(cityOnly, warning(null, country: 'AT'), filter: austria),
        isTrue,
      );
    });
  });

  group('known only by its Land, and the own dashboard is silent', () {
    test('rings, because nobody knows that it is not for here', () {
      expect(rings(cityOnly, warning('NI'), dashboardReadAfter: null), isTrue);
      expect(
        rings(
          cityOnly,
          warning('NI'),
          dashboardReadAfter: const Duration(minutes: -5),
        ),
        isTrue,
        reason: 'it answered, but before there was this warning',
      );
    });

    test('also under the district of a followed place, whose own dashboard '
        'lists it (#550)', () {
      // 03153 in the same Land; 16051 in another, for a warning whose id
      // says that Lower Saxony sent it.
      for (final key in ['03153', '16051']) {
        expect(
          rings(cityOnly, warning(key), dashboardReadAfter: null),
          isTrue,
          reason: key,
        );
        expect(rings(cityOnly, warning(key)), isFalse, reason: key);
      }
      expect(
        rings(
          cityOnly,
          warning('16051', id: 'mow.DE-TH-1'),
          dashboardReadAfter: null,
        ),
        isFalse,
      );
    });

    test('not the DWD\'s, nor a weather warning for a named district', () {
      expect(
        rings(
          cityOnly,
          warning('NI', id: 'dwdmap.2.49.0.0.276.0.DWD.PVW.1'),
          dashboardReadAfter: null,
        ),
        isFalse,
      );
      for (final key in ['03454', 'NI']) {
        expect(
          rings(
            cityOnly,
            warning(key, source: 'meteoalarm'),
            dashboardReadAfter: null,
          ),
          isFalse,
          reason: key,
        );
      }
    });
  });

  group('when the own dashboard last answered', () {
    const status = WarningPollStatusStore();
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('is known for the district it is of (#550)', () async {
      await status.record(complete: true, ownDistrict: '03101');
      expect(await status.ownDistrictReadAt('03101'), isNotNull);
      expect(await status.ownDistrictReadAt('03454'), isNull);
      await status.record(complete: false);
      expect(await status.ownDistrictReadAt('03101'), isNotNull);
      await status.clear();
      expect(await status.ownDistrictReadAt('03101'), isNull);
    });

    test('is not in the future, whatever the clock said then (#550)', () async {
      SharedPreferences.setMockInitialValues({
        'warningPollOwnDistrict': [
          '03101',
          DateTime.now().add(const Duration(days: 3)).toIso8601String(),
        ],
      });
      expect(await status.ownDistrictReadAt('03101'), isNull);
    });
  });

  group('a hazard at home, below the chosen level (#556)', () {
    const own = '03101';
    bool ringsAtAll(
      Warning warning, {
      WarningNotificationScope scope = cityOnly,
      WarningRegionFilter filter = braunschweig,
    }) => scope.rings(
      warning,
      filter: filter,
      districtReadAt: stored.add(const Duration(minutes: 1)),
    );
    Warning minor(
      String key, {
      String source = 'bbk',
      String id = 'mow.DE-NI-1',
      String? messageType = 'Alert',
    }) => warning(
      key,
      source: source,
      id: id,
      severity: 'minor',
      messageType: messageType,
    );

    test('rings for the own district, not for any other', () {
      expect(ringsAtAll(minor(own)), isTrue);
      expect(ringsAtAll(minor('03101,03454')), isTrue, reason: 'both');
      const wide = WarningNotificationScope();
      for (final key in ['03454', '03153', 'NI', 'TH']) {
        expect(ringsAtAll(minor(key), scope: wide), isFalse, reason: key);
      }
      expect(
        ringsAtAll(
          minor(own),
          scope: cityOnly.copyWith(minimum: WarningSeverity.extreme),
        ),
        isTrue,
      );
    });

    test('for a city known by its Land where the two are one', () {
      const hamburg = WarningRegionFilter(
        countryCode: 'DE',
        ownRegionKey: '02000',
      );
      expect(
        ringsAtAll(minor('HH', id: 'mow.DE-HH-1'), filter: hamburg),
        isTrue,
      );
    });

    test('neither weather, nor a flood centre, nor the end of one', () {
      for (final other in [
        minor(own, source: 'meteoalarm'),
        minor(own, id: 'dwdmap.2.49.0.0.276.0.DWD.PVW.1'),
        minor(own, id: 'lhp.LHP.NI.1'),
        minor(own, messageType: 'Cancel'),
      ]) {
        expect(ringsAtAll(other), isFalse, reason: other.externalId);
      }
    });

    test('switched off, the level decides alone', () {
      final off = cityOnly.copyWith(ownHazards: false);
      expect(ringsAtAll(minor(own), scope: off), isFalse);
      expect(ringsAtAll(warning(own), scope: off), isTrue);
      expect(
        ringsAtAll(
          warning(own),
          scope: off.copyWith(minimum: WarningSeverity.extreme),
        ),
        isFalse,
      );
    });

    test('nothing without a district, or in another country', () {
      for (final filter in const [
        WarningRegionFilter(countryCode: 'DE'),
        WarningRegionFilter(countryCode: 'AT', ownRegionKey: '03101'),
      ]) {
        expect(ringsAtAll(minor(own), filter: filter), isFalse);
      }
    });
  });

  group('kept on the device', () {
    test('nothing chosen is what the app did before', () async {
      SharedPreferences.setMockInitialValues({});
      expect(
        await const WarningNotificationScopeStore().load(),
        const WarningNotificationScope(),
      );
      expect(
        const WarningNotificationScope().minimum,
        WarningPollService.notifySeverityFloor,
      );
    });

    test('and a choice comes back', () async {
      SharedPreferences.setMockInitialValues({});
      const chosen = WarningNotificationScope(
        minimum: WarningSeverity.severe,
        ownState: false,
        followedPlaces: false,
        ownHazards: false,
      );
      await const WarningNotificationScopeStore().save(chosen);
      expect(await const WarningNotificationScopeStore().load(), chosen);
    });

    test('a level that is none rings as before, not less', () async {
      for (final level in ['unknown', 'loud']) {
        SharedPreferences.setMockInitialValues({'warningNotifyMinimum': level});
        expect(
          (await const WarningNotificationScopeStore().load()).minimum,
          WarningSeverity.moderate,
        );
      }
    });
  });

  group('what a poll announces', () {
    const filter = WarningRegionFilter(
      countryCode: 'DE',
      ownRegionKey: '03101',
    );
    late AppDatabase db;
    late _Bbk bbk;
    late _Notifications notifications;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase.forTesting(NativeDatabase.memory());
      bbk = _Bbk();
      notifications = _Notifications();
    });
    tearDown(() => db.close());

    /// A poll as both callers run it, by a service of its own as in the
    /// background: what one learned reaches the next through the store.
    Future<List<String>> poll({
      WarningRegionFilter filter = filter,
    }) async {
      notifications.shown.clear();
      final service = WarningPollService(
        database: db,
        bbkClient: BbkClient(httpClient: MockClient(bbk.answer)),
        meteoAlarmClient: MeteoAlarmClient(
          httpClient: MockClient((_) async => http.Response('', 503)),
        ),
      );
      Future<void> announce() => announcePendingWarnings(
        service: service,
        filter: filter,
        notifications: notifications,
      );
      await service.poll(
        countryCode: 'DE',
        kreisSchluessel: filter.ownKreisSchluessel,
        extraKreisSchluessel: [
          for (final region in filter.extraRegions) region.value,
        ],
        regions: filter,
        onStored: announce,
      );
      await announce();
      return [for (final w in notifications.shown) w.externalId]..sort();
    }

    Future<void> choose(WarningNotificationScope scope) =>
        const WarningNotificationScopeStore().save(scope);

    test('only the city: the one its dashboard lists', () async {
      await choose(cityOnly);
      bbk
        ..mowas.addAll([
          _entry('mow.DE-NI-HERE', 'Severe'),
          _entry('mow.DE-NI-ELSEWHERE', 'Severe'),
        ])
        ..dashboard = [_listed('mow.DE-NI-HERE', 'Severe')];

      expect(await poll(), ['mow.DE-NI-HERE']);
      expect(
        await db.warningsBySource('bbk'),
        hasLength(2),
        reason: 'the other one is in the app',
      );

      // Later as well, whether the dashboard answers or not: it has said
      // once that the other is not for here.
      expect(await poll(), isEmpty);
      bbk.dashboard = null;
      expect(await poll(), isEmpty);
    });

    test('by level, and one that rises to it later', () async {
      await choose(
        cityOnly.copyWith(minimum: WarningSeverity.severe, ownHazards: false),
      );
      bbk
        ..mowas.add(_entry('mow.DE-NI-HERE', 'Moderate'))
        ..dashboard = [_listed('mow.DE-NI-HERE', 'Moderate')];
      expect(await poll(), isEmpty);

      bbk
        ..mowas[0] = _entry('mow.DE-NI-HERE', 'Severe', hour: '09')
        ..dashboard = [_listed('mow.DE-NI-HERE', 'Severe', hour: '09')];
      expect(await poll(), ['mow.DE-NI-HERE']);
    });

    test('a minor one where somebody asked for them', () async {
      await choose(const WarningNotificationScope(ownHazards: false));
      bbk
        ..mowas.add(_entry('mow.DE-NI-HERE', 'Minor'))
        ..dashboard = [_listed('mow.DE-NI-HERE', 'Minor')];
      expect(await poll(), isEmpty);

      await choose(
        const WarningNotificationScope(
          minimum: WarningSeverity.minor,
          ownHazards: false,
        ),
      );
      expect(await poll(), ['mow.DE-NI-HERE']);
    });

    test(
      'drinking water at home, sent as minor, but not next door (#556)',
      () async {
        await choose(const WarningNotificationScope());
        bbk
          ..mowas.addAll([
            _entry('mow.DE-NI-HERE', 'Minor'),
            _entry('mow.DE-NI-ELSEWHERE', 'Minor'),
          ])
          ..dashboard = [_listed('mow.DE-NI-HERE', 'Minor')];
        expect(await poll(), ['mow.DE-NI-HERE']);
        expect(await poll(), isEmpty, reason: 'once');
      },
    );

    group('with the own dashboard down (#550)', () {
      test('the city is not left without its warning', () async {
        await choose(cityOnly);
        bbk
          ..mowas.add(_entry('mow.DE-NI-HERE', 'Extreme'))
          ..dashboard = null;
        expect(await poll(), ['mow.DE-NI-HERE']);
        expect(await poll(), isEmpty, reason: 'once');
      });

      test('it is asked twice, and the second answer counts', () async {
        await choose(cityOnly);
        bbk
          ..mowas.addAll([
            _entry('mow.DE-NI-HERE', 'Severe'),
            _entry('mow.DE-NI-ELSEWHERE', 'Severe'),
          ])
          ..dashboard = [_listed('mow.DE-NI-HERE', 'Severe')]
          ..dashboardFailures = 1;
        expect(await poll(), ['mow.DE-NI-HERE']);
      });

      test('a warning for here that rises is still for here', () async {
        await choose(cityOnly.copyWith(minimum: WarningSeverity.extreme));
        bbk
          ..mowas.addAll([
            _entry('lhp.LHP.NI.HERE', 'Moderate'),
            _entry('lhp.LHP.NI.ELSEWHERE', 'Moderate'),
          ])
          ..dashboard = [_listed('lhp.LHP.NI.HERE', 'Moderate')];
        expect(await poll(), isEmpty);

        bbk
          ..mowas[0] = _entry('lhp.LHP.NI.HERE', 'Extreme', hour: '09')
          ..dashboard = null;
        expect(await poll(), ['lhp.LHP.NI.HERE']);
        final stored = await db.warningsBySource('bbk');
        expect(stored['lhp.LHP.NI.HERE']!.regionKey, '03101');

        // And once the dashboard answers and has it no longer, it is not.
        bbk
          ..mowas[0] = _entry('lhp.LHP.NI.HERE', 'Severe', hour: '10')
          ..dashboard = [];
        await poll();
        expect(
          (await db.warningsBySource('bbk'))['lhp.LHP.NI.HERE']!.regionKey,
          'NI',
        );
      });

      test('a followed place does not take the warning away', () async {
        await choose(cityOnly);
        bbk
          ..mowas.add(_entry('mow.DE-NI-HERE', 'Severe'))
          ..dashboard = null
          ..others['03153'] = [_listed('mow.DE-NI-HERE', 'Severe')];
        expect(
          await poll(
            filter: const WarningRegionFilter(
              countryCode: 'DE',
              ownRegionKey: '03101',
              extraRegions: [
                WarningRegion(kind: WarningRegionKind.kreis, value: '03153'),
              ],
            ),
          ),
          ['mow.DE-NI-HERE'],
        );
        expect(
          (await db.warningsBySource('bbk')).values.single.regionKey,
          '03153',
        );
      });

      test('what it said before the household moved does not count', () async {
        await choose(cityOnly);
        await poll();
        bbk
          ..mowas.add(_entry('mow.DE-NI-HERE', 'Severe'))
          ..dashboard = null;
        const moved = WarningRegionFilter(
          countryCode: 'DE',
          ownRegionKey: '03454',
        );
        expect(await poll(filter: moved), ['mow.DE-NI-HERE']);
      });
    });
  });
}

Map<String, Object?> _entry(String id, String severity, {String hour = '08'}) =>
    {
      'id': id,
      'startDate': '2026-12-30T$hour:00:00+01:00',
      'severity': severity,
      'type': 'Alert',
      'i18nTitle': {'de': 'Warnung $id'},
    };

/// The same as a district's dashboard lists it.
Map<String, Object?> _listed(
  String id,
  String severity, {
  String hour = '08',
}) => {
  'id': id,
  'sent': '2026-12-30T$hour:00:00+01:00',
  'i18nTitle': {'de': 'Warnung $id'},
  'payload': {
    'data': {'severity': severity, 'msgType': 'Alert', 'headline': id},
  },
};

class _Bbk {
  final mowas = <Object>[];

  /// What the own district's dashboard lists; null where it is down.
  List<Object>? dashboard = [];

  /// How many requests for it fail before it answers.
  var dashboardFailures = 0;

  /// What the dashboards of followed districts list.
  final others = <String, List<Object>>{};

  Future<http.Response> answer(http.Request request) async {
    final path = request.url.path;
    if (path.endsWith('/mowas/mapData.json')) return _json(mowas);
    if (path.contains('/dashboard/')) {
      for (final MapEntry(key: district, value: listed) in others.entries) {
        if (path.contains(district)) return _json(listed);
      }
      if (dashboardFailures > 0) {
        dashboardFailures--;
        return http.Response('', 503);
      }
      final listed = dashboard;
      return listed == null ? http.Response('', 503) : _json(listed);
    }
    if (path.contains('/warnings/')) {
      return _json({
        'msgType': 'Alert',
        'info': [
          {
            'language': 'de',
            'headline': 'Warnung',
            'description': 'Text',
            'area': [
              {'areaDesc': 'Teilgebiet'},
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

class _Notifications implements NotificationService {
  final shown = <Warning>[];

  @override
  Future<bool> systemAllowsNotifications() async => true;

  @override
  Future<void> showLocalWarning(
    Warning warning, {
    String language = 'de',
  }) async => shown.add(warning);

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
