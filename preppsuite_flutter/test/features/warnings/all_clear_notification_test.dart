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
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/categories.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whoever was told of a warning is told of its end (#555).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const filter = WarningRegionFilter(countryCode: 'DE', ownRegionKey: '05316');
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
      kreisSchluessel: filter.ownKreisSchluessel,
      regions: filter,
      onStored: announce,
    );
    await announce();
    return [for (final w in notifications.shown) w.externalId]..sort();
  }

  // The shape of the one live on 2026-12-30: a minor message of its own,
  // which names what it ends.
  const alert = 'mow.DE-NW-LEV-SE046-20261229-46-000';
  const update = 'mow.DE-NW-LEV-SE046-20261229-46-001';
  const allClear = 'mow.DE-NW-LEV-SE046-20261230-46-000';

  test('an extreme warning that rang, and its end', () async {
    bbk.list = [_Message(alert, 'Extreme')];
    expect(await poll(), [alert]);

    bbk.list = [
      _Message(allClear, 'Minor', type: 'Cancel', ends: [alert]),
    ];
    expect(await poll(), [allClear]);
    expect(await poll(), isEmpty, reason: 'once');
  });

  test('not the end of one nobody was told of, whatever its level', () async {
    bbk.list = [_Message(alert, 'Minor')];
    expect(await poll(), isEmpty);

    bbk.list = [
      _Message(allClear, 'Severe', type: 'Cancel', ends: [alert]),
    ];
    expect(await poll(), isEmpty);
    expect(await db.warningsBySource('bbk'), contains(allClear));
  });

  test('through a minor update in between that did not ring', () async {
    bbk.list = [_Message(alert, 'Extreme')];
    await poll();
    bbk.list = [
      _Message(update, 'Minor', type: 'Update', ends: [alert]),
    ];
    expect(await poll(), isEmpty);
    bbk.list = [
      _Message(allClear, 'Minor', type: 'Cancel', ends: [update]),
    ];
    expect(await poll(), [allClear]);
  });

  for (final level in ['Minor', 'Severe']) {
    test('under the id of the warning itself, $level', () async {
      bbk.list = [_Message('lhp.LHP.NW.1', 'Severe')];
      expect(await poll(), ['lhp.LHP.NW.1']);
      bbk.list = [
        _Message('lhp.LHP.NW.1', level, type: 'Cancel', hour: 9),
      ];
      expect(await poll(), ['lhp.LHP.NW.1']);
      expect(await poll(), isEmpty);
    });
  }

  test('also where "only my city" would keep it back by its place', () async {
    await const WarningNotificationScopeStore().save(
      const WarningNotificationScope(ownState: false, followedPlaces: false),
    );
    bbk
      ..list = [_Message(alert, 'Severe')]
      ..dashboard = [_Message(alert, 'Severe')];
    expect(await poll(), [alert]);

    // The dashboard does not list it, so the row says the Land alone.
    bbk
      ..list = [
        _Message(allClear, 'Minor', type: 'Cancel', ends: [alert]),
      ]
      ..dashboard = [];
    expect(await poll(), [allClear]);
  });

  test('a detail that failed says what it ends at the next poll', () async {
    bbk.list = [_Message(alert, 'Extreme')];
    await poll();
    bbk
      ..list = [
        _Message(allClear, 'Minor', type: 'Cancel', ends: [alert]),
      ]
      ..detailsAnswer = false;
    expect(await poll(), isEmpty);
    bbk.detailsAnswer = true;
    expect(await poll(), [allClear]);
  });

  test('it breaks through nothing, whatever its level', () async {
    bbk.list = [
      _Message(alert, 'Extreme'),
      _Message(allClear, 'Extreme', type: 'Cancel', ends: [alert]),
    ];
    await poll();
    final rows = await db.warningsBySource('bbk');
    expect(warningNotificationLevel(rows[alert]!), WarningSeverity.extreme);
    expect(warningNotificationLevel(rows[allClear]!), WarningSeverity.minor);
  });
}

class _Message {
  const _Message(
    this.id,
    this.severity, {
    this.type = 'Alert',
    this.hour = 8,
    this.ends = const [],
  });

  final String id;
  final String severity;
  final String type;
  final int hour;
  final List<String> ends;

  String get _sent =>
      '2026-12-30T${hour.toString().padLeft(2, '0')}:00:00+01:00';

  Map<String, Object?> get listed => {
    'id': id,
    'startDate': _sent,
    'severity': severity,
    'type': type,
    'i18nTitle': {'de': 'Warnung $id'},
  };

  Map<String, Object?> get onDashboard => {
    'id': id,
    'sent': _sent,
    'i18nTitle': {'de': 'Warnung $id'},
    'payload': {
      'data': {'severity': severity, 'msgType': type, 'headline': id},
    },
  };

  Map<String, Object?> get detail => {
    'msgType': type,
    if (ends.isNotEmpty)
      'references': [
        for (final id in ends) 'DE-NW-LEV-SE046,$id,2026-12-29T00:59:06-00:00',
      ].join(' '),
    'info': [
      {
        'language': 'de',
        'headline': 'Warnung',
        'description': 'Text',
        'area': [
          {'areaDesc': 'Leverkusen'},
        ],
      },
    ],
  };
}

class _Bbk {
  List<_Message> list = [];
  List<_Message> dashboard = [];
  var detailsAnswer = true;

  Future<http.Response> answer(http.Request request) async {
    final path = request.url.path;
    if (path.endsWith('/mowas/mapData.json')) {
      return _json([for (final message in list) message.listed]);
    }
    if (path.contains('/dashboard/')) {
      return _json([for (final message in dashboard) message.onDashboard]);
    }
    if (path.contains('/warnings/')) {
      if (!detailsAnswer) return http.Response('', 503);
      final message = list.firstWhere((one) => path.contains(one.id));
      return _json(message.detail);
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
