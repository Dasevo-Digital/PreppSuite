import 'dart:math' as math;
import 'dart:typed_data';

/// One tile of a deeper level, made from the tile above it (#503).
///
/// A map is a stack of levels, and what an archive does not hold at one it
/// usually holds, coarser, a level or two up. The renderer uses that only
/// past the archive's deepest level; in between, a missing tile came out
/// as empty background. So the tile is cut out of its ancestor here:
/// [parent] is the vector tile [levels] up, [column] and [row] say which of
/// its `2^levels` by `2^levels` parts is wanted.
///
/// Nothing is drawn anew. A vector tile is geometry in units of its own
/// grid, every point relative to the one before, so taking a part of it is
/// moving each feature's first point and calling the grid that much
/// smaller. Features that do not reach the part are left out, and so are
/// the values only they used: the tile of Europe at level 2 names its
/// places in some fifty languages, a megabyte that would be carried into
/// every part of it.
///
/// Null where the grid does not divide into whole units, which no tile of
/// the OpenMapTiles schema does. Throws a [FormatException] for bytes that
/// are not a vector tile.
Uint8List? overzoomedTile(
  Uint8List parent, {
  required int levels,
  required int column,
  required int row,
}) {
  final out = _Writer();
  final tile = _Reader(parent);
  while (!tile.isAtEnd) {
    final start = tile.position;
    final (field, wire) = tile.key();
    if (field == _layers && wire == _bytes) {
      final layer = tile.bytes();
      final part = _layerPart(layer, levels: levels, column: column, row: row);
      if (part == null) return null;
      if (part.isNotEmpty) out.bytes(_layers, part);
    } else {
      tile.skip(wire);
      out.raw(tile.since(start));
    }
  }
  return out.take();
}

// Wire types and field numbers of the vector tile specification, 2.1.
const _varint = 0;
const _bytes = 2;
const _layers = 3;
const _layerFeatures = 2;
const _layerValues = 4;
const _layerExtent = 5;
const _valueString = 1;
const _featureTags = 2;
const _featureGeometry = 4;
const _moveTo = 1;
const _lineTo = 2;
const _closePath = 7;

/// [layer] cut to the part, empty where nothing of it reaches there.
Uint8List? _layerPart(
  Uint8List layer, {
  required int levels,
  required int column,
  required int row,
}) {
  // The extent comes after the features in the tiles there are, and the
  // features cannot be moved without it.
  var extent = 4096;
  final first = _Reader(layer);
  while (!first.isAtEnd) {
    final (field, wire) = first.key();
    if (field == _layerExtent && wire == _varint) {
      extent = first.varint();
    } else {
      first.skip(wire);
    }
  }
  final side = extent >> levels;
  if (side <= 0 || side << levels != extent) return null;

  final out = _Writer();
  var kept = 0;
  final values = <Uint8List>[];
  final used = <int>{};
  final reader = _Reader(layer);
  while (!reader.isAtEnd) {
    final start = reader.position;
    final (field, wire) = reader.key();
    if (field == _layerFeatures && wire == _bytes) {
      final feature = _featurePart(
        reader.bytes(),
        left: column * side,
        top: row * side,
        side: side,
        usedValues: used,
      );
      if (feature == null) continue;
      kept++;
      out.bytes(_layerFeatures, feature);
    } else if (field == _layerValues && wire == _bytes) {
      values.add(reader.bytes());
    } else {
      reader.skip(wire);
      if (field != _layerExtent) out.raw(reader.since(start));
    }
  }
  if (kept == 0) return Uint8List(0);
  // A feature names a value by its place in the list, so the ones nobody
  // uses are emptied rather than taken out. An empty text, because a value
  // without a type is one a reader refuses.
  final nothing = Uint8List.fromList(const [_valueString << 3 | _bytes, 0]);
  final last = used.fold(-1, math.max);
  for (var i = 0; i < values.length && i <= last; i++) {
    out.bytes(_layerValues, used.contains(i) ? values[i] : nothing);
  }
  out.varint(_layerExtent, side);
  return out.take();
}

/// [feature] with its geometry counted from [left] and [top], or null
/// where it stays clear of the part.
Uint8List? _featurePart(
  Uint8List feature, {
  required int left,
  required int top,
  required int side,
  required Set<int> usedValues,
}) {
  final out = _Writer();
  final reader = _Reader(feature);
  Uint8List? tags;
  var reaches = false;
  while (!reader.isAtEnd) {
    final start = reader.position;
    final (field, wire) = reader.key();
    if (field == _featureGeometry && wire == _bytes) {
      final moved = _moved(reader.bytes(), left: left, top: top, side: side);
      if (moved == null) return null;
      reaches = true;
      out.bytes(_featureGeometry, moved);
    } else {
      if (field == _featureTags && wire == _bytes) {
        tags = reader.bytes();
      } else {
        reader.skip(wire);
      }
      out.raw(reader.since(start));
    }
  }
  if (!reaches) return null;
  if (tags != null) {
    // Pairs of a key's place and a value's.
    final pairs = _Reader(tags);
    while (!pairs.isAtEnd) {
      pairs.varint();
      usedValues.add(pairs.varint());
    }
  }
  return out.take();
}

Uint8List? _moved(
  Uint8List geometry, {
  required int left,
  required int top,
  required int side,
}) {
  final reader = _Reader(geometry);
  if (reader.isAtEnd) return null;

  // Only the first point is counted from the corner of the tile.
  final command = reader.varint();
  if (command & 7 != _moveTo || command >> 3 == 0) return null;
  final firstX = _unzigzag(reader.varint());
  final firstY = _unzigzag(reader.varint());
  final rest = reader.position;

  var x = firstX;
  var y = firstY;
  var (minX, minY, maxX, maxY) = (x, y, x, y);
  void points(int count) {
    for (var i = 0; i < count; i++) {
      x += _unzigzag(reader.varint());
      y += _unzigzag(reader.varint());
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
  }

  points((command >> 3) - 1);
  while (!reader.isAtEnd) {
    final next = reader.varint();
    switch (next & 7) {
      case _moveTo || _lineTo:
        points(next >> 3);
      case _closePath:
        break;
      default:
        throw const FormatException('unknown command in a tile geometry');
    }
  }

  // A little beyond the edge, the way a tile's own buffer reaches: a road
  // along the edge is drawn wider than a line.
  final margin = side ~/ 8;
  if (maxX < left - margin ||
      minX > left + side + margin ||
      maxY < top - margin ||
      minY > top + side + margin) {
    return null;
  }

  final out = _Writer()
    ..number(command)
    ..number(_zigzag(firstX - left))
    ..number(_zigzag(firstY - top))
    ..raw(Uint8List.sublistView(geometry, rest));
  return out.take();
}

int _zigzag(int value) => value < 0 ? -2 * value - 1 : 2 * value;

int _unzigzag(int value) => (value >> 1) ^ -(value & 1);

/// Reads protobuf fields one after another, without copying.
class _Reader {
  _Reader(this._data);

  final Uint8List _data;
  int position = 0;

  bool get isAtEnd => position >= _data.length;

  int varint() {
    var result = 0;
    for (var shift = 0; shift < 64; shift += 7) {
      if (position >= _data.length) break;
      final byte = _data[position++];
      result |= (byte & 0x7f) << shift;
      if (byte & 0x80 == 0) return result;
    }
    throw const FormatException('number in a tile does not end');
  }

  (int field, int wire) key() {
    final value = varint();
    return (value >> 3, value & 7);
  }

  Uint8List bytes() {
    final length = varint();
    _need(length);
    final start = position;
    position += length;
    return Uint8List.sublistView(_data, start, position);
  }

  void skip(int wire) {
    switch (wire) {
      case _varint:
        varint();
      case 1:
        _need(8);
        position += 8;
      case _bytes:
        bytes();
      case 5:
        _need(4);
        position += 4;
      default:
        throw FormatException('unknown wire type $wire in a tile');
    }
  }

  Uint8List since(int start) => Uint8List.sublistView(_data, start, position);

  void _need(int length) {
    if (length < 0 || length > _data.length - position) {
      throw const FormatException('a tile is shorter than it says');
    }
  }
}

class _Writer {
  final _out = BytesBuilder();

  void number(int value) {
    var remaining = value;
    while (remaining >= 0x80) {
      _out.addByte((remaining & 0x7f) | 0x80);
      remaining >>= 7;
    }
    _out.addByte(remaining);
  }

  void varint(int field, int value) {
    number(field << 3 | _varint);
    number(value);
  }

  void bytes(int field, Uint8List value) {
    number(field << 3 | _bytes);
    number(value.length);
    _out.add(value);
  }

  void raw(Uint8List value) => _out.add(value);

  Uint8List take() => _out.takeBytes();
}
