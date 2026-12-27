/// Draws the offline map for paper (#529).
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/painting.dart' show TextPainter;
import 'package:vector_map_tiles/vector_map_tiles.dart'
    show ProviderException, TileIdentity, VectorTileProvider;
import 'package:vector_tile/vector_tile.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart' hide VectorTile;

import 'offline_poi_search.dart' show PoiKind, poiSubclasses;
import 'paper_map.dart';

/// A drawn map: rows of red, green and blue from the top left corner.
class PaperMapPicture {
  const PaperMapPicture({
    required this.rgb,
    required this.width,
    required this.height,
    required this.tiles,
    required this.missing,
  });

  final Uint8List rgb;
  final int width;
  final int height;

  /// How many tiles the sheet needs, and how many of them the archive has
  /// not, neither itself nor coarser.
  final int tiles;
  final int missing;
}

/// Ten to the millimetre, 254 to the inch: finer than an office printer
/// shows on a map, and under the 300 that MapTiler's terms allow in print.
const paperMapDotsPerMm = 10;

/// The most pixels a sheet may have. A map of an A4 page is 3.7 million;
/// the bound is there for a frame somebody makes larger one day, and what
/// goes over it is drawn coarser rather than not at all.
const paperMapMaxPixels = 5000000;

/// How many of the style's pixels go on a millimetre. The style is made
/// for screens, where they are larger: its street names, 13 pixels high,
/// come out at seven points.
const _stylePixelsPerMm = 5.2;

/// Draws the map under [frame] from [tiles] in the look of [theme], one
/// tile after the other.
///
/// Each tile becomes a picture of its own, is copied into the sheet and
/// let go again, so that never more than one is held beside the finished
/// pixels: a map drawn on one canvas keeps every road of every tile in
/// memory until the last one is in.
///
/// The writing is laid out for the whole sheet at once and put over each
/// tile. Laid out tile by tile, as on the screen, a name ends at the edge
/// of its tile, and on paper there is no moving the map to read the rest.
Future<PaperMapPicture> drawPaperMap({
  required PaperMapFrame frame,
  required Theme theme,
  required VectorTileProvider tiles,
  int maxPixels = paperMapMaxPixels,
  bool Function()? cancelled,
}) async {
  final dotsPerMm = math.min(
    paperMapDotsPerMm.toDouble(),
    math.sqrt(maxPixels / (frame.widthMm * frame.heightMm)),
  );
  final width = (frame.widthMm * dotsPerMm).floor();
  final height = (frame.heightMm * dotsPerMm).floor();
  final rgb = Uint8List(width * height * 3);
  // Paper where the archive has nothing.
  rgb.fillRange(0, rgb.length, 0xff);

  final zoom = frame.tileZoom(
    minZoom: tiles.minimumZoom,
    maxZoom: tiles.maximumZoom,
  );
  final wanted = frame.tiles(zoom);
  final columns = wanted.last.column + 1;
  final rows = wanted.last.row + 1;
  final parts = math.max(columns, rows);

  // The picture with nothing but writing, and the one with all the rest.
  final ground = Theme(
    id: theme.id,
    version: theme.version,
    layers: [
      for (final layer in theme.layers)
        if (layer.type != ThemeLayerType.symbol &&
            // The ties of a railway, wide dashes a hair long. Magnified
            // they close up to a band that hides the street a tram runs
            // in; the rails themselves are layers of their own.
            !layer.id.endsWith('_hatching'))
          layer,
    ],
  );
  final writing = paperMapWriting(theme);
  final factory = TileFactory(theme, const Logger.noop());

  final sideMm = frame.tileMm(zoom);
  // A tile is 256 of the renderer's units. How many of the style's pixels
  // it covers on this paper is also what says which level the style should
  // take the sheet for.
  final magnified = sideMm * _stylePixelsPerMm / 256;
  final styleZoom = zoom + math.log(magnified) / math.ln2;

  var missing = 0;
  final names = List.generate(_turns, (_) => <VectorTileLayer>[]);
  final withNames = TileFactory(writing, const Logger.noop()).layerNames;
  final read = <PaperMapTile, VectorTile>{};
  for (final tile in wanted) {
    if (cancelled?.call() ?? false) throw const PaperMapCancelled();
    final Uint8List bytes;
    try {
      bytes = await tiles.provide(TileIdentity(tile.z, tile.x, tile.y));
    } on ProviderException catch (error) {
      if (error.statusCode != 404) rethrow;
      missing++;
      continue;
    }
    final data = read[tile] = VectorTileReader().read(bytes);
    for (final layer in data.layers) {
      if (!withNames.contains(layer.name)) continue;
      for (final (turn, part) in _byTurn(layer)) {
        names[turn].add(
          _placed(part, column: tile.column, row: tile.row, parts: parts),
        );
      }
    }
  }

  ui.Picture? overlay;
  try {
    if (names.any((layers) => layers.isNotEmpty)) {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      final first = wanted.first;
      final unitsPerMm = 256 / (parts * sideMm);
      Renderer(theme: writing, painterProvider: const _Writing()).render(
        canvas,
        TileSource(
          tileset: Tileset({
            for (final source in writing.tileSources)
              source: factory.create(
                VectorTile(layers: [for (final turn in names) ...turn]),
              ),
          }),
        ),
        // Names stay clear of the edge of the paper.
        clip: ui.Rect.fromLTWH(
          (1 - first.leftMm) * unitsPerMm,
          (1 - first.topMm) * unitsPerMm,
          (frame.widthMm - 2) * unitsPerMm,
          (frame.heightMm - 2) * unitsPerMm,
        ),
        zoomScaleFactor: magnified * parts,
        zoom: styleZoom,
        rotation: 0,
      );
      overlay = recorder.endRecording();
    }

    for (final MapEntry(key: tile, value: data) in read.entries) {
      if (cancelled?.call() ?? false) throw const PaperMapCancelled();
      // Whole pixels, and the next tile begins where this one ends: a tile
      // cut in the middle of one leaves a pale line along its edge.
      final left = (tile.leftMm * dotsPerMm).round();
      final top = (tile.topMm * dotsPerMm).round();
      final right = ((tile.leftMm + sideMm) * dotsPerMm).round();
      final bottom = ((tile.topMm + sideMm) * dotsPerMm).round();
      final part = ui.Rect.fromLTRB(
        math.max(0, left).toDouble(),
        math.max(0, top).toDouble(),
        math.min(width, right).toDouble(),
        math.min(height, bottom).toDouble(),
      );
      if (part.width < 1 || part.height < 1) continue;

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder)
        ..translate(-part.left, -part.top)
        ..drawRect(part, ui.Paint()..color = const ui.Color(0xffffffff));
      canvas
        ..save()
        ..translate(left.toDouble(), top.toDouble())
        ..scale((right - left) / 256, (bottom - top) / 256);
      Renderer(theme: ground).render(
        canvas,
        TileSource(
          tileset: Tileset({
            for (final source in ground.tileSources)
              source: factory.create(data),
          }),
        ),
        zoomScaleFactor: magnified,
        zoom: styleZoom,
        rotation: 0,
      );
      canvas.restore();
      if (overlay != null) {
        final first = wanted.first;
        canvas
          ..translate(first.leftMm * dotsPerMm, first.topMm * dotsPerMm)
          ..scale(parts * sideMm * dotsPerMm / 256)
          ..drawPicture(overlay);
      }
      await _copy(recorder.endRecording(), part, rgb, width);
    }
  } finally {
    overlay?.dispose();
  }
  return PaperMapPicture(
    rgb: rgb,
    width: width,
    height: height,
    tiles: wanted.length,
    missing: missing,
  );
}

/// The layers of [theme] that write, in the order paper wants them.
///
/// Whoever comes first gets the room. The style lets shops and cafés go
/// before the streets, which on a screen is put right by moving closer.
/// Someone finding the way with a sheet needs the places and the streets,
/// and the shops where there is room left.
@visibleForTesting
Theme paperMapWriting(Theme theme) {
  int turn(ThemeLayer layer) {
    if (layer.id.startsWith('poi_transit')) return 2;
    if (layer.id.startsWith('poi')) return 4;
    if (layer.id.startsWith('road')) return 1;
    if (layer.id.startsWith('water')) return 3;
    return 0;
  }

  return Theme(
    id: '${theme.id}-paper',
    version: theme.version,
    layers: [
      for (var at = 0; at <= 4; at++)
        for (final layer in theme.layers)
          if (layer.type == ThemeLayerType.symbol && turn(layer) == at) layer,
    ],
  );
}

/// Keeps a name within the room the renderer kept free for it.
///
/// It reckons with an average width first. Along a street a name that turns
/// out wider than that and does not fit is written all the same, without
/// being noted down: over its neighbour, and once more at the next piece
/// of the same street.
class _Writing extends TextPainterProvider {
  const _Writing();

  @override
  TextPainter provide(StyledSymbol symbol) {
    const plain = DefaultTextPainterProvider();
    final painter = plain.provide(symbol);
    final style = symbol.style.textStyle;
    final size = style.fontSize;
    if (size == null || symbol.text.contains('\n')) return painter;

    // As in the renderer's TextApproximation.
    final width = (size / 1.9 * (symbol.text.length + 1)).ceilToDouble();
    final height = (size * 1.28).ceilToDouble();
    final fit = math.min(width / painter.width, height / painter.height);
    if (fit >= 1) return painter;
    painter.dispose();
    return plain.provide(
      StyledSymbol(
        style: SymbolStyle(
          textAlign: symbol.style.textAlign,
          // A little less: widths do not shrink exactly with the size.
          textStyle: style.copyWith(fontSize: size * fit * 0.99),
        ),
        text: symbol.text,
      ),
    );
  }
}

/// Nobody is waiting for the sheet any more.
class PaperMapCancelled implements Exception {
  const PaperMapCancelled();
}

/// How many turns the names of one layer are placed in.
const _turns = 4;

/// The features of [layer] that may write on the sheet, those that go
/// first in front. The order of a tile means nothing: taken as it comes,
/// an alley writes its name where the main road's should be.
Iterable<(int, VectorTileLayer)> _byTurn(VectorTileLayer layer) sync* {
  final turns = List.generate(_turns, (_) => <VectorTileFeature>[]);
  for (final feature in layer.features) {
    final turn = _turnOf(layer.name, feature.decodeProperties());
    if (turn != null) turns[turn].add(feature);
  }
  for (final (turn, features) in turns.indexed) {
    if (features.isEmpty) continue;
    yield (
      turn,
      VectorTileLayer(
        name: layer.name,
        extent: layer.extent,
        version: layer.version,
        keys: layer.keys,
        values: layer.values,
        features: features,
      ),
    );
  }
}

/// When a feature of [layer] gets to write its name; null for never.
int? _turnOf(String layer, Map<String, VectorTileValue> properties) {
  final kind = properties['class']?.stringValue;
  if (layer == 'transportation_name') {
    return switch (kind) {
      'motorway' || 'trunk' || 'primary' => 0,
      'secondary' || 'tertiary' => 1,
      'minor' => 2,
      _ => 3,
    };
  }
  if (layer != 'poi') return 0;
  // Stops say where one is.
  if (const {'bus', 'rail', 'railway', 'airport'}.contains(kind)) return 0;
  // Of everything else only what the app looks for without a network. The
  // tile also names every café, and there is no icon that would say so.
  final subclass = properties['subclass']?.stringValue;
  if (subclass == 'charging_station') return null;
  for (final MapEntry(key: kind, value: subclasses) in poiSubclasses.entries) {
    if (!subclasses.contains(subclass)) continue;
    return switch (kind) {
      PoiKind.health || PoiKind.help => 1,
      PoiKind.water || PoiKind.fuel => 2,
      PoiKind.food || PoiKind.hardware => 3,
    };
  }
  return null;
}

/// [layer] as part of one large tile that has [parts] by [parts] of them:
/// every feature begins as many tiles further right and down, and the grid
/// is that much finer.
VectorTileLayer _placed(
  VectorTileLayer layer, {
  required int column,
  required int row,
  required int parts,
}) => VectorTileLayer(
  name: layer.name,
  extent: layer.extent * parts,
  version: layer.version,
  keys: layer.keys,
  values: layer.values,
  features: [
    for (final feature in layer.features)
      if (feature.geometryList case final geometry?
          // A command, then the first point; all others are counted from
          // the one before.
          when geometry.length > 2)
        VectorTileFeature(
          id: feature.id,
          tags: feature.tags,
          type: feature.type,
          keys: feature.keys,
          values: feature.values,
          extent: layer.extent * parts,
          geometryList: [
            geometry[0],
            _shifted(geometry[1], column * layer.extent),
            _shifted(geometry[2], row * layer.extent),
            ...geometry.skip(3),
          ],
        ),
  ],
);

/// [by] added to a number of the vector tile format, whose lowest bit is
/// the sign.
int _shifted(int value, int by) {
  final moved = ((value >> 1) ^ -(value & 1)) + by;
  return moved < 0 ? -2 * moved - 1 : 2 * moved;
}

/// Every colour, further away from white. The style is made of pale tones
/// that a screen tells apart; an office printer in black and white makes
/// one light grey of the road, the ground and the houses.
final _ink = Uint8List.fromList([
  for (var tone = 0; tone < 256; tone++)
    math.max(0, 255 - ((255 - tone) * 1.7).round()),
]);

/// Puts [picture] at [part] of the sheet and lets it go.
Future<void> _copy(
  ui.Picture picture,
  ui.Rect part,
  Uint8List rgb,
  int sheetWidth,
) async {
  final width = part.width.toInt();
  final height = part.height.toInt();
  final ui.Image image;
  try {
    image = await picture.toImage(width, height);
  } finally {
    // A Picture holds a native display list, which the collector does not
    // see the size of.
    picture.dispose();
  }
  final ByteData? data;
  try {
    data = await image.toByteData();
  } finally {
    image.dispose();
  }
  if (data == null) throw StateError('A drawn map tile has no pixels');
  final pixels = data.buffer.asUint8List(data.offsetInBytes);
  for (var y = 0; y < height; y++) {
    var to = ((part.top.toInt() + y) * sheetWidth + part.left.toInt()) * 3;
    var from = y * width * 4;
    for (var x = 0; x < width; x++) {
      rgb[to] = _ink[pixels[from]];
      rgb[to + 1] = _ink[pixels[from + 1]];
      rgb[to + 2] = _ink[pixels[from + 2]];
      to += 3;
      from += 4;
    }
  }
}
