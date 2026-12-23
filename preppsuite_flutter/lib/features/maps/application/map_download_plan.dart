import 'map_area_download.dart';
import 'pmtiles_archive.dart' show tileIdFor;
import 'tile_download_limits.dart';

/// How far out a download reaches around the chosen place.
enum MapDownloadScope {
  /// The place alone, at the deepest level it fits.
  place,

  /// The place plus the state around it, staggered.
  region,

  /// The place, the state and the whole country, staggered — the country
  /// coarse, the place at full detail.
  country,

  /// The country's continent as well, coarsest of all.
  ///
  /// Worth having for a map that is meant to survive a long time without
  /// a connection: the country ends at a border, and a border is not
  /// where a journey does.
  continent,
}

/// One ring of a staggered download: an area and the zoom levels it
/// contributes to the archive.
class MapDownloadStep {
  const MapDownloadStep({required this.label, required this.area});

  /// What the ring is, e.g. "Niedersachsen".
  final String label;

  final MapArea area;

  int get tileCount => area.tileCount;

  int get estimatedBytes => area.estimatedBytes;

  Map<String, Object?> toJson() => {
    'label': label,
    'w': area.minLongitude,
    's': area.minLatitude,
    'e': area.maxLongitude,
    'n': area.maxLatitude,
    'from': area.minZoom,
    'to': area.maxZoom,
  };

  /// Null for anything that cannot be read back, which costs the resume
  /// rather than producing a plan covering somewhere else.
  static MapDownloadStep? fromJson(Object? json) {
    if (json is! Map) return null;

    double? number(String key) => (json[key] as num?)?.toDouble();
    final west = number('w');
    final south = number('s');
    final east = number('e');
    final north = number('n');
    final from = json['from'];
    final to = json['to'];
    if (west == null ||
        south == null ||
        east == null ||
        north == null ||
        from is! int ||
        to is! int) {
      return null;
    }

    return MapDownloadStep(
      label: '${json['label'] ?? ''}',
      area: MapArea(
        minLongitude: west,
        minLatitude: south,
        maxLongitude: east,
        maxLatitude: north,
        minZoom: from,
        maxZoom: to,
      ),
    );
  }
}

/// What a download covers, ring by ring.
///
/// A whole country at street level is a third of a million tiles and some
/// seven gigabytes — but almost none of those tiles are ever looked at.
/// Staggering keeps the country whole and spends the detail where somebody
/// actually is: the same archive comes to a third of the size and
/// still has every road in it at the level that road matters.
class MapDownloadPlan {
  const MapDownloadPlan(this.steps);

  /// A plan of one ring — a plain area download.
  MapDownloadPlan.single(MapArea area, {String label = ''})
    : steps = [MapDownloadStep(label: label, area: area)];

  /// Outermost first, so the list reads the way the rings nest.
  final List<MapDownloadStep> steps;

  /// The rings cover distinct zoom bands, so this is a plain sum.
  int get tileCount => steps.fold(0, (total, step) => total + step.tileCount);

  /// What the download is reckoned to weigh ([MapArea.estimatedBytes]).
  int get estimatedBytes =>
      steps.fold(0, (total, step) => total + step.estimatedBytes);

  /// The plan without what lies deeper than [zoom].
  MapDownloadPlan to(int zoom) => MapDownloadPlan([
    for (final step in steps)
      if (step.area.minZoom <= zoom)
        MapDownloadStep(
          label: step.label,
          area: step.area.maxZoom <= zoom
              ? step.area
              : step.area.withDetail(zoom),
        ),
  ]);

  int get minZoom =>
      steps.map((step) => step.area.minZoom).reduce((a, b) => a < b ? a : b);

  int get maxZoom =>
      steps.map((step) => step.area.maxZoom).reduce((a, b) => a > b ? a : b);

  /// The box the archive is about: the rings, without the world base
  /// under them.
  ///
  /// Taken over every step, the base made every map built in the app
  /// state the whole world as its area (#389). Its header is what the
  /// points taken along with the map, the readiness overview and the
  /// offline search read as "what this map covers": the points were
  /// never fetched (a box of the world is too large), every place counted
  /// as on the map, and a search outside it found "nothing" rather than
  /// saying it was outside. A plan of nothing but the world still says
  /// the world.
  double get minLongitude => _least((step) => step.area.minLongitude);
  double get minLatitude => _least((step) => step.area.minLatitude);
  double get maxLongitude => _most((step) => step.area.maxLongitude);
  double get maxLatitude => _most((step) => step.area.maxLatitude);

  Iterable<MapDownloadStep> get _area {
    final rings = steps.where((step) => !step.area.coversWholeWorld);
    return rings.isEmpty ? steps : rings;
  }

  /// Every tile the plan covers, each one once.
  ///
  /// The bands do not overlap, so this only guards against rings that were
  /// handed in overlapping by a caller building a plan of its own.
  Iterable<({int z, int x, int y})> tiles() sync* {
    final seen = <int>{};
    for (final step in steps) {
      for (final tile in step.area.tiles()) {
        if (seen.add(tileIdFor(tile.z, tile.x, tile.y))) yield tile;
      }
    }
  }

  Map<String, Object?> toJson() => {
    'steps': [for (final step in steps) step.toJson()],
  };

  static MapDownloadPlan? fromJson(Object? json) {
    if (json is! Map) return null;
    final raw = json['steps'];
    if (raw is! List || raw.isEmpty) return null;

    final steps = <MapDownloadStep>[];
    for (final entry in raw) {
      final step = MapDownloadStep.fromJson(entry);
      // One unreadable ring would leave a gap in the zoom bands, which
      // is worse than not resuming at all.
      if (step == null) return null;
      steps.add(step);
    }
    return MapDownloadPlan(steps);
  }

  double _least(double Function(MapDownloadStep) of) =>
      _area.map(of).reduce((a, b) => a < b ? a : b);

  double _most(double Function(MapDownloadStep) of) =>
      _area.map(of).reduce((a, b) => a > b ? a : b);
}

/// A ring before its zoom band has been decided.
class MapDownloadRing {
  const MapDownloadRing({required this.label, required this.box});

  final String label;

  /// Only the coordinates are read; the zoom range is assigned by
  /// [staggeredPlan].
  final MapArea box;
}

/// Fits [rings] into [budget] by giving each one a band of zoom levels,
/// coarse on the outside and deepest in the middle.
///
/// [budget] counts tiles. With [limits] a plan has to fit those instead,
/// tiles and bytes, over the world base they allow (#503).
///
/// [rings] runs outermost first — country, state, town. Something reaches
/// [deepest] whenever the budget allows it; what the budget decides is
/// how far out that detail extends. Preference runs inward-out: the ring
/// nearest the middle is deepened first, because detail where somebody is
/// standing is worth more than detail two states away.
///
/// Where no arrangement lets the innermost ring reach [deepest] — a city
/// the size of Berlin inside its country, under a provider that allows a
/// few thousand tiles a download (#427) — the innermost ring gives up
/// levels as well, one at a time, the way a single ring does, rather than
/// there being no plan at all.
///
/// A ring that its neighbour has already covered to the deepest level
/// drops out — asking for a state and a town in it, with room for the
/// whole state at full detail, should give the whole state rather than
/// hold a level back for the town.
///
/// Returns null when even the shallowest arrangement is over budget.
MapDownloadPlan? staggeredPlan({
  required List<MapDownloadRing> rings,
  int budget = MapAreaDownloader.tileLimit,
  TileDownloadLimits? limits,
  int deepest = 14,
  String worldLabel = 'world',
}) {
  if (rings.isEmpty) return null;

  // The whole planet at the lowest levels, always, ahead of everything
  // else. Without it a zoomed-out map is a single tile floating in grey:
  // the rings only ever fetch what their own box touches, and at zoom 3
  // one tile already spans Barcelona to Warsaw. The world buys a map that
  // is whole wherever it is pointed. How deep it goes is the provider's
  // matter, and the first ring starts where it ends.
  final worldBase = limits?.worldBase ?? MapArea.worldBaseZoom;
  final base = MapDownloadStep(
    label: worldLabel,
    area: MapArea.world(to: worldBase),
  );
  final shallowest = worldBase + 1;

  // Cuts[i] is the last zoom level ring i covers. Enumerated with the
  // innermost cut most significant and counted downwards, so the first
  // arrangement that fits is the one with the most detail nearest the
  // middle.
  final outermost = [if (limits?.bytes != null) _leastOuterZoom, 0];
  for (var inner = deepest; inner >= shallowest; inner--) {
    for (final least in outermost) {
      for (final cuts in _cutCombinations(rings.length - 1, inner)) {
        if (cuts.isNotEmpty && cuts.first < least) continue;
        final plan = _planFor(rings, cuts, inner, base, shallowest);
        final fits =
            limits?.fits(
              tileCount: plan.tileCount,
              estimatedBytes: plan.estimatedBytes,
            ) ??
            plan.tileCount <= budget;
        if (fits) return plan;
      }
    }
  }

  return null;
}

/// The level the outermost ring reaches before the next one is deepened
/// any further, where that costs the innermost none of its own (#503).
///
/// Köln with its state and country left the country two tiles at level 4
/// for the sake of one more level of the state: no more of Germany than
/// the world base has. At 6 it is a map of the country. Asked only where a
/// download is limited in bytes; without that there is room enough.
const _leastOuterZoom = 6;

MapDownloadPlan _planFor(
  List<MapDownloadRing> rings,
  List<int> cuts,
  int deepest,
  MapDownloadStep base,
  int shallowest,
) {
  final steps = <MapDownloadStep>[base];
  var from = shallowest;

  for (var i = 0; i < rings.length; i++) {
    final to = i == rings.length - 1 ? deepest : cuts[i];
    // An outer ring that already reached the deepest level leaves the
    // inner ones with nothing to add.
    if (to >= from) {
      steps.add(
        MapDownloadStep(
          label: rings[i].label,
          area: rings[i].box.band(from, to),
        ),
      );
    }
    from = to + 1;
  }

  return MapDownloadPlan(steps);
}

/// Strictly increasing cut levels in `0..highest`, ordered so that the
/// last cut falls first and fastest — that is the "deepen the inner ring
/// before the outer one" preference, written as an ordering rather than
/// as a search.
Iterable<List<int>> _cutCombinations(int count, int highest) sync* {
  if (count == 0) {
    yield const [];
    return;
  }

  for (var last = highest; last >= count - 1; last--) {
    for (final prefix in _cutCombinations(count - 1, last - 1)) {
      yield [...prefix, last];
    }
  }
}
