import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/features/maps/application/online_map_tiles.dart';

/// OpenFreeMap's description as the server sends it, cut down to what the
/// app reads. The path carries the date of a planet build.
const openFreeMapTemplate =
    'https://tiles.openfreemap.org/planet/20261122_124456_pt/{z}/{x}/{y}.pbf';

String openFreeMapDescription({String template = openFreeMapTemplate}) =>
    jsonEncode({
      'tilejson': '3.0.0',
      'tiles': [template],
      'minzoom': 0,
      'maxzoom': 14,
      'attribution':
          '<a href="https://openfreemap.org">OpenFreeMap</a> '
          '<a href="https://www.openmaptiles.org/">&copy; OpenMapTiles</a> '
          'Data from <a href="https://www.openstreetmap.org/copyright">'
          'OpenStreetMap</a>',
      'vector_layers': [
        {'id': 'water'},
        {'id': 'transportation'},
      ],
    });

/// An online map that never leaves the test: the description arrives at
/// once, and every tile is one the server does not have, which the
/// renderer draws as empty.
OpenFreeMapTileProvider fakeOnlineTiles({void Function()? onFailure}) =>
    OpenFreeMapTileProvider(
      httpClient: MockClient((request) async {
        if (request.url.path == '/planet') {
          return http.Response(openFreeMapDescription(), 200);
        }
        return http.Response('', 404);
      }),
      onFailure: onFailure,
    );
