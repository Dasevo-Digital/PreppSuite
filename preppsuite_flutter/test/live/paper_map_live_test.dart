import 'dart:io';
import 'dart:ui' show Brightness;

import 'package:flutter/services.dart' show ByteData, FontLoader;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:preppsuite_flutter/features/maps/application/map_area_download.dart';
import 'package:preppsuite_flutter/features/maps/application/map_download_plan.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/paper_map.dart';
import 'package:preppsuite_flutter/features/maps/application/paper_map_drawing.dart';
import 'package:preppsuite_flutter/features/maps/application/paper_map_sheet.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_tile_provider.dart';
import 'package:preppsuite_flutter/features/maps/application/tile_source.dart';

/// Real sheets out of a small real map, to be looked at (#529). About 140
/// tiles are downloaded from OpenFreeMap.
///
///   PREPPSUITE_TEST_NETWORK=1 PREPPSUITE_PAPER_OUT=~/Desktop/karten \
///     flutter test test/live/paper_map_live_test.dart
///
/// writes one PDF for each scale, and the middle one for other paper. What
/// no fixture shows is whether the names of a town can be read, and what
/// is left of the map without colours.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final out = Platform.environment['PREPPSUITE_PAPER_OUT'];
  final reason = Platform.environment['PREPPSUITE_TEST_NETWORK'] == null
      ? 'set PREPPSUITE_TEST_NETWORK=1 to download a small map'
      : null;

  /// The style asks for Roboto. A device falls back on its own font for
  /// it, a test on one that is all blocks.
  Future<void> loadFonts() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    for (final (family, file) in [
      ('Roboto Regular', 'Roboto-Regular.ttf'),
      ('Roboto Medium', 'Roboto-Medium.ttf'),
      ('Roboto Condensed Italic', 'RobotoCondensed-Italic.ttf'),
    ]) {
      final font = File('$root/bin/cache/artifacts/material_fonts/$file');
      if (!font.existsSync()) continue;
      final bytes = ByteData.sublistView(font.readAsBytesSync());
      await (FontLoader(family)..addFont(Future.value(bytes))).load();
    }
  }

  test(
    'a town on paper, in every scale',
    () async {
      // The binding's stand-in answers every request with 400.
      HttpOverrides.global = null;
      await loadFonts();
      final workspace = Directory.systemTemp.createTempSync('paper');
      addTearDown(() => workspace.deleteSync(recursive: true));

      final target = '${workspace.path}/hannover.pmtiles';
      await MapAreaDownloader(concurrency: 4)
          .download(
            plan: MapDownloadPlan.single(
              const MapArea(
                minLongitude: 9.66,
                minLatitude: 52.32,
                maxLongitude: 9.82,
                maxLatitude: 52.43,
                maxZoom: 14,
              ),
            ),
            source: await TileSourceClient().load(MapTileProvider.openFreeMap),
            targetPath: target,
            workingDirectory: workspace,
          )
          .last;
      final archive = await PmTilesArchive.open(
        await FileByteRangeSource.open(File(target)),
      );
      addTearDown(archive.close);
      final container = ProviderContainer();
      addTearDown(container.dispose);

      const places = [
        LatLng(52.3759, 9.7320),
        LatLng(52.3765, 9.7329),
        LatLng(52.3657, 9.7380),
        LatLng(52.4400, 9.9000),
      ];
      for (final scale in PaperMapScale.values) {
        final frame = PaperMapFrame(
          centre: places.first,
          scale: scale,
          widthMm: paperMapSheetWidth,
          heightMm: paperMapHeight(places.length),
        );
        final watch = Stopwatch()..start();
        final picture = await drawPaperMap(
          frame: frame,
          theme: container.read(mapThemeProvider(Brightness.light)),
          tiles: PmTilesVectorTileProvider(archive),
        );
        stdout.writeln(
          '${scale.name}: ${picture.width} by ${picture.height} out of '
          '${picture.tiles} tiles in ${watch.elapsedMilliseconds} ms',
        );
        expect(picture.missing, 0);
        expect(
          picture.width * picture.height,
          lessThanOrEqualTo(paperMapMaxPixels),
        );

        for (final (name, format) in [
          ('a4', PdfPageFormat.a4),
          if (scale == PaperMapScale.district) ...[
            ('letter', PdfPageFormat.letter),
            ('a5', PdfPageFormat.a5),
            ('a4-landscape', PdfPageFormat.a4.landscape),
          ],
        ]) {
          final pdf = await buildPaperMapSheet(
            frame: frame,
            picture: picture,
            numbers: placePaperMapNumbers(frame, places),
            wording: PaperMapWording(
              title: 'Umgebungskarte: Zuhause',
              createdOn: 'Erstellt am 27. Dezember 2026',
              places: const [
                'Zuhause',
                'Treffpunkt in der Nähe',
                'Treffpunkt weiter weg',
                'Garten (nicht auf dem Blatt: 13,4 km nordöstlich)',
              ],
              scale: (denominator) => 'Maßstab 1:$denominator',
              scaleBar: ('', '', '${PaperScaleBar.on(scale).metres} m'),
              credit:
                  'OpenFreeMap © OpenMapTiles Data from OpenStreetMap · '
                  'openstreetmap.org/copyright',
            ),
            format: format,
          );
          // A sheet that does not get through a print queue is of no use.
          expect(pdf.length, lessThan(8 << 20));
          if (out != null) {
            (File(
              '$out/${scale.name}-$name.pdf',
            )..createSync(recursive: true)).writeAsBytesSync(pdf);
          }
        }
      }
    },
    skip: reason,
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
