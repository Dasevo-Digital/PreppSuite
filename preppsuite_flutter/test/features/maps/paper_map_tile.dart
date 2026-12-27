import 'dart:typed_data';

import 'package:vector_tile/raw/raw_vector_tile.dart' as raw;

/// A street from the left edge of a tile to the right one, [y] down.
typedef TestStreet = ({String name, String kind, int y});

/// A tile as the OpenMapTiles schema writes one: water in the left half,
/// and [streets] with their names.
Uint8List paperMapTile({
  bool water = false,
  List<TestStreet> streets = const [],
}) {
  int zigZag(int value) => (value << 1) ^ (value >> 31);
  List<int> path(int command, List<int> steps) => [
    command | (steps.length ~/ 2) << 3,
    for (final step in steps) zigZag(step),
  ];

  return raw.VectorTile(
    layers: [
      if (water)
        raw.VectorTile_Layer(
          version: 2,
          name: 'water',
          extent: 4096,
          keys: ['class'],
          values: [raw.VectorTile_Value(stringValue: 'lake')],
          features: [
            raw.VectorTile_Feature(
              type: raw.VectorTile_GeomType.POLYGON,
              tags: [0, 0],
              geometry: [
                ...path(1, [0, 0]),
                ...path(2, [2048, 0, 0, 4096, -2048, 0]),
                15,
              ],
            ),
          ],
        ),
      if (streets.isNotEmpty)
        raw.VectorTile_Layer(
          version: 2,
          name: 'transportation_name',
          extent: 4096,
          keys: ['class', 'name'],
          values: [
            for (final street in streets) ...[
              raw.VectorTile_Value(stringValue: street.kind),
              raw.VectorTile_Value(stringValue: street.name),
            ],
          ],
          features: [
            for (final (index, street) in streets.indexed)
              raw.VectorTile_Feature(
                type: raw.VectorTile_GeomType.LINESTRING,
                tags: [0, 2 * index, 1, 2 * index + 1],
                geometry: [
                  ...path(1, [0, street.y]),
                  ...path(2, [4096, 0]),
                ],
              ),
          ],
        ),
    ],
  ).writeToBuffer();
}
