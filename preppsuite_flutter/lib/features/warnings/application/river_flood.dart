import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'heavy_rain_hazard.dart' show samplePoints;
import '../../../core/http_client.dart';
import '../../../core/app_user_agent.dart';

/// River floods at one address, from the Land's own hazard maps (#124).
///
/// The EU Floods Directive has every Land map three floods -- frequent,
/// the hundred-year flood, and an extreme one -- with the water depth in
/// five classes the federal-state working group (LAWA) fixed for all of
/// them: up to 0.5 m, 0.5 to 1, 1 to 2, 2 to 4, over 4 m. The classes are
/// the same everywhere; the services are not. Each Land runs its own.
///
/// Niedersachsen, Bayern and Nordrhein-Westfalen are asked directly. Every
/// other Land comes from the national flood hazard map of the Federal
/// Institute of Hydrology (BfG), which gathers the Länder's maps into one
/// service (#148) -- Baden-Württemberg included, whose own depths are not
/// public (#131).
enum RiverFloodScenario {
  /// HQhäufig: a flood that comes often.
  frequent,

  /// HQ100: statistically once in a hundred years.
  hundred,

  /// HQextrem: a rare, extreme flood.
  extreme,
}

/// What one Land's map says about one place.
class RiverFloodResult {
  const RiverFloodResult({
    required this.covered,
    this.classes = const {},
    this.stateCode,
    this.national = false,
    this.unanswered = const {},
    this.checkedAt,
    this.outdated = false,
  });

  /// False where this app has no source for the Land.
  final bool covered;

  /// The Land whose map answered, which decides whose name the screen
  /// gives as the source. Results kept before a second Land came in
  /// carry none, and were all Niedersachsen's.
  final String? stateCode;

  /// Whether the answer came from the BfG's national map rather than the
  /// Land's own service -- for every Land but three, and for those three
  /// when their own service did not answer. The source line follows it.
  final bool national;

  /// The deepest LAWA class within the radius, 1 to 5, per scenario; 0
  /// where the map shows no water there; [floodDepthUnknown] where it shows
  /// water without a depth. A scenario missing here has no map at the
  /// place, which is not the same as dry.
  final Map<RiverFloodScenario, int> classes;

  /// The scenarios missing from [classes] because their map did not
  /// answer, or not so that this can read it, rather than because there is
  /// none here (#489).
  final Set<RiverFloodScenario> unanswered;

  /// When this map answered, where that was not the same check as the
  /// rest of the place: asked again on its own, or kept because it did
  /// not answer the last time.
  final DateTime? checkedAt;

  /// Kept from a version that could not tell "not flooded" from "not
  /// understood", and of the kind where that went wrong (#489). It carries
  /// no [classes], so that nothing can call the place dry by it; the
  /// screen says so and asks the map again.
  final bool outdated;

  bool get anyWater => classes.values.any((value) => value > 0);

  /// Which reading of the maps wrote a kept answer. 2 is the one that
  /// calls a place dry only where the map said so (#489); before it, the
  /// field was missing.
  static const _reading = 2;

  /// This answer with the time it was given, for a card that shows it
  /// beside one of another day.
  RiverFloodResult at(DateTime? when) => RiverFloodResult(
    covered: covered,
    classes: classes,
    unanswered: unanswered,
    stateCode: stateCode,
    national: national,
    outdated: outdated,
    checkedAt: checkedAt ?? when,
  );

  Map<String, Object?> toJson() => {
    'covered': covered,
    'stateCode': ?stateCode,
    if (national) 'national': true,
    'checkedAt': ?checkedAt?.toUtc().toIso8601String(),
    if (outdated) 'outdated': true else 'reading': _reading,
    'classes': {
      for (final entry in classes.entries) entry.key.name: entry.value,
    },
    if (unanswered.isNotEmpty)
      'unanswered': [for (final scenario in unanswered) scenario.name],
  };

  static RiverFloodResult? fromJson(Object? json) {
    if (json is! Map) return null;
    final stored = json['classes'];
    final covered = json['covered'] == true;
    final stateCode = json['stateCode'] as String? ?? (covered ? 'NI' : null);
    final national = json['national'] == true;
    final classes = {
      if (stored is Map)
        for (final scenario in RiverFloodScenario.values)
          if (stored[scenario.name] case final int value) scenario: value,
    };
    // Every answer of the NLWKN's service without water, unless this
    // reading wrote it: since the service renamed an attribute, at a time
    // nobody knows, each one came out dry (#489). One with water was read
    // before that. Judged here, where every kept answer comes through,
    // because this one also arrives from the household's other devices
    // and out of backups.
    final reading = json['reading'];
    final outdated =
        json['outdated'] == true ||
        covered &&
            stateCode == 'NI' &&
            !national &&
            (reading is! int || reading < _reading) &&
            classes.values.every((value) => value == 0);
    return RiverFloodResult(
      covered: covered,
      stateCode: stateCode,
      national: national,
      checkedAt: DateTime.tryParse('${json['checkedAt']}'),
      outdated: outdated,
      classes: outdated ? const {} : classes,
      unanswered: {
        if (json['unanswered'] case final List names)
          for (final scenario in RiverFloodScenario.values)
            if (names.contains(scenario.name)) scenario,
      },
    );
  }
}

/// Asks the Land's flood hazard map about one point.
class RiverFloodClient {
  RiverFloodClient({http.Client? httpClient})
    : _httpClient = httpClient ?? TimeoutClient();

  final http.Client _httpClient;

  /// The Länder this app has a source for: all of them, three directly
  /// and the rest through the national map.
  static const coveredStates = {
    'BB', 'BE', 'BW', 'BY', 'HB', 'HE', 'HH', 'MV', //
    'NI', 'NW', 'RP', 'SH', 'SL', 'SN', 'ST', 'TH',
  };

  /// Whether [stateCode] is answered by the national map rather than by
  /// the Land's own service.
  static bool isNational(String? stateCode) =>
      coveredStates.contains(stateCode) && !_sources.containsKey(stateCode);

  static final _sources = <String, _RiverSource>{
    'NI': _RiverSource(
      uri: _niedersachsenUri,
      parse: parseNiedersachsen,
    ),
    'BY': _RiverSource(
      uri: (lat, lon) => _wmsFeatureInfo(
        'https://www.lfu.bayern.de/gdi/wms/wasser/wassertiefen',
        _byLayers.keys,
        lat,
        lon,
        format: 'application/geojson',
      ),
      parse: parseBavaria,
    ),
    'NW': _RiverSource(
      uri: (lat, lon) => _wmsFeatureInfo(
        'https://www.wms.nrw.de/umwelt/wasser/HW_Gefahrenkarte',
        _nwLayers.keys,
        lat,
        lon,
        format: 'application/geo+json',
      ),
      parse: parseNorthRhineWestphalia,
    ),
  };

  /// The NLWKN's map service on the Lower Saxony environment portal. The
  /// water depths are raster layers 20 to 22, one per scenario.
  static const _niedersachsen =
      'https://www.umweltkarten-niedersachsen.de/arcgis/rest/services/'
      'HWSchutz_wms/MapServer/identify';

  static const _niLayers = {
    20: RiverFloodScenario.frequent,
    21: RiverFloodScenario.hundred,
    22: RiverFloodScenario.extreme,
  };

  /// The Bavarian LfU's "Wassertiefen" service: one layer per scenario,
  /// polygons that carry the class as text.
  static const _byLayers = {
    'wt_hqhaeufig': RiverFloodScenario.frequent,
    'wt_hq100': RiverFloodScenario.hundred,
    'wt_hqextrem': RiverFloodScenario.extreme,
  };

  /// The LANUV's hazard map for North Rhine-Westphalia, named after the
  /// probability: high (frequent), medium (HQ100), low (extreme). These
  /// are the flooded areas; the separate layers for land behind flood
  /// defences are left out, as the protected classes are in Niedersachsen.
  static const _nwLayers = {
    'Tiefen_Ueberflutungsgebiet_hw': RiverFloodScenario.frequent,
    'Tiefen_Ueberflutungsgebiet_mw': RiverFloodScenario.hundred,
    'Tiefen_Ueberflutungsgebiet_nw': RiverFloodScenario.extreme,
  };

  /// The deepest class around the point, per scenario, or a result that is
  /// not covered for a Land without a source. Throws when the service did
  /// not answer at all.
  Future<RiverFloodResult> check(
    double latitude,
    double longitude, {
    required String? stateCode,
  }) async {
    if (!coveredStates.contains(stateCode)) {
      return const RiverFloodResult(covered: false);
    }
    final source = _sources[stateCode];
    if (source == null) {
      return _checkNational(latitude, longitude, stateCode: stateCode!);
    }
    // Not complete where the Land's own service did not answer -- the
    // NLWKN's was out for an afternoon on 2026-10-09 -- or not in a way
    // this can read. The national map carries the same Land's maps, so the
    // household is not left without an answer.
    RiverFloodResult? own;
    try {
      own = await _checkLand(source, latitude, longitude, stateCode!);
    } on http.ClientException {
      own = null;
    }
    if (own != null && own.classes.length == RiverFloodScenario.values.length) {
      return own;
    }
    final water = own != null && own.anyWater ? own : null;
    try {
      final national = await _checkNational(
        latitude,
        longitude,
        stateCode: stateCode!,
      );
      return water == null ? national : _deeper(national, water);
    } on http.ClientException {
      // Water the Land's map did show is said all the same. What it did
      // not show is not.
      if (water != null) return water;
      rethrow;
    }
  }

  /// [national] with the water [own] found, where that is deeper.
  static RiverFloodResult _deeper(
    RiverFloodResult national,
    RiverFloodResult own,
  ) {
    int? deeper(int? a, int? b) {
      if (a == null || b == null) return a ?? b;
      return floodClassRank(a) >= floodClassRank(b) ? a : b;
    }

    final classes = {
      for (final scenario in RiverFloodScenario.values)
        scenario: ?deeper(national.classes[scenario], own.classes[scenario]),
    };
    return RiverFloodResult(
      covered: true,
      stateCode: national.stateCode,
      national: true,
      classes: classes,
      unanswered: national.unanswered.difference(classes.keys.toSet()),
    );
  }

  /// What the Land's own map says around the point, per scenario it can be
  /// taken at its word for.
  ///
  /// A class deeper than dry counts from any one point. Dry counts only
  /// where every point said so (#489): a point that did not answer, or
  /// answered something that cannot be read, may be the one in the water.
  /// Such a scenario is missing from the result.

  Future<RiverFloodResult> _checkLand(
    _RiverSource source,
    double latitude,
    double longitude,
    String stateCode,
  ) async {
    final points = samplePoints(latitude, longitude);
    final readings = <Map<RiverFloodScenario, int>>[];
    final silent = <(double, double)>[];
    for (var i = 0; i < points.length; i += 4) {
      final asked = points.skip(i).take(4).toList();
      final batch = await Future.wait([
        for (final (lat, lon) in asked) _get(source.uri(lat, lon)),
      ]);
      // Nobody at home: the other points are on the same host, and each
      // batch would wait out the same twenty seconds again (#270). The
      // same for one that has nothing to say that can be read -- a
      // maintenance page, a renamed attribute, a place off its rasters.
      final read = [
        for (final answer in batch)
          answer.body == null ? null : source.parse(answer.body!),
      ];
      if (read.every((reading) => reading == null || reading.isEmpty)) {
        throw http.ClientException('no answer from the flood map service');
      }
      for (final (index, reading) in read.indexed) {
        if (reading == null) {
          silent.add(asked[index]);
        } else {
          readings.add(reading);
        }
      }
    }
    // One of seventeen requests lost on the way is asked once more, so
    // that it does not cost the other sixteen their word.
    for (final (lat, lon) in silent) {
      final body = (await _get(source.uri(lat, lon))).body;
      readings.add(body == null ? const {} : source.parse(body));
    }

    final classes = <RiverFloodScenario, int>{};
    for (final scenario in RiverFloodScenario.values) {
      final said = [for (final reading in readings) ?reading[scenario]];
      final deepest = said.fold(0, max);
      if (deepest > 0 || said.length == points.length) {
        classes[scenario] = deepest;
      }
    }
    return RiverFloodResult(
      covered: true,
      classes: classes,
      unanswered: RiverFloodScenario.values.toSet().difference(
        classes.keys.toSet(),
      ),
      stateCode: stateCode,
    );
  }

  /// The BfG's national flood hazard map, third cycle: one ArcGIS map
  /// service per scenario for rivers (`RW`), and in each a polygon layer
  /// per Land -- found on 2026-10-09 at geoportal.bafg.de.
  static const _national = 'https://geoportal.bafg.de/arcgis3/rest/services';

  /// The services that may answer each scenario, best first; the first
  /// one whose layers can be queried is used.
  ///
  /// A list and not one name, because the BfG moves them. The three
  /// services of `nHWGK_HWRK_2027` were gone by 2026-11-03 ("not
  /// started"), and the map went dark for every Land without a service of
  /// its own (#261). Their successors in `nHWGK_HWRK_live` come in pairs,
  /// and of each pair only one could be queried then, a different one per
  /// scenario; for the extreme flood neither could. By 2026-12-23 the
  /// hundred-year flood had gone the same way. A scenario none of them
  /// answers is [RiverFloodResult.unanswered], which the screen says, and
  /// one that becomes queryable later is taken up without a release.
  static const _nationalServices = {
    RiverFloodScenario.frequent: [
      'nHWGK_HWRK_live/Wassertiefen_live_RWH',
      'nHWGK_HWRK_live/Wassertiefen_RW_H_live',
      'nHWGK_HWRK_2027/RWHi',
    ],
    RiverFloodScenario.hundred: [
      'nHWGK_HWRK_live/Wassertiefen_RW_M_live',
      'nHWGK_HWRK_live/Wassertiefen_live_RWM',
      'nHWGK_HWRK_2027/RWMe',
    ],
    RiverFloodScenario.extreme: [
      'nHWGK_HWRK_live/Wassertiefen_RW_L_live',
      'nHWGK_HWRK_live/Wassertiefen_live_RWL',
      'nHWGK_HWRK_2027/RWLo',
    ],
  };

  /// The layers of each national service, read once per client: a check
  /// asks three services, and a second check from the same screen need not
  /// list them again.
  final _nationalLayers = <String, Future<List<NationalFloodLayer>>>{};

  /// The deepest class within 25 m, from whichever Land layers of the
  /// national map cover the point.
  ///
  /// The layers are named after their Land (`DENW`, `DEHE`), except that
  /// one in each service is called "Wassertiefen" and holds a different
  /// Land each time -- Saxony for the frequent and the hundred-year flood,
  /// Baden-Württemberg for the extreme one. So the household's own layer
  /// is the one with its Land's name or, where there is none, an unnamed
  /// one whose extent holds the point.
  ///
  /// Only that layer says whether a scenario is mapped here. The extents
  /// are rectangles and overlap: Rhineland-Palatinate's reaches over
  /// Saarbrücken, and asking it there answered "dry" for a flood the
  /// Saarland never mapped. Other Länder's layers around the point are
  /// still asked, for a river on the border, but they can only add water.
  /// A scenario without its own layer and without water from a neighbour
  /// is left out of the result, which the screen shows as "no map".
  Future<RiverFloodResult> _checkNational(
    double latitude,
    double longitude, {
    required String stateCode,
  }) async {
    final (x, y) = webMercator(latitude, longitude);
    final classes = <RiverFloodScenario, int>{};
    final unanswered = <RiverFloodScenario>{};
    // Whether any service listed its layers, whether any had one here, and
    // whether any of those answered. Layers here that all stayed silent
    // are a failure, not dry land.
    var listed = false;
    var asked = false;
    var heardAny = false;
    for (final MapEntry(key: scenario, value: candidates)
        in _nationalServices.entries) {
      final String service;
      final List<NationalFloodLayer> layers;
      try {
        (service, layers) = await _queryableService(candidates);
      } on _Unreachable {
        // Every other service is on the same host (#270).
        throw http.ClientException('the national flood map did not answer');
      } on Object {
        unanswered.add(scenario);
        continue;
      }
      listed = true;
      final own = ownNationalLayers(layers, stateCode, x, y);
      final neighbours = [
        for (final layer in layers)
          if (!own.contains(layer) &&
              layer.name.startsWith('DE') &&
              layer.contains(x, y))
            layer,
      ];
      if (own.isEmpty && neighbours.isEmpty) continue;
      asked = true;
      var deepest = 0;
      var heardOwn = false;
      for (final layer in [...own, ...neighbours]) {
        final answer = await _get(
          _nationalQuery(service, layer.id, latitude, longitude),
        );
        if (!answer.reached) {
          throw http.ClientException('the national flood map did not answer');
        }
        final body = answer.body;
        // An answer whose polygons do not carry the field is as good as
        // none: read as "no codes", it was dry land.
        final codes = body == null
            ? null
            : parseNationalCodes(body, layer.field);
        if (codes == null) continue;
        final depths = [for (final code in codes) nationalFloodClass(code)];
        for (final depth in depths.nonNulls) {
          if (floodClassRank(depth) > floodClassRank(deepest)) deepest = depth;
        }
        // Likewise a code the legend does not have, unless there is water
        // here anyway (#489).
        if (depths.contains(null) && !depths.any((depth) => (depth ?? 0) > 0)) {
          continue;
        }
        heardAny = true;
        if (own.contains(layer)) heardOwn = true;
      }
      if (heardOwn || deepest > 0) {
        classes[scenario] = deepest;
      } else if (own.isNotEmpty) {
        unanswered.add(scenario);
      }
    }
    if (!listed || asked && !heardAny) {
      throw http.ClientException('no answer from the national flood map');
    }
    return RiverFloodResult(
      covered: true,
      classes: classes,
      unanswered: unanswered,
      stateCode: stateCode,
      national: true,
    );
  }

  /// The first of [candidates] with layers that can be queried, and those
  /// layers. Throws when there is none, and [_Unreachable] as soon as the
  /// host does not answer at all.
  ///
  /// A service that is gone, stopped or only drawable gives way to the
  /// next one; a host that is silent does not. All candidates are on it,
  /// and asking each in turn waited twenty seconds apiece -- three
  /// minutes over the three scenarios before the screen could say "not
  /// reachable" (#270).
  Future<(String, List<NationalFloodLayer>)> _queryableService(
    List<String> candidates,
  ) async {
    for (final service in candidates) {
      try {
        return (service, await _layersOf(service));
      } on _Unreachable {
        rethrow;
      } on Object {
        // Gone, stopped or only drawable: the next one.
      }
    }
    throw http.ClientException('no national service for this scenario');
  }

  Future<List<NationalFloodLayer>> _layersOf(String service) {
    final cached = _nationalLayers[service];
    if (cached != null) return cached;
    final loading = () async {
      final answer = await _get(
        Uri.parse('$_national/$service/MapServer/layers?f=json'),
      );
      if (!answer.reached) throw const _Unreachable();
      final body = answer.body;
      final layers = body == null ? null : parseNationalLayers(body);
      if (layers == null || layers.isEmpty) {
        throw http.ClientException('no layers in $service');
      }
      return layers;
    }();
    _nationalLayers[service] = loading;
    // A failed read is not kept; the next check asks again. The failure
    // itself is for whoever awaits [loading].
    unawaited(
      loading.then<void>(
        (_) {},
        onError: (Object _) {
          // A block body: returning the removed future would hand the same
          // error on a second time, unhandled.
          unawaited(_nationalLayers.remove(service));
        },
      ),
    );
    return loading;
  }

  /// An ArcGIS query for the polygons within about 25 m of the point.
  static Uri _nationalQuery(
    String service,
    int layer,
    double latitude,
    double longitude,
  ) {
    const metres = 25.0;
    final dLat = metres / 111320;
    final dLon = metres / (111320 * cos(latitude * pi / 180));
    return Uri.parse('$_national/$service/MapServer/$layer/query').replace(
      queryParameters: {
        'geometry':
            '${longitude - dLon},${latitude - dLat},'
            '${longitude + dLon},${latitude + dLat}',
        'geometryType': 'esriGeometryEnvelope',
        'inSR': '4326',
        'spatialRel': 'esriSpatialRelIntersects',
        'outFields': '*',
        'returnGeometry': 'false',
        'f': 'json',
      },
    );
  }

  /// The body of an answer, or null for a refusal; [reached] is false
  /// where nothing came back at all -- no connection, or nothing within
  /// the time -- which, unlike a refusal, holds for the whole host.
  Future<({String? body, bool reached})> _get(Uri uri) async {
    final http.Response response;
    try {
      response = await _httpClient
          .get(uri, headers: {'User-Agent': currentAppUserAgent()})
          .timeout(const Duration(seconds: 20));
    } on Object {
      return (body: null, reached: false);
    }
    if (response.statusCode != 200) return (body: null, reached: true);
    return (
      body: utf8.decode(response.bodyBytes, allowMalformed: true),
      reached: true,
    );
  }

  static Uri _niedersachsenUri(double latitude, double longitude) {
    const half = 0.002;
    return Uri.parse(_niedersachsen).replace(
      queryParameters: {
        'geometry': '$longitude,$latitude',
        'geometryType': 'esriGeometryPoint',
        'sr': '4326',
        'layers': 'all:${_niLayers.keys.join(',')}',
        'tolerance': '0',
        'mapExtent':
            '${longitude - half},${latitude - half},'
            '${longitude + half},${latitude + half}',
        'imageDisplay': '400,400,96',
        'returnGeometry': 'false',
        'f': 'json',
      },
    );
  }

  /// A WMS 1.3.0 GetFeatureInfo for the centre pixel of a small window
  /// around the point. In EPSG:4326 under 1.3.0 the axes are latitude
  /// first.
  static Uri _wmsFeatureInfo(
    String base,
    Iterable<String> layers,
    double latitude,
    double longitude, {
    required String format,
  }) {
    const half = 0.0005;
    final names = layers.join(',');
    return Uri.parse(base).replace(
      queryParameters: {
        'SERVICE': 'WMS',
        'VERSION': '1.3.0',
        'REQUEST': 'GetFeatureInfo',
        'LAYERS': names,
        'QUERY_LAYERS': names,
        'STYLES': '',
        'CRS': 'EPSG:4326',
        'BBOX':
            '${latitude - half},${longitude - half},'
            '${latitude + half},${longitude + half}',
        'WIDTH': '11',
        'HEIGHT': '11',
        'I': '5',
        'J': '5',
        'INFO_FORMAT': format,
        'FEATURE_COUNT': '10',
      },
    );
  }
}

/// The national map's host did not answer at all (#270).
class _Unreachable implements Exception {
  const _Unreachable();
}

class _RiverSource {
  const _RiverSource({required this.uri, required this.parse});

  final Uri Function(double latitude, double longitude) uri;

  /// What one answer says, per scenario: the class of the water, 0 where it
  /// says there is none, and nothing for a scenario it does not speak of.
  /// Empty for a body that is no answer at all. Dry is never the default
  /// (#489).
  final Map<RiverFloodScenario, int> Function(String body) parse;
}

/// The LAWA class for a water depth in metres: up to 0.5 m, 0.5 to 1, 1 to
/// 2, 2 to 4, over 4; 0 for none, and null for a number that is no depth,
/// such as a raster's -9999.
int? lawaClassForMetres(double metres) {
  if (!metres.isFinite || metres < 0) return null;
  if (metres == 0) return 0;
  if (metres <= 0.5) return 1;
  if (metres <= 1) return 2;
  if (metres <= 2) return 3;
  if (metres <= 4) return 4;
  return 5;
}

/// The features of a GeoJSON GetFeatureInfo answer, each with the layer
/// it came from. Null when the body is not such an answer, or holds a
/// feature that does not say what it is: a list of features is only as
/// good as every entry in it, because what cannot be placed may be the
/// water.
List<(RiverFloodScenario, Map)>? _featuresOf(
  String body,
  Map<String, RiverFloodScenario> layers,
) {
  final Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    return null;
  }
  final features = decoded is Map ? decoded['features'] : null;
  if (features is! List) return null;
  final found = <(RiverFloodScenario, Map)>[];
  for (final feature in features) {
    if (feature is! Map) return null;
    final scenario = layers[feature['layerName']];
    final properties = feature['properties'];
    if (scenario == null || properties is! Map) return null;
    found.add((scenario, properties));
  }
  return found;
}

/// What one answer from the Bavarian LfU says per scenario.
///
/// Each polygon names its class in words, read off the live service on
/// 2026-10-08 at Passau: "größer 0 - 0,5 m", "größer 0,5 - 1,0 m",
/// "größer 1,0 - 2,0 m", "größer 2,0 - 4,0 m", "größer 4,0 m" -- the five
/// LAWA classes, told apart by their lower bound. These are polygons, so a
/// layer with none at the place says it stays dry. One that is there and
/// says "nicht ermittelt", or anything else that is none of the five, says
/// nothing about its scenario; it is not dry for that.
Map<RiverFloodScenario, int> parseBavaria(String body) {
  final features = _featuresOf(body, RiverFloodClient._byLayers);
  if (features == null) return const {};
  final classes = <RiverFloodScenario, int>{};
  for (final scenario in RiverFloodScenario.values) {
    final depths = [
      for (final (layer, properties) in features)
        if (layer == scenario) _bavarianClass(properties['Überflutungstiefe']),
    ];
    final known = depths.nonNulls;
    if (known.isEmpty && depths.isNotEmpty) continue;
    classes[scenario] = known.fold(0, max);
  }
  return classes;
}

int? _bavarianClass(Object? text) {
  if (text is! String) return null;
  final match = RegExp(
    r'^größer\s+(\d+(?:,\d+)?)\s*(?:-\s*(\d+(?:,\d+)?)\s*)?m$',
  ).firstMatch(text.trim());
  if (match == null) return null;
  final lower = double.parse(match.group(1)!.replaceAll(',', '.'));
  final upper = match.group(2);
  return switch ((lower, upper)) {
    (0, '0,5') => 1,
    (0.5, '1,0') => 2,
    (1, '2,0') => 3,
    (2, '4,0') => 4,
    (4, null) => 5,
    _ => null,
  };
}

/// What one answer from the NRW hazard map says per scenario.
///
/// NRW answers with the computed depth itself, in metres, as the raster's
/// pixel value -- 4.86 at the Rhine in Cologne on 2026-10-08 -- and
/// "NoData" where the flood does not reach. Its own class number beside
/// it follows a scheme of its own (7.1 m came back as class 4), so the
/// depth is put into the LAWA classes here rather than trusting that.
///
/// A raster always has a pixel, so a layer that does not answer at all is
/// one that does not reach the place, not dry land.
Map<RiverFloodScenario, int> parseNorthRhineWestphalia(String body) {
  final classes = <RiverFloodScenario, int>{};
  for (final (scenario, properties)
      in _featuresOf(body, RiverFloodClient._nwLayers) ??
          const <(RiverFloodScenario, Map)>[]) {
    final value = '${properties['Classify.Pixel Value']}';
    final metres = double.tryParse(value);
    final depth = _isNoData(value)
        ? 0
        : metres == null
        ? null
        : lawaClassForMetres(metres);
    if (depth != null) classes[scenario] = max(classes[scenario] ?? 0, depth);
  }
  return classes;
}

/// What an ArcGIS raster says for a cell without a value: here, one the
/// flood does not reach.
bool _isNoData(Object? value) => '$value'.trim().toLowerCase() == 'nodata';

/// Where the NLWKN's answer carries the pixel value, best first. The
/// attribute was `UniqueValue.Pixelwert` when this was written and
/// `UniqueValue.Pixel Value` by 2026-12-23 -- the language of whoever
/// published the service last, by the look of it. The raster's own value
/// says the same where there is one, and is missing for "NoData".
const _niValueAttributes = [
  'UniqueValue.Pixel Value',
  'UniqueValue.Pixelwert',
  'Raster.value',
];

/// What one answer from the NLWKN service says per scenario.
///
/// Each layer answers a pixel value. The service does not publish which
/// value is which class, so it was read off the rendered map on
/// 2026-10-07 against the legend's own colours: 1 to 5 in the frequent and
/// the hundred-year layer, 11 to 15 in the extreme one, each the five LAWA
/// classes in order. "NoData" is a cell the flood does not reach. The
/// extreme layer's legend also has five "protected" classes behind flood
/// defences, which no sample turned up; a value that is none of the known
/// ones says nothing here, neither water nor dry.
///
/// These are rasters, and each layer answers for every point within its
/// rectangle. No answer from one is therefore not "dry": it is what the
/// service says for a layer number it does not have, and for Cuxhaven,
/// which lies north of them (#489).
Map<RiverFloodScenario, int> parseNiedersachsen(String body) {
  final Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    return const {};
  }
  final results = decoded is Map ? decoded['results'] : null;
  if (results is! List) return const {};
  final classes = <RiverFloodScenario, int>{};
  for (final result in results) {
    if (result is! Map) continue;
    final scenario = RiverFloodClient._niLayers[result['layerId']];
    final attributes = result['attributes'];
    if (scenario == null || attributes is! Map) continue;
    final value = [
      for (final name in _niValueAttributes) ?attributes[name],
    ].firstOrNull;
    final depthClass = _isNoData(value)
        ? 0
        : switch (int.tryParse('$value')) {
            final int code
                when code >= 1 &&
                    code <= 5 &&
                    scenario != RiverFloodScenario.extreme =>
              code,
            final int code
                when code >= 11 &&
                    code <= 15 &&
                    scenario == RiverFloodScenario.extreme =>
              code - 10,
            _ => null,
          };
    if (depthClass != null) {
      classes[scenario] = max(classes[scenario] ?? 0, depthClass);
    }
  }
  return classes;
}

/// A Land's polygon layer in one service of the national map.
class NationalFloodLayer {
  const NationalFloodLayer({
    required this.id,
    required this.name,
    required this.field,
    required this.xmin,
    required this.ymin,
    required this.xmax,
    required this.ymax,
  });

  final int id;
  final String name;

  /// The attribute holding the class code. Every Land named it its own
  /// way -- `T_class`, `gridcode`, `SIGD_CD`, `WT_KL`, `rastervalue` --
  /// and the layer's own renderer says which.
  final String field;

  /// The layer's extent in Web Mercator.
  final double xmin, ymin, xmax, ymax;

  bool contains(double x, double y) =>
      x >= xmin && x <= xmax && y >= ymin && y <= ymax;
}

/// The layers of [layers] that belong to [stateCode] at the point
/// [x], [y] (Web Mercator): the one named after the Land, or -- where the
/// service has none by that name -- an unnamed one whose extent holds the
/// point.
List<NationalFloodLayer> ownNationalLayers(
  List<NationalFloodLayer> layers,
  String stateCode,
  double x,
  double y,
) {
  final named = [
    for (final layer in layers)
      if (layer.name == 'DE$stateCode') layer,
  ];
  if (named.isNotEmpty) return named;
  return [
    for (final layer in layers)
      if (!layer.name.startsWith('DE') && layer.contains(x, y)) layer,
  ];
}

/// The layers of one national service, from its `layers?f=json`: those
/// that can be queried and have a field that holds the class.
///
/// A layer only drawn (`capabilities` without `Query`) is left out, so a
/// service with nothing else counts as having no layers and the next
/// candidate is asked.
List<NationalFloodLayer> parseNationalLayers(String body) {
  final Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    return const [];
  }
  final layers = decoded is Map ? decoded['layers'] : null;
  if (layers is! List) return const [];
  final found = <NationalFloodLayer>[];
  for (final layer in layers) {
    if (layer is! Map) continue;
    final id = layer['id'];
    final extent = layer['extent'];
    final capabilities = layer['capabilities'];
    if (capabilities is String && !capabilities.contains('Query')) continue;
    final renderer = (layer['drawingInfo'] as Map?)?['renderer'];
    final field = nationalClassField(
      renderer is Map ? renderer['field1'] : null,
      layer['fields'],
    );
    if (id is! int || extent is! Map || field == null) continue;
    double? at(String key) => (extent[key] as num?)?.toDouble();
    final (xmin, ymin, xmax, ymax) = (
      at('xmin'),
      at('ymin'),
      at('xmax'),
      at('ymax'),
    );
    if (xmin == null || ymin == null || xmax == null || ymax == null) {
      continue;
    }
    found.add(
      NationalFloodLayer(
        id: id,
        name: '${layer['name']}',
        field: field,
        xmin: xmin,
        ymin: ymin,
        xmax: xmax,
        ymax: ymax,
      ),
    );
  }
  return found;
}

/// The attribute of a layer that holds the class code: the one its
/// renderer draws by, [drawn], where the layer's [fields] list it.
///
/// The renderer is not always right about it. In the hundred-year
/// service of 2026-11, Saxony's layer is drawn by `LEGENDE`, and its
/// polygons carry `T_Class` and nothing else; Hamburg's and
/// Mecklenburg-Western Pomerania's in the extreme one likewise (#261).
/// Read by the renderer's word, every answer there was empty, which is
/// dry land. So a field the layer does not list gives way to the one
/// attribute of its own the layer has, or else to `T_Class`; a layer
/// with neither has no field, and is left out. Without a list of fields
/// the renderer is taken at its word.
String? nationalClassField(Object? drawn, Object? fields) {
  if (fields is! List) return drawn is String ? drawn : null;
  final names = [
    for (final field in fields)
      if (field is Map && field['name'] is String) field['name'] as String,
  ];
  String? listed(String name) {
    for (final candidate in names) {
      if (candidate.toLowerCase() == name.toLowerCase()) return candidate;
    }
    return null;
  }

  if (drawn is String && listed(drawn) != null) return drawn;
  final own = [
    for (final name in names)
      if (!_bookkeepingFields.contains(name.toLowerCase())) name,
  ];
  if (own.length == 1) return own.single;
  return listed('T_Class');
}

/// What every layer carries besides its data, lower case.
const _bookkeepingFields = {
  'objectid',
  'fid',
  'id',
  'orig_fid',
  'shape',
  'shape_length',
  'shape_leng',
  'shape_area',
};

/// The class codes in a query answer, read from [field] whatever case the
/// Land wrote it in.
///
/// Null when the answer cannot be read: not JSON, no list of polygons,
/// or polygons none of which carries [field]. Only an empty list is dry
/// land.
List<int>? parseNationalCodes(String body, String field) {
  final Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    return null;
  }
  final features = decoded is Map ? decoded['features'] : null;
  if (features is! List) return null;
  final wanted = field.toLowerCase();
  final codes = [
    for (final feature in features)
      if (feature is Map && feature['attributes'] is Map)
        for (final MapEntry(:key, :value)
            in (feature['attributes'] as Map).entries)
          if ('$key'.toLowerCase() == wanted) ?int.tryParse('$value'.trim()),
  ];
  if (features.isNotEmpty && codes.isEmpty) return null;
  return codes;
}

/// A depth no map put a figure to: flooded, depth not given.
const floodDepthUnknown = 6;

/// The app's class for one code of the national map's legend, 0 for one
/// it does not count as water, or null for one the legend does not have.
///
/// The legend, read off the service on 2026-10-09: 11 to 15 the five LAWA
/// classes; 31 to 35 the same, "nachrichtlich" -- taken over from another
/// authority, and water all the same; 16 and 17 Saxony's own two, 0.5 to
/// 2 m and over 2 m, put at the deeper of the classes they span; 18
/// flooded without a depth. 21 to 25 are areas behind flood defences,
/// not counted as the Länder's own services are not.
int? nationalFloodClass(int code) => switch (code) {
  >= 11 && <= 15 => code - 10,
  >= 31 && <= 35 => code - 30,
  16 => 3,
  17 => 4,
  18 => floodDepthUnknown,
  >= 21 && <= 25 => 0,
  _ => null,
};

/// How deep a class is, for keeping the deepest: a known depth outranks
/// "flooded, depth not given", which outranks dry.
double floodClassRank(int depthClass) =>
    depthClass == floodDepthUnknown ? 0.5 : depthClass.toDouble();

/// [latitude] and [longitude] in Web Mercator (EPSG:3857) metres.
(double, double) webMercator(double latitude, double longitude) {
  const radius = 6378137.0;
  final x = radius * longitude * pi / 180;
  final y = radius * log(tan(pi / 4 + latitude * pi / 360));
  return (x, y);
}
