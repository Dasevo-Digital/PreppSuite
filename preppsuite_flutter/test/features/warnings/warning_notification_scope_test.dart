import 'dart:convert';

import 'package:drift/drift.dart' show Value;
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
import 'package:preppsuite_flutter/features/warnings/application/warning_region_store.dart';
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
  }) => Warning(
    source: source,
    externalId: id,
    countryCode: country,
    regionKey: regionKey,
    severity: 'severe',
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
    Duration after = const Duration(hours: 1),
  }) => scope.concerns(
    warning,
    filter: filter,
    districtReadAt: dashboardReadAfter == null
        ? null
        : stored.add(dashboardReadAfter),
    now: stored.add(after),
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
      expect(rings(usual, warning('BY,NI')), isTrue);
      expect(rings(usual, warning('BY,SN')), isFalse);
      expect(rings(usual, warning('BY,TH')), isTrue, reason: 'followed');
      final byItself = usual.copyWith(followedPlaces: false);
      expect(rings(byItself, warning('BY,NI')), isTrue);
      expect(rings(byItself, warning('BY,TH')), isFalse);
    });

    test('city and Land, without the places followed elsewhere', () {
      final scope = cityOnly.copyWith(ownState: true);
      for (final key in ['03101', 'NI', '03454', '03153', null]) {
        expect(rings(scope, warning(key)), isTrue, reason: '$key');
      }
      expect(rings(scope, warning('TH')), isFalse);
      expect(rings(scope, warning('16051')), isFalse);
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
    test('rings once the next poll has not heard from it either', () {
      expect(
        rings(
          cityOnly,
          warning('NI'),
          dashboardReadAfter: null,
          after: const Duration(minutes: 1),
        ),
        isFalse,
      );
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

    test('not the DWD\'s, nor one for a named district', () {
      expect(
        rings(
          cityOnly,
          warning('NI', id: 'dwdmap.2.49.0.0.276.0.DWD.PVW.1'),
          dashboardReadAfter: null,
        ),
        isFalse,
      );
      expect(
        rings(cityOnly, warning('03454'), dashboardReadAfter: null),
        isFalse,
      );
      expect(
        rings(
          cityOnly,
          warning('NI', source: 'meteoalarm'),
          dashboardReadAfter: null,
        ),
        isFalse,
      );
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
    Future<List<String>> poll() async {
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
        kreisSchluessel: '03101',
        regions: filter,
        onStored: announce,
      );
      await announce();
      return [for (final w in notifications.shown) w.externalId]..sort();
    }

    Future<void> choose(WarningNotificationScope scope) =>
        const WarningNotificationScopeStore().save(scope);

    /// Everything stored so far, stored [ago].
    Future<void> storedAgo(Duration ago) => db
        .update(db.warnings)
        .write(
          WarningsCompanion(
            updatedAt: Value(DateTime.now().toUtc().subtract(ago)),
          ),
        );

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

      // An hour later as well, whether the dashboard answers or not: it
      // has said once that the other is not for here.
      await storedAgo(const Duration(hours: 1));
      expect(await poll(), isEmpty);
      bbk.dashboard = null;
      expect(await poll(), isEmpty);
    });

    test('by level, and one that rises to it later', () async {
      await choose(cityOnly.copyWith(minimum: WarningSeverity.severe));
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
      bbk
        ..mowas.add(_entry('mow.DE-NI-HERE', 'Minor'))
        ..dashboard = [_listed('mow.DE-NI-HERE', 'Minor')];
      expect(await poll(), isEmpty);

      await choose(
        const WarningNotificationScope(minimum: WarningSeverity.minor),
      );
      expect(await poll(), ['mow.DE-NI-HERE']);
    });

    test('a dashboard that is down does not silence the city', () async {
      await choose(cityOnly);
      bbk
        ..mowas.add(_entry('mow.DE-NI-HERE', 'Extreme'))
        ..dashboard = null;
      expect(await poll(), isEmpty, reason: 'the next poll may know');

      await storedAgo(const Duration(minutes: 15));
      expect(await poll(), ['mow.DE-NI-HERE']);
    });

    test('and one that is back in time says where it is for', () async {
      await choose(cityOnly);
      bbk
        ..mowas.addAll([
          _entry('mow.DE-NI-HERE', 'Severe'),
          _entry('mow.DE-NI-ELSEWHERE', 'Severe'),
        ])
        ..dashboard = null;
      expect(await poll(), isEmpty);

      await storedAgo(const Duration(minutes: 15));
      bbk.dashboard = [_listed('mow.DE-NI-HERE', 'Severe')];
      expect(await poll(), ['mow.DE-NI-HERE']);
    });

    test('what the old district\'s dashboard said goes with it', () async {
      await const WarningRegionStore().save(filter);
      await poll();
      const status = WarningPollStatusStore();
      expect(await status.ownDistrictReadAt(), isNotNull);

      // A followed place more is the same district.
      await const WarningRegionStore().save(
        const WarningRegionFilter(
          countryCode: 'DE',
          ownRegionKey: '03101',
          extraRegions: [
            WarningRegion(kind: WarningRegionKind.kreis, value: '03153'),
          ],
        ),
      );
      expect(await status.ownDistrictReadAt(), isNotNull);

      await const WarningRegionStore().save(
        const WarningRegionFilter(countryCode: 'DE', ownRegionKey: '03454'),
      );
      expect(await status.ownDistrictReadAt(), isNull);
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

  Future<http.Response> answer(http.Request request) async {
    final path = request.url.path;
    if (path.endsWith('/mowas/mapData.json')) return _json(mowas);
    if (path.contains('/dashboard/')) {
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
