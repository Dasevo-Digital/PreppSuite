import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/features/warnings/application/heavy_rain_hazard.dart';
import 'package:preppsuite_flutter/features/warnings/presentation/heavy_rain_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The BKG's heavy rain map, read for one address (#115).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // What the service answers, word for word, for a point in Niedersachsen
  // near the border: Sachsen-Anhalt's layer reaches this far and says 0.
  const answer = '''
Results for FeatureType 'http://bkg.bund.de/starkregen:ni_tiefe_agw':
--------------------------------------------
Tiefe = 12.0
--------------------------------------------
Results for FeatureType 'http://bkg.bund.de/starkregen:st_tiefe_agw':
--------------------------------------------
Tiefe = 0.0
--------------------------------------------
Results for FeatureType 'http://bkg.bund.de/starkregen:ni_tiefe_extrem':
--------------------------------------------
Tiefe = 31.0
--------------------------------------------
Results for FeatureType 'http://bkg.bund.de/starkregen:ni_geschw_extrem':
--------------------------------------------
Geschwindigkeit = 0.6
--------------------------------------------
Results for FeatureType 'http://bkg.bund.de/starkregen:ni_geschw_agw':
--------------------------------------------
Geschwindigkeit = -9999.0
--------------------------------------------
''';

  test('the plain text answer is read per scenario and kind', () {
    final readings = parseFeatureInfo(answer)!;
    expect(readings, hasLength(4), reason: '-9999 is no value');
    expect(
      readings.where(
        (r) => r.scenario == HeavyRainScenario.extreme && r.isDepth,
      ),
      [
        (
          state: 'ni',
          scenario: HeavyRainScenario.extreme,
          isDepth: true,
          value: 31.0,
        ),
      ],
    );
  });

  test('classes follow the BKG legend, bounds included', () {
    expect(classOf(9.9, heavyRainDepthBoundsCm), 0);
    expect(classOf(10, heavyRainDepthBoundsCm), 1);
    expect(classOf(31, heavyRainDepthBoundsCm), 2);
    expect(classOf(400, heavyRainDepthBoundsCm), 6);
    expect(classOf(0.19, heavyRainVelocityBounds), 0);
    expect(classOf(0.6, heavyRainVelocityBounds), 2);
    expect(classOf(2.0, heavyRainVelocityBounds), 4);
  });

  test('the samples reach the radius and no further', () {
    final points = samplePoints(52.2689, 10.5268);
    expect(points, hasLength(17));
    double metres((double, double) p) {
      final dy = (p.$1 - 52.2689) * 111320;
      final dx = (p.$2 - 10.5268) * 111320 * cos(52.2689 * pi / 180);
      return sqrt(dx * dx + dy * dy);
    }

    final farthest = points.map(metres).reduce(max);
    expect(farthest, closeTo(hazardRadiusMetres, 0.5));
  });

  test('the deepest water around the point wins', () async {
    var calls = 0;
    final client = HeavyRainClient(
      httpClient: MockClient((request) async {
        calls++;
        expect(request.url.queryParameters['QUERY_LAYERS'], contains('tiefe'));
        // Only one of the seventeen samples finds water; the others land
        // on a building.
        return http.Response(
          calls == 5
              ? answer
              : "Results for FeatureType 'http://bkg.bund.de/starkregen:"
                    "ni_tiefe_extrem':\nTiefe = -9999.0\n",
          200,
        );
      }),
    );
    final results = await client.check(52.2689, 10.5268);
    expect(calls, 17);
    expect(results[HeavyRainScenario.extreme]!.maxDepthCm, 31);
    expect(results[HeavyRainScenario.extreme]!.depthClass, 2);
    expect(results[HeavyRainScenario.extreme]!.maxVelocity, 0.6);
    expect(results[HeavyRainScenario.exceptional]!.maxDepthCm, 12);
    expect(results[HeavyRainScenario.exceptional]!.maxVelocity, isNull);
  });

  test('a service that answers nothing is an error, not a dry house', () {
    final client = HeavyRainClient(
      httpClient: MockClient((_) async => http.Response('', 503)),
    );
    expect(
      client.check(52.2689, 10.5268),
      throwsA(isA<http.ClientException>()),
    );
  });

  test('the last answer is kept for the day without network', () async {
    final hazard = HeavyRainHazard(
      latitude: 52.2689,
      longitude: 10.5268,
      placeName: 'Braunschweig',
      stateName: 'Niedersachsen',
      checkedAt: DateTime.utc(2026, 10, 6),
      covered: true,
      results: const {
        HeavyRainScenario.extreme: HeavyRainScenarioResult(
          maxDepthCm: 31,
          maxVelocity: 0.6,
        ),
      },
    );
    await const HeavyRainStore().save(hazard);
    final kept = await const HeavyRainStore().load();
    expect(kept!.placeName, 'Braunschweig');
    expect(kept.results[HeavyRainScenario.extreme]!.maxDepthCm, 31);
    expect(kept.anyWater, isTrue);
  });

  test('a cellar is found in every language the app speaks', () {
    expect(isCellar('Keller, Regal 2'), isTrue);
    expect(isCellar('Basement shelf'), isTrue);
    expect(isCellar('Sótano'), isTrue);
    expect(isCellar('Küche'), isFalse);
  });

  group("a neighbour's zero is not this place's (#489)", () {
    String at(Map<String, double> values) => [
      for (final MapEntry(key: layer, :value) in values.entries)
        "Results for FeatureType 'https://bkg.bund.de/starkregen:$layer':\n"
            '--------------------------------------------\n'
            '${layer.contains('tiefe') ? 'Tiefe' : 'Geschwindigkeit'} = '
            '$value\n'
            '--------------------------------------------\n',
    ].join();

    HeavyRainClient answering(String Function(int call) body) {
      var calls = 0;
      return HeavyRainClient(
        httpClient: MockClient((_) async => http.Response(body(++calls), 200)),
      );
    }

    // Saarbrücken on 2026-12-23: the Saarland has a layer for the more
    // frequent rain and none for the extreme one.
    final saarbruecken = at({
      'rp_tiefe_agw': 0,
      'sl_tiefe_agw': 6,
      'rp_tiefe_extrem': 0,
      'rp_geschw_agw': 0,
      'sl_geschw_agw': -9999,
      'rp_geschw_extrem': 0,
    });

    test('the Saarland has no word on the extreme rain', () async {
      final results = await answering(
        (_) => saarbruecken,
      ).check(49.233, 6.98, stateCode: 'SL');
      expect(results[HeavyRainScenario.exceptional]!.maxDepthCm, 6);
      expect(results[HeavyRainScenario.extreme]!.maxDepthCm, isNull);
      expect(results[HeavyRainScenario.extreme]!.maxVelocity, isNull);
    });

    test('a building at the border is no value, not dry', () async {
      // Braunschweig the same day, in a building at every point.
      final results = await answering(
        (_) => at({'ni_tiefe_extrem': -9999, 'st_tiefe_extrem': 0}),
      ).check(52.2689, 10.5268, stateCode: 'NI');
      expect(results[HeavyRainScenario.extreme]!.maxDepthCm, isNull);
    });

    test('water a neighbour shows is water', () async {
      final results = await answering(
        (_) => at({'ni_tiefe_extrem': -9999, 'st_tiefe_extrem': 35}),
      ).check(52.2689, 10.5268, stateCode: 'NI');
      expect(results[HeavyRainScenario.extreme]!.maxDepthCm, 35);
    });

    test('without the state, only water is said', () async {
      // Aschaffenburg is in Bayern, which has no layer; Hessen's reaches.
      final results = await answering(
        (_) => at({'he_tiefe_agw': 0, 'he_tiefe_extrem': 40}),
      ).check(49.974, 9.145);
      expect(results[HeavyRainScenario.exceptional]!.maxDepthCm, isNull);
      expect(results[HeavyRainScenario.extreme]!.maxDepthCm, 40);
    });

    test('an answer that cannot be read is an error, not "no value"', () async {
      for (final body in [
        '<html><body>Wartungsarbeiten</body></html>',
        '<?xml version="1.0"?><ServiceExceptionReport><ServiceException '
            'code="LayerNotDefined"/></ServiceExceptionReport>',
        saarbruecken.replaceAll('starkregen:', 'starkregen2:'),
        saarbruecken
            .replaceAll('Tiefe =', 'tiefe_cm:')
            .replaceAll(
              'Geschwindigkeit =',
              'v:',
            ),
        '',
      ]) {
        await expectLater(
          answering((_) => body).check(49.233, 6.98, stateCode: 'SL'),
          throwsA(isA<http.ClientException>()),
          reason: body,
        );
      }
      // Off every layer is an answer.
      final results = await answering(
        (_) => 'no features were found\n',
      ).check(48.137, 11.575);
      expect(results[HeavyRainScenario.extreme]!.maxDepthCm, isNull);
    });

    test('a point left open keeps the place from being dry', () async {
      final dry = at({'ni_tiefe_agw': 0, 'ni_tiefe_extrem': 2});
      await expectLater(
        answering(
          (call) => call == 3 || call > 17 ? '' : dry,
        ).check(52.2, 10.5, stateCode: 'NI'),
        throwsA(isA<http.ClientException>()),
      );
      // Asked once more, it answers.
      final results = await answering(
        (call) => call == 3 ? '' : dry,
      ).check(52.2, 10.5, stateCode: 'NI');
      expect(results[HeavyRainScenario.extreme]!.maxDepthCm, 2);
    });

    test("a kept zero that was a neighbour's is no value", () {
      Map<String, Object?> kept(String? state) => {
        'latitude': 49.233,
        'longitude': 6.98,
        'stateName': state,
        'checkedAt': '2026-12-01T10:00:00.000Z',
        'covered': true,
        'results': {
          'exceptional': {'maxDepthCm': 6.0, 'maxVelocity': 0.1},
          'extreme': {'maxDepthCm': 0.0, 'maxVelocity': 0.0},
        },
      };
      int? depth(Map<String, Object?> json, HeavyRainScenario scenario) =>
          HeavyRainHazard.fromJson(json)!.results[scenario]!.depthClass;

      expect(depth(kept('Saarland'), HeavyRainScenario.extreme), isNull);
      expect(depth(kept('Saarland'), HeavyRainScenario.exceptional), 0);
      expect(depth(kept(null), HeavyRainScenario.exceptional), isNull);
      expect(depth(kept('Niedersachsen'), HeavyRainScenario.extreme), 0);
      // Read by this version, a zero is the state's own.
      final now = HeavyRainHazard.fromJson(kept('Niedersachsen'))!.toJson();
      expect(
        depth({...now, 'stateName': 'Saarland'}, HeavyRainScenario.extreme),
        0,
      );
    });
  });
}
