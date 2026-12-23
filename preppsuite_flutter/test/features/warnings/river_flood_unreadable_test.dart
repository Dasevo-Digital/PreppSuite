import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/features/warnings/application/river_flood.dart';

/// Dry land is something a flood map says, never what is left over when
/// its answer could not be read (#489).
///
/// The NLWKN renamed one attribute of its map service, the parser skipped
/// every hit, and "nothing found" was "not flooded" for all of
/// Niedersachsen, floodplains included.
void main() {
  // The Leine floodplain in Hannover, word for word, on 2026-12-23.
  const leine =
      '{"results":[{"layerId":20,"layerName":"Wassertiefen Binnenland '
      'HQhäufig","displayFieldName":"","attributes":{"UniqueValue.Pixel '
      'Value":"3","Raster.objectid":"3","Raster.value":"3","Raster.count_":'
      '"14216305"}},{"layerId":21,"layerName":"Wassertiefen Binnenland '
      'HQ100","displayFieldName":"","attributes":{"UniqueValue.Pixel Value":'
      '"4","Raster.objectid":"4","Raster.value":"4","Raster.count_":'
      '"8406847"}},{"layerId":22,"layerName":"Wassertiefen Binnenland '
      'HQextrem","displayFieldName":"","attributes":{"UniqueValue.Pixel '
      'Value":"14","Raster.objectid":"4","Raster.value":"14","Raster.count_":'
      '"943924745"}}]}';
  // The Harz, the same day: outside every flood, and the map says so.
  const harz =
      '{"results":[{"layerId":20,"attributes":{"UniqueValue.Pixel Value":'
      '"NoData"}},{"layerId":21,"attributes":{"UniqueValue.Pixel Value":'
      '"NoData"}},{"layerId":22,"attributes":{"UniqueValue.Pixel Value":'
      '"NoData"}}]}';
  const allDry = {
    RiverFloodScenario.frequent: 0,
    RiverFloodScenario.hundred: 0,
    RiverFloodScenario.extreme: 0,
  };

  const maintenance = '<html><body>Wartungsarbeiten</body></html>';
  const arcGisError =
      '{"error":{"code":500,"message":"Service not started","details":[]}}';
  const wmsError =
      '<?xml version="1.0" encoding="UTF-8"?><ServiceExceptionReport '
      'version="1.3.0"><ServiceException code="LayerNotDefined">Parameter '
      "'layers' contains unacceptable layer names.</ServiceException>"
      '</ServiceExceptionReport>';
  const noFeatures = '{"type":"FeatureCollection","features":[]}';

  http.Response utf8Response(String body) =>
      http.Response.bytes(utf8.encode(body), 200);

  /// A client whose Land service answers with [land], in turn where it is
  /// a list, and whose national map answers with [national] codes for one
  /// layer that holds every point, or is down where that is null.
  ({RiverFloodClient client, List<Uri> landAsked}) service(
    String Function(int call) land, {
    List<int>? national,
    String stateCode = 'NI',
  }) {
    final asked = <Uri>[];
    return (
      landAsked: asked,
      client: RiverFloodClient(
        httpClient: MockClient((request) async {
          if (request.url.host != 'geoportal.bafg.de') {
            asked.add(request.url);
            return utf8Response(land(asked.length));
          }
          if (national == null) return http.Response('', 503);
          if (request.url.path.endsWith('/layers')) {
            return utf8Response(
              jsonEncode({
                'layers': [
                  {
                    'id': 1,
                    'name': 'DE$stateCode',
                    'extent': {
                      'xmin': 0,
                      'ymin': 0,
                      'xmax': 1e8,
                      'ymax': 1e8,
                    },
                    'drawingInfo': {
                      'renderer': {'field1': 'gridcode'},
                    },
                  },
                ],
              }),
            );
          }
          return utf8Response(
            jsonEncode({
              'features': [
                for (final code in national)
                  {
                    'attributes': {'gridcode': code},
                  },
              ],
            }),
          );
        }),
      ),
    );
  }

  Matcher failsToAnswer() => throwsA(isA<http.ClientException>());

  group('Niedersachsen', () {
    test('the floodplain is under water under the new name', () async {
      final (:client, landAsked: _) = service((_) => leine);
      final result = await client.check(52.378, 9.7, stateCode: 'NI');
      expect(result.national, isFalse);
      expect(result.classes, {
        RiverFloodScenario.frequent: 3,
        RiverFloodScenario.hundred: 4,
        RiverFloodScenario.extreme: 4,
      });
    });

    test('and under the old one, and with the raster value alone', () async {
      for (final body in [
        leine.replaceAll('UniqueValue.Pixel Value', 'UniqueValue.Pixelwert'),
        leine.replaceAll('UniqueValue.Pixel Value', 'UniqueValue.Wert'),
      ]) {
        final (:client, landAsked: _) = service((_) => body);
        final result = await client.check(52.378, 9.7, stateCode: 'NI');
        expect(result.classes[RiverFloodScenario.hundred], 4);
        expect(result.national, isFalse);
      }
    });

    test('the Harz is dry, because the map says NoData', () async {
      final (:client, landAsked: _) = service((_) => harz);
      final result = await client.check(51.8, 10.4, stateCode: 'NI');
      expect(result.classes, allDry);
      expect(result.national, isFalse);
    });

    test('an answer that cannot be read is no dry land', () async {
      for (final (name, body) in [
        ('an attribute with a name nobody knows', harz.replaceAll('.', '-')),
        (
          'a hit nobody can read',
          '{"results":[{"layerId":21,"attributes":{"Neu.Name":"4"}}]}',
        ),
        // What the service says for layers it does not have, and outside
        // its rasters: Cuxhaven, on 2026-12-23.
        ('no hits at all', '{"results":[]}'),
        ('an ArcGIS error', arcGisError),
        ('a maintenance page', maintenance),
        ('nothing', ''),
      ]) {
        await expectLater(
          service((_) => body).client.check(52.378, 9.7, stateCode: 'NI'),
          failsToAnswer(),
          reason: name,
        );
        // With the national map up, that is the one that answers.
        final result = await service(
          (_) => body,
          national: [14],
        ).client.check(52.378, 9.7, stateCode: 'NI');
        expect(result.national, isTrue, reason: name);
        expect(result.classes[RiverFloodScenario.hundred], 4, reason: name);
      }
    });

    test('one scenario that cannot be read is not called dry', () async {
      final renamed = harz.replaceFirst('"layerId":22', '"layerId":122');
      final result = await service(
        (_) => renamed,
        national: [12],
      ).client.check(51.8, 10.4, stateCode: 'NI');
      expect(result.national, isTrue);
      expect(result.classes[RiverFloodScenario.extreme], 2);
      await expectLater(
        service((_) => renamed).client.check(51.8, 10.4, stateCode: 'NI'),
        failsToAnswer(),
      );
    });

    test('a value outside the legend is not dry either', () async {
      // The coast's layer writes its classes behind the dikes as 31 to 35.
      final protected = harz.replaceFirst(
        '{"layerId":22,"attributes":{"UniqueValue.Pixel Value":"NoData"}}',
        '{"layerId":22,"attributes":{"UniqueValue.Pixel Value":"34"}}',
      );
      await expectLater(
        service((_) => protected).client.check(53.37, 7.2, stateCode: 'NI'),
        failsToAnswer(),
      );
    });

    test('a point that fails once is asked again, not left out', () async {
      final (:client, :landAsked) = service(
        (call) => call == 6 ? maintenance : harz,
      );
      // Unreadable, not unreachable: it stays unreadable.
      await expectLater(
        client.check(51.8, 10.4, stateCode: 'NI'),
        failsToAnswer(),
      );

      var calls = 0;
      final hiccup = RiverFloodClient(
        httpClient: MockClient((request) async {
          if (request.url.host == 'geoportal.bafg.de') {
            return http.Response('', 503);
          }
          calls++;
          return calls == 6 ? http.Response('', 502) : utf8Response(harz);
        }),
      );
      final result = await hiccup.check(51.8, 10.4, stateCode: 'NI');
      expect(result.classes, allDry);
      expect(calls, 18);
      expect(landAsked, hasLength(17));
    });

    test('water some points show is said although others failed', () async {
      final (:client, landAsked: _) = service(
        (call) => call.isEven ? maintenance : leine,
      );
      final result = await client.check(52.378, 9.7, stateCode: 'NI');
      expect(result.classes[RiverFloodScenario.hundred], 4);
    });
  });

  group('Bayern', () {
    test('no polygon at the place is dry land', () async {
      final (:client, landAsked: _) = service((_) => noFeatures);
      final result = await client.check(48.137, 11.575, stateCode: 'BY');
      expect(result.classes, allDry);
      expect(result.national, isFalse);
    });

    test('an answer that cannot be read is not', () async {
      String polygon(String layerKey, String layer, String key, String text) =>
          jsonEncode({
            'type': 'FeatureCollection',
            'features': [
              {
                'type': 'Feature',
                'properties': {key: text},
                layerKey: layer,
              },
            ],
          });
      for (final (name, body) in [
        ('a maintenance page', maintenance),
        ('a WMS exception', wmsError),
        (
          'a renamed attribute',
          polygon('layerName', 'wt_hq100', 'Wassertiefe', 'größer 4,0 m'),
        ),
        (
          'a renamed layer key',
          polygon('layer', 'wt_hq100', 'Überflutungstiefe', 'größer 4,0 m'),
        ),
        // Flooded or not, the map does not say how deep: not dry.
        (
          'a depth not determined',
          polygon(
            'layerName',
            'wt_hq100',
            'Überflutungstiefe',
            'nicht ermittelt',
          ),
        ),
      ]) {
        await expectLater(
          service((_) => body).client.check(48.5, 13.4, stateCode: 'BY'),
          failsToAnswer(),
          reason: name,
        );
        final result = await service(
          (_) => body,
          national: [13],
          stateCode: 'BY',
        ).client.check(48.5, 13.4, stateCode: 'BY');
        expect(result.national, isTrue, reason: name);
        expect(result.classes[RiverFloodScenario.hundred], 3, reason: name);
      }
    });
  });

  group('Nordrhein-Westfalen', () {
    String pixels(String key, String value) => jsonEncode({
      'type': 'FeatureCollection',
      'features': [
        for (final layer in [
          'Tiefen_Ueberflutungsgebiet_hw',
          'Tiefen_Ueberflutungsgebiet_mw',
          'Tiefen_Ueberflutungsgebiet_nw',
        ])
          {
            'type': 'Feature',
            'properties': {key: value},
            'layerName': layer,
          },
      ],
    });

    test('NoData is dry land', () async {
      final (:client, landAsked: _) = service(
        (_) => pixels('Classify.Pixel Value', 'NoData'),
      );
      final result = await client.check(51.2, 8.5, stateCode: 'NW');
      expect(result.classes, allDry);
    });

    test('an answer that cannot be read is not', () async {
      for (final (name, body) in [
        ('a maintenance page', maintenance),
        ('a WMS exception', wmsError),
        ('a renamed attribute', pixels('Classify.Pixelwert', '4.86')),
        // The raster answers NoData where it is dry; no pixel at all is
        // a place it does not cover.
        ('no pixel at all', noFeatures),
        ('no value', pixels('Classify.Pixel Value', '-9999')),
      ]) {
        await expectLater(
          service((_) => body).client.check(50.94, 6.96, stateCode: 'NW'),
          failsToAnswer(),
          reason: name,
        );
        final result = await service(
          (_) => body,
          national: [15],
          stateCode: 'NW',
        ).client.check(50.94, 6.96, stateCode: 'NW');
        expect(result.national, isTrue, reason: name);
        expect(result.classes[RiverFloodScenario.hundred], 5, reason: name);
      }
    });
  });

  test('the national map: a code outside the legend is not dry', () async {
    // 99 is nothing the legend knows; 23 is land behind a dike, which it
    // does, and which the map does not count as flooded.
    final unknown = service((_) => '', national: [99], stateCode: 'HE');
    await expectLater(
      unknown.client.check(50.1, 8.68, stateCode: 'HE'),
      failsToAnswer(),
    );
    // Water beside it is water all the same.
    final beside = service((_) => '', national: [99, 12], stateCode: 'HE');
    expect(
      (await beside.client.check(50.1, 8.68, stateCode: 'HE')).classes.values,
      everyElement(2),
    );

    final behindDikes = service((_) => '', national: [23], stateCode: 'HE');
    expect(
      (await behindDikes.client.check(50.1, 8.68, stateCode: 'HE')).classes,
      allDry,
    );
  });

  test('the national map: what could not be asked is not "no map"', () async {
    // As on 2026-12-23: the frequent flood answers, the other two have no
    // service that can be queried.
    final client = RiverFloodClient(
      httpClient: MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/layers')) {
          if (!path.contains('/Wassertiefen_live_RWH/')) {
            return utf8Response(arcGisError);
          }
          return utf8Response(
            jsonEncode({
              'layers': [
                {
                  'id': 47,
                  'name': 'DEHE',
                  'extent': {'xmin': 0, 'ymin': 0, 'xmax': 1e8, 'ymax': 1e8},
                  'drawingInfo': {
                    'renderer': {'field1': 'gridcode'},
                  },
                },
              ],
            }),
          );
        }
        return utf8Response('{"features":[]}');
      }),
    );
    final result = await client.check(50.1, 8.68, stateCode: 'HE');
    expect(result.classes, {RiverFloodScenario.frequent: 0});
    expect(result.unanswered, {
      RiverFloodScenario.hundred,
      RiverFloodScenario.extreme,
    });
    expect(
      RiverFloodResult.fromJson(
        jsonDecode(jsonEncode(result.toJson())),
      )!.unanswered,
      result.unanswered,
    );
  });

  group('answers kept from before', () {
    Map<String, Object?> kept(
      String? state,
      List<int> classes, {
      bool national = false,
    }) => {
      'covered': true,
      'stateCode': ?state,
      if (national) 'national': true,
      'classes': {
        for (final (i, scenario) in RiverFloodScenario.values.indexed)
          scenario.name: classes[i],
      },
    };

    test('a dry one from Niedersachsen is no longer believed', () {
      for (final json in [
        kept('NI', [0, 0, 0]),
        // From before a second Land came in; those were all this one's.
        kept(null, [0, 0, 0]),
      ]) {
        final result = RiverFloodResult.fromJson(json)!;
        expect(result.outdated, isTrue);
        expect(result.classes, isEmpty, reason: 'nobody can call it dry');
        expect(result.stateCode, 'NI');
        // Written back, it stays what it is.
        final again = RiverFloodResult.fromJson(
          jsonDecode(jsonEncode(result.toJson())),
        )!;
        expect(again.outdated, isTrue);
      }
    });

    test('one with water, and every other source, still is', () {
      for (final json in [
        // The attribute had its old name then, or there would be no water.
        kept('NI', [0, 4, 4]),
        kept('NI', [0, 0, 0], national: true),
        kept('BY', [0, 0, 0]),
        kept('NW', [0, 0, 0]),
        kept('SN', [0, 0, 0], national: true),
      ]) {
        final result = RiverFloodResult.fromJson(json)!;
        expect(result.outdated, isFalse);
        expect(result.classes, hasLength(3));
      }
    });

    test('a dry one read today stays dry when kept', () async {
      final (:client, landAsked: _) = service((_) => harz);
      final result = await client.check(51.8, 10.4, stateCode: 'NI');
      final again = RiverFloodResult.fromJson(
        jsonDecode(jsonEncode(result.toJson())),
      )!;
      expect(again.outdated, isFalse);
      expect(again.classes, allDry);
    });
  });
}
