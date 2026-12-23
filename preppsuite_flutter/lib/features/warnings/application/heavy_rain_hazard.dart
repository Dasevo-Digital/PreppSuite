import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../../../core/private_preferences.dart';
import 'river_flood.dart';
import '../../../core/http_client.dart';

/// Where water runs and stands after a cloudburst, at one address (#115).
///
/// The Bundesamt für Kartographie und Geodäsie publishes a nationwide
/// *Hinweiskarte Starkregengefahren*: a simulation of two rainfall events
/// over the whole terrain, with the deepest water and the fastest flow
/// each cell sees. Open data under dl-de/by-2-0, no key.
///
/// Three things about the service decide the shape of this file:
///
/// * **The legend is the BKG's.** Depth in centimetres in seven classes,
///   flow in metres a second in five; both are written here exactly as the
///   service's own legend draws them, and nothing is said about a class
///   that the legend does not say. The map is a *Hinweis*: it ignores the
///   sewers and infiltration, so every drop runs off on the surface.
/// * **A house is often a hole in the map.** The cell under a building
///   answers `-9999`, no value. The question a household has is whether
///   water reaches the walls, so the answer is the deepest water within
///   [hazardRadiusMetres] of the point, sampled on two rings.
/// * **Not every state is in it.** Each state is its own layer, and
///   Baden-Württemberg and Bayern have none. A neighbouring state's layer
///   answers `0` well past its own border, so a point in one of those two
///   is reported as not covered rather than as dry.
enum HeavyRainScenario {
  /// Statistically once in a hundred years.
  exceptional('agw'),

  /// 100 mm in an hour (90 mm in Nordrhein-Westfalen).
  extreme('extrem');

  const HeavyRainScenario(this.layerSuffix);

  final String layerSuffix;
}

/// The BKG legend's depth classes, lower bounds in centimetres.
///
/// The first is "unter 10 cm", which the map does not colour.
const heavyRainDepthBoundsCm = [10, 30, 50, 100, 200, 400];

/// The BKG legend's flow classes, lower bounds in metres per second.
/// "Unter 0,2 m/s" is not coloured.
const heavyRainVelocityBounds = [0.2, 0.5, 1.0, 2.0];

/// The class [value] falls in: 0 for below the first bound, then 1 for
/// the first coloured class and so on.
int classOf(num value, List<num> bounds) {
  var index = 0;
  while (index < bounds.length && value >= bounds[index]) {
    index++;
  }
  return index;
}

/// How far around the point the water is looked for.
const hazardRadiusMetres = 25.0;

/// What one scenario does around the point.
class HeavyRainScenarioResult {
  const HeavyRainScenarioResult({this.maxDepthCm, this.maxVelocity});

  /// The deepest water within the radius, in centimetres. Null when no
  /// sampled cell carried a value.
  final double? maxDepthCm;

  /// The fastest flow within the radius, in metres per second.
  final double? maxVelocity;

  int? get depthClass =>
      maxDepthCm == null ? null : classOf(maxDepthCm!, heavyRainDepthBoundsCm);

  int? get velocityClass => maxVelocity == null
      ? null
      : classOf(maxVelocity!, heavyRainVelocityBounds);

  Map<String, Object?> toJson() => {
    'maxDepthCm': maxDepthCm,
    'maxVelocity': maxVelocity,
  };

  static HeavyRainScenarioResult fromJson(Object? json) {
    if (json is! Map) return const HeavyRainScenarioResult();
    return HeavyRainScenarioResult(
      maxDepthCm: (json['maxDepthCm'] as num?)?.toDouble(),
      maxVelocity: (json['maxVelocity'] as num?)?.toDouble(),
    );
  }
}

/// One answer for one place, kept for the day there is no network.
class HeavyRainHazard {
  const HeavyRainHazard({
    required this.latitude,
    required this.longitude,
    required this.checkedAt,
    required this.covered,
    this.placeName,
    this.stateName,
    this.results = const {},
    this.river,
  });

  final double latitude;
  final double longitude;
  final String? placeName;

  /// The state the point was found in, as the reverse lookup named it.
  final String? stateName;
  final DateTime checkedAt;

  /// False where the BKG has no layer for the state.
  final bool covered;
  final Map<HeavyRainScenario, HeavyRainScenarioResult> results;

  /// The river flood map of the Land, where this app has one (#124). Null
  /// for an answer kept from before it was asked.
  final RiverFloodResult? river;

  /// This answer with another word from the river map.
  HeavyRainHazard withRiver(RiverFloodResult? river) => HeavyRainHazard(
    latitude: latitude,
    longitude: longitude,
    placeName: placeName,
    stateName: stateName,
    checkedAt: checkedAt,
    covered: covered,
    results: results,
    river: river,
  );

  /// Whether any scenario, rain or river, puts water within reach.
  bool get anyWater =>
      results.values.any((r) => (r.depthClass ?? 0) > 0) ||
      (river?.anyWater ?? false);

  Map<String, Object?> toJson() => {
    'reading': _reading,
    'latitude': latitude,
    'longitude': longitude,
    'placeName': placeName,
    'stateName': stateName,
    'checkedAt': checkedAt.toUtc().toIso8601String(),
    'covered': covered,
    'results': {
      for (final entry in results.entries) entry.key.name: entry.value.toJson(),
    },
    'river': river?.toJson(),
  };

  /// Which reading of the map wrote a kept answer. 2 is the one that takes
  /// "hardly any water" from the state's own layer alone (#489); before
  /// it, the field was missing.
  static const _reading = 2;

  static HeavyRainHazard? fromJson(Object? json) {
    if (json is! Map) return null;
    final latitude = (json['latitude'] as num?)?.toDouble();
    final longitude = (json['longitude'] as num?)?.toDouble();
    final checkedAt = DateTime.tryParse('${json['checkedAt']}');
    if (latitude == null || longitude == null || checkedAt == null) {
      return null;
    }
    final results = json['results'];
    final stateName = json['stateName'] as String?;
    final reading = json['reading'];
    // Kept by a version that took a neighbour's zero for this place's:
    // where the state has no such layer, or nobody knew which state it is,
    // that zero was nobody's word for here.
    bool neighbours(HeavyRainScenario scenario) =>
        (reading is! int || reading < _reading) &&
        (stateName == null ||
            stateName == 'Saarland' && scenario == HeavyRainScenario.extreme);
    HeavyRainScenarioResult result(HeavyRainScenario scenario, Object? kept) {
      final value = HeavyRainScenarioResult.fromJson(kept);
      return value.depthClass == 0 && neighbours(scenario)
          ? const HeavyRainScenarioResult()
          : value;
    }

    return HeavyRainHazard(
      latitude: latitude,
      longitude: longitude,
      placeName: json['placeName'] as String?,
      stateName: stateName,
      checkedAt: checkedAt,
      covered: json['covered'] != false,
      river: RiverFloodResult.fromJson(json['river']),
      results: {
        if (results is Map)
          for (final scenario in HeavyRainScenario.values)
            if (results[scenario.name] != null)
              scenario: result(scenario, results[scenario.name]),
      },
    );
  }
}

/// Asks the BKG's map service about one point.
class HeavyRainClient {
  HeavyRainClient({http.Client? httpClient})
    : _httpClient = httpClient ?? TimeoutClient();

  final http.Client _httpClient;

  static const _endpoint = 'https://sgx.geodatenzentrum.de/wms_starkregen';

  /// The states the BKG has no layer for. Checked against the service's
  /// own capabilities on 2026-10-06; a state added later shows up as data
  /// the moment it is there, because the group layers are what is asked.
  static const uncoveredStates = {'BW', 'BY'};

  /// The four group layers, one request per sample point for all of them.
  static const _layers = [
    'tiefe_agw',
    'tiefe_extrem',
    'geschwindigkeit_agw',
    'geschwindigkeit_extrem',
  ];

  /// The deepest water and fastest flow within [hazardRadiusMetres] of the
  /// point, per scenario.
  ///
  /// Water counts whichever state's layer shows it. "Hardly any" counts
  /// only from the layer of [stateCode] (#489): the neighbours' layers
  /// answer 0 tens of kilometres past their border, so a building in
  /// Braunschweig was dry by Sachsen-Anhalt's word, and all of the
  /// Saarland, which has no layer for the extreme rain, by
  /// Rheinland-Pfalz's. A scenario without a word from its own state has no
  /// value, and so has every dry one where the state is not known.
  ///
  /// Throws when the service gives no answer that can be read, or leaves
  /// a point open that could be the wet one.
  Future<Map<HeavyRainScenario, HeavyRainScenarioResult>> check(
    double latitude,
    double longitude, {
    String? stateCode,
  }) async {
    final points = samplePoints(latitude, longitude);
    final answers = <List<HeavyRainReading>?>[];
    // A few at a time: seventeen requests to a public service is fine,
    // seventeen at once is impolite.
    for (var i = 0; i < points.length; i += 4) {
      final batch = points.skip(i).take(4);
      answers.addAll(
        await Future.wait([
          for (final (lat, lon) in batch) _sample(lat, lon),
        ]),
      );
    }
    if (answers.every((answer) => answer == null)) {
      throw http.ClientException('no answer from the BKG map service');
    }
    // One lost on the way is asked once more.
    for (final (index, (lat, lon)) in points.indexed) {
      answers[index] ??= await _sample(lat, lon);
    }

    final depth = <HeavyRainScenario, double>{};
    final velocity = <HeavyRainScenario, double>{};
    for (final reading in answers.nonNulls.expand((answer) => answer)) {
      final water =
          reading.value >=
          (reading.isDepth
              ? heavyRainDepthBoundsCm.first
              : heavyRainVelocityBounds.first);
      if (!water && reading.state != stateCode?.toLowerCase()) continue;
      final target = reading.isDepth ? depth : velocity;
      final previous = target[reading.scenario];
      if (previous == null || reading.value > previous) {
        target[reading.scenario] = reading.value;
      }
    }
    if (answers.contains(null) &&
        depth.values.every((value) => value < heavyRainDepthBoundsCm.first)) {
      throw http.ClientException('no full answer from the BKG map service');
    }
    return {
      for (final scenario in HeavyRainScenario.values)
        scenario: HeavyRainScenarioResult(
          maxDepthCm: depth[scenario],
          maxVelocity: velocity[scenario],
        ),
    };
  }

  /// What the map says at one point, or null where it did not answer or
  /// not so that this can read it.
  Future<List<HeavyRainReading>?> _sample(
    double latitude,
    double longitude,
  ) async {
    // A box a few metres across with the point in the middle pixel: the
    // service answers for a pixel, not for a coordinate.
    const half = 0.00003;
    final uri = Uri.parse(_endpoint).replace(
      queryParameters: {
        'SERVICE': 'WMS',
        'VERSION': '1.3.0',
        'REQUEST': 'GetFeatureInfo',
        'LAYERS': _layers.join(','),
        'QUERY_LAYERS': _layers.join(','),
        'STYLES': '',
        'CRS': 'CRS:84',
        'BBOX':
            '${longitude - half},${latitude - half},'
            '${longitude + half},${latitude + half}',
        'WIDTH': '5',
        'HEIGHT': '5',
        'I': '2',
        'J': '2',
        'INFO_FORMAT': 'text/plain',
        'FEATURE_COUNT': '64',
      },
    );
    try {
      final response = await _httpClient
          .get(uri)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) return null;
      return parseFeatureInfo(
        utf8.decode(response.bodyBytes, allowMalformed: true),
      );
    } on Object {
      return null;
    }
  }
}

/// The point itself and two rings around it, at a third and the whole of
/// [hazardRadiusMetres], eight points each.
List<(double, double)> samplePoints(double latitude, double longitude) {
  const metresPerDegree = 111320.0;
  final perLongitude = metresPerDegree * cos(latitude * pi / 180);
  return [
    (latitude, longitude),
    for (final radius in [hazardRadiusMetres / 2, hazardRadiusMetres])
      for (var k = 0; k < 8; k++)
        (
          latitude + radius * sin(k * pi / 4) / metresPerDegree,
          longitude + radius * cos(k * pi / 4) / perLongitude,
        ),
  ];
}

typedef HeavyRainReading = ({
  /// Whose layer it is, as the service writes it: `ni`, `st`.
  String state,
  HeavyRainScenario scenario,
  bool isDepth,
  double value,
});

/// The values in one `text/plain` answer.
///
/// The service names each state's layer --
/// `starkregen:ni_tiefe_extrem` -- and gives one line `Tiefe = 31.0` or
/// `Geschwindigkeit = 0.4` under it. `-9999` is "no value here", which is
/// what a building answers, and is left out. A place without any layer
/// answers "no features were found".
///
/// Null for a text that is neither: a maintenance page or an exception
/// sent with status 200, or layers and values under names this does not
/// know. That is not a place without a value (#489).
List<HeavyRainReading>? parseFeatureInfo(String text) {
  if (text.trim() == 'no features were found') return const [];
  final readings = <HeavyRainReading>[];
  var understood = false;
  String? state;
  HeavyRainScenario? scenario;
  bool? isDepth;
  final layer = RegExp(r"starkregen:([a-z]{2})_(tiefe|geschw)_(agw|extrem)'");
  final value = RegExp(r'^(Tiefe|Geschwindigkeit) = (-?[0-9.]+)');
  for (final line in const LineSplitter().convert(text)) {
    final named = layer.firstMatch(line);
    if (named != null) {
      state = named.group(1);
      isDepth = named.group(2) == 'tiefe';
      scenario = named.group(3) == 'agw'
          ? HeavyRainScenario.exceptional
          : HeavyRainScenario.extreme;
      continue;
    }
    final found = value.firstMatch(line.trim());
    if (found == null || state == null || scenario == null || isDepth == null) {
      continue;
    }
    final number = double.tryParse(found.group(2)!);
    if (number == null) continue;
    understood = true;
    if (number < 0) continue;
    readings.add((
      state: state,
      scenario: scenario,
      isDepth: isDepth,
      value: number,
    ));
  }
  return understood ? readings : null;
}

/// Keeps the last answer. Encrypted: it is the household's address.
class HeavyRainStore {
  const HeavyRainStore();

  static const _key = 'heavyRainHazard.v1';

  Future<HeavyRainHazard?> load() async {
    try {
      final raw = await const PrivatePreferences().getString(_key);
      if (raw == null) return null;
      return HeavyRainHazard.fromJson(jsonDecode(raw));
    } on Object {
      return null;
    }
  }

  Future<void> save(HeavyRainHazard hazard) =>
      const PrivatePreferences().setString(_key, jsonEncode(hazard.toJson()));

  Future<void> clear() => const PrivatePreferences().remove(_key);
}
