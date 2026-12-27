import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/features/warnings/application/bbk_client.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_ingest.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

/// The BBK's official code for the event of a warning (#526).
///
/// The shapes are those of the live API on 2026-12-27, places changed. The
/// first message is why the code is read at all: its title says a fire
/// brigade is out, and only the code says smoke.
void main() {
  const id = 'mow.DE-SH-OD-SE105-20261227-105-000';
  const sent = '2026-12-27T04:12:52+01:00';
  const title = 'Feuerwehreinsatz - Musterstadt, Hauptstraße';

  Map<String, Object?> mapEntry({Object? event = 'BBK-EVC-010'}) => {
    'id': id,
    'version': 23,
    'startDate': sent,
    'severity': 'Minor',
    'urgency': 'Immediate',
    'type': 'Alert',
    'i18nTitle': {'de': title, 'en': 'Fumes'},
    if (event != null) 'transKeys': {'event': event},
  };

  final dashboardEntry = {
    'id': id,
    'payload': {
      'version': 23,
      'type': 'ALERT',
      'id': id,
      'data': {
        'headline': title,
        'provider': 'MOWAS',
        'severity': 'Minor',
        'urgency': 'Immediate',
        'msgType': 'Alert',
        'transKeys': {'event': 'BBK-EVC-010'},
        'valid': true,
      },
    },
    'i18nTitle': {'de': title, 'en': 'Fumes'},
    'sent': sent,
  };

  Map<String, Object?> detail(List<Object?>? eventCode) => {
    'identifier': id,
    'msgType': 'Alert',
    'info': [
      {
        'language': 'de-DE',
        'event': 'Gefahreninformation',
        'headline': title,
        'instruction': 'Schließen Sie Fenster und Türen.',
        'eventCode': ?eventCode,
      },
    ],
  };

  const mowasCode = [
    {'valueName': 'profile:DE-BBK-EVENTCODE', 'value': 'BBK-EVC-010'},
  ];

  BbkClient answering(Object? Function(String path) body) => BbkClient(
    httpClient: MockClient(
      (request) async => http.Response.bytes(
        utf8.encode(jsonEncode(body(request.url.path))),
        200,
      ),
    ),
  );

  Future<BbkRawWarning> fromMap({Object? event = 'BBK-EVC-010'}) async =>
      (await answering(
        (path) => path.contains('mowas') ? [mapEntry(event: event)] : const [],
      ).fetchAll()).warnings.single;

  group('is read', () {
    test('from the map', () async {
      expect((await fromMap()).eventCode, 'BBK-EVC-010');
    });

    test("from a district's dashboard", () async {
      final result = await answering(
        (_) => [dashboardEntry],
      ).fetchDashboard('01055');
      expect(result.warnings.single.eventCode, 'BBK-EVC-010');
    });

    test('from the detail, where the map had none', () async {
      final warning = await answering(
        (_) => detail(mowasCode),
      ).fetchDetails(await fromMap(event: null));
      expect(warning.instruction, isNotNull);
      expect(warning.eventCode, 'BBK-EVC-010');
    });

    test('and stays when the detail names none', () async {
      final warning = await answering(
        (_) => detail(null),
      ).fetchDetails(await fromMap());
      expect(warning.instruction, isNotNull);
      expect(warning.eventCode, 'BBK-EVC-010');
    });
  });

  test('what is no code is none', () async {
    // The first stood in the live feed in August; the DWD fills the
    // detail's field with codes of its own.
    for (final event in ['BBK-EVC-XXX', '', 10, null]) {
      expect((await fromMap(event: event)).eventCode, isNull, reason: '$event');
    }
    final dwd = await answering(
      (_) => detail([
        {'valueName': 'PROFILE_VERSION', 'value': '2.1.14'},
        {'valueName': 'II', 'value': '53'},
        {'valueName': 'GROUP', 'value': 'WIND'},
      ]),
    ).fetchDetails(await fromMap(event: null));
    expect(dwd.instruction, isNotNull);
    expect(dwd.eventCode, isNull);
  });

  group('is stored', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
    tearDown(() => db.close());

    Future<List<NotifiableWarning>> ingest(BbkRawWarning warning) =>
        WarningIngest(db).ingestBbk([warning], countryCode: 'DE');
    Future<String?> stored() async =>
        (await db.findWarning('bbk', id))!.eventCode;

    test('with a new warning', () async {
      await ingest(await fromMap());
      expect(await stored(), 'BBK-EVC-010');
    });

    test('with one an older version stored, without a second notice', () async {
      await ingest(await fromMap(event: null));
      await db.markWarningsNotified([(await db.findWarning('bbk', id))!]);

      expect(await ingest(await fromMap()), isEmpty);
      expect(await stored(), 'BBK-EVC-010');
      expect((await db.findWarning('bbk', id))!.notified, isTrue);
    });

    test('and kept by a later pass that brings none', () async {
      await ingest(await fromMap());
      final before = await db.findWarning('bbk', id);

      // The same warning, rewritten because its detail came late.
      await ingest(
        (await fromMap(event: null)).withDetails(instruction: 'Fenster zu.'),
      );
      expect((await db.findWarning('bbk', id))!.instruction, 'Fenster zu.');
      expect(await stored(), before!.eventCode);
    });
  });
}
