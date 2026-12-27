import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Brightness;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/paper_map.dart';
import 'package:preppsuite_flutter/features/maps/application/paper_map_drawing.dart';
import 'package:preppsuite_flutter/features/maps/application/paper_map_sheet.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart' show Theme;

import 'paper_map_tile.dart';

/// Hands out [tiles], and says "not there" for every other one.
class _Tiles extends VectorTileProvider {
  _Tiles(this.tiles, {this.refusal = 404});

  final Map<(int, int), Uint8List> tiles;
  final int refusal;
  final asked = <TileIdentity>[];

  @override
  Future<Uint8List> provide(TileIdentity tile) async {
    asked.add(tile);
    return tiles[(tile.x, tile.y)] ??
        (throw ProviderException(
          message: 'no tile',
          statusCode: refusal,
          retryable: Retryable.none,
        ));
  }

  @override
  int get maximumZoom => 14;

  @override
  int get minimumZoom => 0;

  @override
  TileOffset get tileOffset => TileOffset.DEFAULT;
}

const _hannover = LatLng(52.3759, 9.7320);

PaperMapFrame _frame({
  LatLng centre = _hannover,
  PaperMapScale scale = PaperMapScale.district,
  double widthMm = 190,
  double heightMm = 220,
}) => PaperMapFrame(
  centre: centre,
  scale: scale,
  widthMm: widthMm,
  heightMm: heightMm,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the scale bar', () {
    // Measured over the ellipsoid, independently of the projection the map
    // is drawn in.
    const ground = Distance(calculator: Vincenty());

    for (final centre in const [
      LatLng(0.1, 37),
      LatLng(38.72, -9.14),
      LatLng(47.05, 8.31),
      _hannover,
      LatLng(59.91, 10.75),
      LatLng(69.65, 18.96),
    ]) {
      for (final scale in PaperMapScale.values) {
        test('is as long as its distance on the map at '
            '${centre.latitude}°, 1:${scale.denominator}', () {
          final frame = _frame(centre: centre, scale: scale);
          final bar = PaperScaleBar.on(scale);

          for (final bearing in [0, 45, 90, 180, 270]) {
            final there = ground.offset(centre, bar.metres, bearing);
            final onPaper = frame
                .onPaper(centre)
                .distanceTo(frame.onPaper(there));
            // The bar is 80 mm: half a millimetre at most, which is what
            // the earth not being a sphere makes.
            expect(
              onPaper,
              closeTo(bar.lengthMm, bar.lengthMm * 0.007),
              reason: 'towards $bearing°',
            );
          }
        });
      }
    }

    test('is a round distance in the ratio of the scale', () {
      for (final (scale, metres) in [
        (PaperMapScale.onFoot, 800),
        (PaperMapScale.district, 2000),
        (PaperMapScale.surroundings, 4000),
      ]) {
        final bar = PaperScaleBar.on(scale);
        expect(bar.metres, metres);
        expect(bar.lengthMm, metres * 1000 / scale.denominator);
        expect(bar.lengthMm, lessThanOrEqualTo(85));
      }
    });
  });

  group('the frame', () {
    test('has its centre in the middle and its bounds at the edges', () {
      final frame = _frame();
      final middle = frame.onPaper(_hannover);
      expect(middle.x, closeTo(95, 1e-6));
      expect(middle.y, closeTo(110, 1e-6));

      final bounds = frame.bounds;
      final corner = frame.onPaper(LatLng(bounds.south, bounds.east));
      expect(corner.x, closeTo(190, 1e-6));
      expect(corner.y, closeTo(220, 1e-6));
      expect(frame.widthKm, closeTo(4.75, 1e-9));
      expect(frame.heightKm, closeTo(5.5, 1e-9));
    });

    test('is covered by its tiles without a gap', () {
      final frame = _frame();
      final tiles = frame.tiles(14);
      final last = tiles.last;
      expect(tiles, hasLength((last.column + 1) * (last.row + 1)));
      expect(tiles.first.leftMm, lessThanOrEqualTo(0));
      expect(tiles.first.topMm, lessThanOrEqualTo(0));
      expect(last.leftMm + last.sideMm, greaterThanOrEqualTo(190));
      expect(last.topMm + last.sideMm, greaterThanOrEqualTo(220));
      // The tile Hannover's centre is in, worked out by hand.
      final home = tiles.singleWhere(
        (tile) =>
            tile.leftMm <= 95 &&
            tile.leftMm + tile.sideMm > 95 &&
            tile.topMm <= 110 &&
            tile.topMm + tile.sideMm > 110,
      );
      expect((home.x, home.y), (8634, 5383));
    });

    test('takes the level whose tiles are not too small on paper', () {
      int zoom(PaperMapScale scale, [int maxZoom = 14]) =>
          _frame(scale: scale).tileZoom(minZoom: 0, maxZoom: maxZoom);
      expect(zoom(PaperMapScale.onFoot), 14);
      expect(zoom(PaperMapScale.district), 14);
      expect(zoom(PaperMapScale.surroundings), 13);
      expect(zoom(PaperMapScale.district, 11), 11);
    });

    test('knows when the map ends before the scale does', () {
      expect(_frame().isCoarse(14), isFalse);
      expect(_frame().isCoarse(12), isTrue);
      expect(_frame(scale: PaperMapScale.surroundings).isCoarse(13), isFalse);
      expect(_frame(scale: PaperMapScale.onFoot).isCoarse(14), isFalse);
    });
  });

  group('the numbers', () {
    test('of two places close together stay apart, each with its spot', () {
      final numbers = placePaperMapNumbers(_frame(), const [
        _hannover,
        LatLng(52.3768, 9.7320),
        LatLng(52.4900, 9.9000),
        LatLng(52.3657, 9.7380),
      ]);

      // The third is off the sheet: no disc, and the fourth is still 4.
      expect(numbers.map((number) => number.number), [1, 2, 4]);
      expect(numbers.first.isMoved, isFalse);
      expect(numbers[1].isMoved, isTrue);
      for (final one in numbers) {
        for (final other in numbers) {
          if (one == other) continue;
          expect(one.disc.distanceTo(other.disc), greaterThanOrEqualTo(5.6));
        }
      }
    });

    test('at the edge stay on the map', () {
      final frame = _frame();
      final bounds = frame.bounds;
      final number = placePaperMapNumbers(frame, [
        LatLng(bounds.north - 0.0001, bounds.west + 0.0001),
      ]).single;
      expect(number.disc.x, greaterThanOrEqualTo(2.8));
      expect(number.disc.y, greaterThanOrEqualTo(2.8));
    });
  });

  group('the drawing', () {
    late Theme theme;
    setUpAll(() {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      theme = container.read(mapThemeProvider(Brightness.light));
    });

    // Two tiles side by side and nothing else: the middle of their common
    // edge, on a sheet as high as it is wide.
    final frame = _frame(
      centre: LatLng(
        math.atan(
              (math.exp(math.pi * (1 - 2 * 5380.5 / 16384)) -
                      math.exp(-math.pi * (1 - 2 * 5380.5 / 16384))) /
                  2,
            ) *
            180 /
            math.pi,
        8635 / 16384 * 360 - 180,
      ),
      widthMm: 80,
      heightMm: 40,
    );

    (int, int, int) at(PaperMapPicture picture, double x, double y) {
      final index = ((y * 10).round() * picture.width + (x * 10).round()) * 3;
      return (
        picture.rgb[index],
        picture.rgb[index + 1],
        picture.rgb[index + 2],
      );
    }

    test('puts every tile where it belongs and leaves white what the map '
        'does not have', () async {
      final tiles = _Tiles({(8635, 5380): paperMapTile(water: true)});
      final picture = await drawPaperMap(
        frame: frame,
        theme: theme,
        tiles: tiles,
      );

      expect((picture.width, picture.height), (800, 400));
      expect(tiles.asked.map((tile) => (tile.x, tile.y)), [
        (8634, 5380),
        (8635, 5380),
      ]);
      expect((picture.tiles, picture.missing), (2, 1));

      expect(at(picture, 20, 20), (255, 255, 255));
      expect(at(picture, 39.8, 20), (255, 255, 255));
      // Right of the edge the lake begins, and it ends half a tile on.
      final lake = at(picture, 40.3, 20);
      expect(lake.$3, greaterThan(lake.$1 + 40), reason: 'blue: $lake');
      final half = 40 + frame.tileMm(14) / 2;
      expect(at(picture, half - 0.4, 20), lake);
      expect(at(picture, half + 0.4, 20), isNot(lake));
    });

    test('names the main road and lets the alley go without', () async {
      Future<PaperMapPicture> draw(List<TestStreet> streets) => drawPaperMap(
        frame: frame,
        theme: theme,
        tiles: _Tiles({
          (8634, 5380): paperMapTile(),
          (8635, 5380): paperMapTile(streets: streets),
        }),
      );
      // As long as their tile has room for only once.
      final alley = (name: 'a' * 24, kind: 'path', y: 2000);
      final main = (name: 'b' * 24, kind: 'primary', y: 2060);

      // So close that there is room for one of them. The alley comes first
      // in the tile and does not get it.
      final both = await draw([alley, main]);
      expect(both.rgb, (await draw([main])).rgb);
      expect(both.rgb, isNot((await draw([alley])).rgb));
    });

    test('writes a name on across the edge of its tile', () async {
      // Under the test's font a letter is a full block, so what is written
      // is found by its colour.
      final picture = await drawPaperMap(
        frame: frame,
        theme: theme,
        tiles: _Tiles({
          (8634, 5380): paperMapTile(),
          (8635, 5380): paperMapTile(
            streets: [
              // Longer than its tile has room for on either side.
              (name: 'x' * 24, kind: 'primary', y: 2048),
            ],
          ),
        }),
      );
      final ground = at(picture, 2, 2);
      final written = [
        for (var x = 0; x < 800; x++)
          if (at(picture, x / 10, 20) != ground) x,
      ];
      expect(written, isNotEmpty);
      expect(written.first, lessThan(400));
      expect(written.last, greaterThan(400));
    });

    test('stays under its bound of pixels', () async {
      final picture = await drawPaperMap(
        frame: frame,
        theme: theme,
        tiles: _Tiles({(8635, 5380): paperMapTile(water: true)}),
        maxPixels: 20000,
      );
      expect(picture.width * picture.height, lessThanOrEqualTo(20000));
      expect(picture.width, closeTo(200, 1));
    });

    test('stops when nobody waits for it, and does not take a damaged map '
        'for an empty one', () async {
      await expectLater(
        drawPaperMap(
          frame: frame,
          theme: theme,
          tiles: _Tiles({}),
          cancelled: () => true,
        ),
        throwsA(isA<PaperMapCancelled>()),
      );
      await expectLater(
        drawPaperMap(
          frame: frame,
          theme: theme,
          tiles: _Tiles({}, refusal: 422),
        ),
        throwsA(isA<ProviderException>()),
      );
    });
  });

  group('the sheet', () {
    final frame = _frame(
      widthMm: paperMapSheetWidth,
      heightMm: paperMapHeight(2),
    );
    final picture = PaperMapPicture(
      rgb: Uint8List(2 * 2 * 3),
      width: 2,
      height: 2,
      tiles: 1,
      missing: 0,
    );

    /// What the page draws, and the ratio it was asked to print.
    Future<({String drawn, int ratio, String pdf})> print(
      PdfPageFormat format,
    ) async {
      late int ratio;
      final bytes = await buildPaperMapSheet(
        frame: frame,
        picture: picture,
        numbers: placePaperMapNumbers(frame, const [_hannover]),
        wording: PaperMapWording(
          title: 'Umgebungskarte',
          createdOn: 'Erstellt am 27. Dezember 2026',
          places: ['Zuhause', 'Ein Name, länger als die Spalte. ' * 9],
          scale: (denominator) {
            ratio = denominator;
            return '1:$denominator';
          },
          scaleBar: const ('0', '1', '2 km'),
          credit: 'OpenStreetMap · openstreetmap.org/copyright',
        ),
        format: format,
      );
      final pdf = String.fromCharCodes(bytes);
      final drawn = StringBuffer();
      var from = 0;
      while ((from = pdf.indexOf('stream\n', from)) >= 0) {
        final to = pdf.indexOf('endstream', from);
        try {
          drawn.writeln(
            String.fromCharCodes(
              zlib.decode(bytes.sublist(from + 'stream\n'.length, to)),
            ),
          );
        } on FormatException {
          // A stream that is not compressed.
        }
        from = to + 'endstream'.length;
      }
      return (drawn: '$drawn', ratio: ratio, pdf: pdf);
    }

    /// The width of the map and of the bar on the page, in millimetres.
    ({double map, double bar}) measure(String drawn) {
      final image = RegExp(
        r'([\d.]+) 0 0 ([\d.]+) [\d.]+ [\d.]+ cm\s*/\w+ Do',
      ).firstMatch(drawn)!;
      // The bar is two millimetres high; its four parts are as well, and
      // its outline is the widest of them.
      final height = 2 * double.parse(image[1]!) / paperMapSheetWidth;
      final bar = [
        for (final match in RegExp(
          r'[\d.]+ [\d.]+ ([\d.]+) ([\d.]+) re',
        ).allMatches(drawn))
          if ((double.parse(match[2]!) - height).abs() < 0.01)
            double.parse(match[1]!),
      ].reduce(math.max);
      return (
        map: double.parse(image[1]!) / PdfPageFormat.mm,
        bar: bar / PdfPageFormat.mm,
      );
    }

    test('has the size it was drawn for on A4 and on Letter', () async {
      for (final format in [PdfPageFormat.a4, PdfPageFormat.letter]) {
        final sheet = await print(format);
        final size = measure(sheet.drawn);
        expect(sheet.ratio, 25000);
        expect(size.map, closeTo(190, 0.01));
        // Two kilometres at 1:25,000.
        expect(size.bar, closeTo(80, 0.01));
        expect(sheet.pdf, contains(_box(format)));
      }
    });

    test('shrinks on smaller paper with its bar, and says so', () async {
      for (final format in [PdfPageFormat.a5, PdfPageFormat.a4.landscape]) {
        final sheet = await print(format);
        final size = measure(sheet.drawn);
        expect(size.map, lessThan(150));
        expect(size.bar / size.map, closeTo(80 / 190, 0.0001));
        // Two kilometres on the shrunken bar.
        expect(
          sheet.ratio,
          closeTo(2000 * 1000 / size.bar, 51),
          reason: '$format',
        );
        expect(sheet.pdf, contains(_box(format)));
      }
    });

    test('goes onto a page where the paper has none, as a roll', () async {
      final sheet = await print(PdfPageFormat.roll80);
      expect(sheet.ratio, 25000);
      expect(sheet.pdf, contains(_box(PdfPageFormat.a4)));
    });

    test('fits its page with every number taken', () {
      expect(paperMapHeight(paperMapMaxPlaces), greaterThan(150));
      expect(paperMapHeight(0) * 190 * 100, lessThan(paperMapMaxPixels));
    });
  });
}

String _box(PdfPageFormat format) =>
    '/MediaBox[0 0 ${_number(format.width)} ${_number(format.height)}]';

/// As the pdf package writes one.
String _number(double value) =>
    value.toStringAsFixed(5).replaceFirst(RegExp(r'\.?0+$'), '');
