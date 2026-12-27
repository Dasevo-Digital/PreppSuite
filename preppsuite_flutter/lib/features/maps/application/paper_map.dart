/// The measures of a printed map (#529): what a sheet covers at a scale,
/// where on it a place is, and how long a kilometre is there.
///
/// The map is drawn in the web's Mercator projection, whose metres are
/// true at the equator only: a tile is as wide in Norway as in Kenya and
/// covers half the ground. A scale on paper means ground, so everything
/// here divides by the cosine of the sheet's latitude. Across a sheet of
/// at most ten kilometres that factor changes by a tenth of a percent,
/// which is a tenth of a millimetre on the scale bar.
library;

import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../../shelters/application/geo_bounds.dart';
import 'offline_map_providers.dart' show MapCredit;

/// Whether a map with this [credit] may go on paper.
///
/// MapTiler's plan table lists printing for paid plans only, and the app
/// cannot see which plan a key belongs to (read on 27 December 2026:
/// maptiler.com/cloud/pricing, and section 5.3 of maptiler.com/terms/cloud).
/// OpenFreeMap and a map somebody built from OpenStreetMap ask for the
/// credit on the sheet and nothing more.
bool mayBePrinted(MapCredit credit) => credit != MapCredit.mapTiler;

/// The scales offered. Three, of the kind printed maps have: a sheet for
/// the way on foot, one for the part of town or the village, one for the
/// way out.
enum PaperMapScale {
  onFoot(10000),
  district(25000),
  surroundings(50000);

  const PaperMapScale(this.denominator);

  /// The 25,000 of 1:25,000.
  final int denominator;
}

/// The Mercator world's width in metres at the equator.
const _worldMetres = 2 * math.pi * 6378137;

double _worldX(double longitude) => (longitude + 180) / 360;

double _worldY(double latitude) {
  final radians = latitude * math.pi / 180;
  return (1 - math.log(math.tan(radians) + 1 / math.cos(radians)) / math.pi) /
      2;
}

double _latitudeAt(double y) {
  final n = math.pi * (1 - 2 * y);
  return 180 / math.pi * math.atan((math.exp(n) - math.exp(-n)) / 2);
}

/// The piece of the world on a sheet: [widthMm] by [heightMm] of paper
/// around [centre].
class PaperMapFrame {
  PaperMapFrame({
    required this.centre,
    required this.scale,
    required this.widthMm,
    required this.heightMm,
  });

  final LatLng centre;
  final PaperMapScale scale;
  final double widthMm;
  final double heightMm;

  /// How much of the world's width one millimetre of paper is.
  late final double worldPerMm =
      scale.denominator /
      1000 /
      (_worldMetres * math.cos(centre.latitude * math.pi / 180));

  late final double _left =
      _worldX(centre.longitude) - widthMm / 2 * worldPerMm;
  late final double _top = _worldY(centre.latitude) - heightMm / 2 * worldPerMm;

  /// The ground the sheet covers, in kilometres.
  double get widthKm => widthMm * scale.denominator / 1e6;
  double get heightKm => heightMm * scale.denominator / 1e6;

  /// Where [place] is, in millimetres from the top left corner of the map.
  /// Outside the map the numbers are too.
  math.Point<double> onPaper(LatLng place) => math.Point(
    (_worldX(place.longitude) - _left) / worldPerMm,
    (_worldY(place.latitude) - _top) / worldPerMm,
  );

  bool contains(LatLng place) {
    final at = onPaper(place);
    return at.x >= 0 && at.x <= widthMm && at.y >= 0 && at.y <= heightMm;
  }

  GeoBoundingBox get bounds => GeoBoundingBox(
    west: _left * 360 - 180,
    east: (_left + widthMm * worldPerMm) * 360 - 180,
    north: _latitudeAt(_top),
    south: _latitudeAt(_top + heightMm * worldPerMm),
  );

  /// How wide a tile of level [zoom] is on this sheet.
  double tileMm(int zoom) => 1 / (1 << zoom) / worldPerMm;

  /// The level the sheet is drawn from: the deepest up to [maxZoom] whose
  /// tiles are not so small on paper that their writing is, too.
  int tileZoom({required int minZoom, required int maxZoom}) {
    var zoom = maxZoom;
    while (zoom > minZoom && tileMm(zoom) < smallestTileMm) {
      zoom--;
    }
    return zoom;
  }

  static const smallestTileMm = 45.0;

  /// Whether a map that ends at level [maxZoom] knows less than this scale
  /// has room for. Level 14 is the finest there is, whatever the scale.
  bool isCoarse(int maxZoom) =>
      maxZoom < 14 && tileMm(maxZoom) > 2 * smallestTileMm;

  /// The tiles of level [zoom] under the sheet, with where each lies on it
  /// in millimetres.
  List<PaperMapTile> tiles(int zoom) {
    final count = 1 << zoom;
    final side = tileMm(zoom);
    final firstX = (_left * count).floor();
    final lastX = ((_left + widthMm * worldPerMm) * count).ceil() - 1;
    final firstY = math.max(0, (_top * count).floor());
    final lastY = math.min(
      count - 1,
      ((_top + heightMm * worldPerMm) * count).ceil() - 1,
    );
    return [
      for (var y = firstY; y <= lastY; y++)
        for (var x = firstX; x <= lastX; x++)
          PaperMapTile(
            z: zoom,
            // Around the date line the world begins again.
            x: x % count,
            y: y,
            column: x - firstX,
            row: y - firstY,
            leftMm: (x / count - _left) / worldPerMm,
            topMm: (y / count - _top) / worldPerMm,
            sideMm: side,
          ),
    ];
  }
}

class PaperMapTile {
  const PaperMapTile({
    required this.z,
    required this.x,
    required this.y,
    required this.column,
    required this.row,
    required this.leftMm,
    required this.topMm,
    required this.sideMm,
  });

  final int z;
  final int x;
  final int y;

  /// Counted from the top left tile of the sheet.
  final int column;
  final int row;

  final double leftMm;
  final double topMm;
  final double sideMm;
}

/// The bar that says how long a distance is on the sheet.
class PaperScaleBar {
  const PaperScaleBar({required this.metres, required this.lengthMm});

  /// The longest round distance that is not wider than [longestMm].
  factory PaperScaleBar.on(PaperMapScale scale, {double longestMm = 85}) {
    final longest = longestMm * scale.denominator / 1000;
    var metres = 1;
    for (final step in _steps) {
      if (step <= longest) metres = step;
    }
    return PaperScaleBar(
      metres: metres,
      lengthMm: metres * 1000 / scale.denominator,
    );
  }

  // Each divides into four parts that are round numbers themselves.
  static const _steps = [200, 400, 800, 1000, 2000, 4000, 8000];

  final int metres;
  final double lengthMm;
}

/// A place's number on the sheet: a disc, and the spot it stands for.
class PaperMapNumber {
  const PaperMapNumber({
    required this.number,
    required this.spot,
    required this.disc,
  });

  final int number;

  /// Where the place is, and where the middle of its disc is, both in
  /// millimetres from the top left corner of the map.
  final math.Point<double> spot;
  final math.Point<double> disc;

  /// Whether the disc had to move away, so that a line has to lead back.
  bool get isMoved => spot != disc;
}

/// The numbers for [places], in their order and counted from one. Those
/// outside [frame] are left out.
///
/// Home and the meeting point around the corner are a few millimetres
/// apart on the sheet, less than a number is wide. The first keeps its
/// spot, the next is moved to where there is room, with a line back.
List<PaperMapNumber> placePaperMapNumbers(
  PaperMapFrame frame,
  List<LatLng> places, {
  double discMm = 5.6,
}) {
  final placed = <PaperMapNumber>[];
  final spots = [
    for (final place in places)
      if (frame.contains(place)) frame.onPaper(place),
  ];
  for (final (index, place) in places.indexed) {
    if (!frame.contains(place)) continue;
    final spot = frame.onPaper(place);
    bool free(math.Point<double> at) =>
        at.x >= discMm / 2 &&
        at.y >= discMm / 2 &&
        at.x <= frame.widthMm - discMm / 2 &&
        at.y <= frame.heightMm - discMm / 2 &&
        placed.every((other) => other.disc.distanceTo(at) >= discMm) &&
        // Nor on the spot of another place, which it would hide.
        spots.every(
          (other) => other == spot || other.distanceTo(at) >= discMm / 2 + 0.6,
        );
    var disc = spot;
    search:
    for (var ring = 0; ring < 4 && !free(disc); ring++) {
      for (var eighth = 0; eighth < 8; eighth++) {
        final angle = eighth * math.pi / 4;
        final at =
            spot +
            math.Point(math.sin(angle), -math.cos(angle)) *
                (discMm * (1.2 + ring));
        if (free(at)) {
          disc = at;
          break search;
        }
      }
    }
    placed.add(PaperMapNumber(number: index + 1, spot: spot, disc: disc));
  }
  return placed;
}
