import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/features/downloads/application/download_folder.dart';
import 'package:preppsuite_flutter/features/maps/application/map_area_download.dart';
import 'package:preppsuite_flutter/features/maps/application/map_download_plan.dart';
import 'package:preppsuite_flutter/features/maps/application/map_download_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A download that meets OpenFreeMap's 50 MB before it is through (#503).
///
/// It used to end in an error with nothing kept. What is complete by then
/// is a map, and everything that names it has to name the level it has.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a map that came out shorter is in use, under the level it has',
    () async {
      SharedPreferences.setMockInitialValues({});
      final folder = Directory.systemTemp.createTempSync('preppsuite-short');
      addTearDown(() => folder.deleteSync(recursive: true));
      await const DownloadFolder().use(folder.path);
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Germany to level 9, whose last level alone is over the limit.
      final random = Random(1);
      final heavy = Uint8List.fromList(
        List.generate(200000, (_) => random.nextInt(256)),
      );
      final server = MockClient((request) async {
        final path = request.url.path;
        if (path == '/planet') {
          return http.Response(
            jsonEncode({
              'tiles': ['https://tiles.example/{z}/{x}/{y}.pbf'],
              'maxzoom': 14,
              'vector_layers': [
                for (final layer in ['water', 'transportation', 'landcover'])
                  {'id': layer},
              ],
            }),
            200,
          );
        }
        return path.startsWith('/9/')
            ? http.Response.bytes(heavy, 200)
            : http.Response('tile $path', 200);
      });

      final finished = Completer<MapDownloadState>();
      container.listen(mapDownloadProvider, (_, state) {
        if (finished.isCompleted) return;
        if (state.finishedPath != null || state.error != null) {
          finished.complete(state);
        }
      });
      await http.runWithClient(
        () => container
            .read(mapDownloadProvider.notifier)
            .start(
              plan: MapDownloadPlan.single(
                const MapArea(
                  minLongitude: 5.9,
                  minLatitude: 47.3,
                  maxLongitude: 15,
                  maxLatitude: 55.1,
                  maxZoom: 9,
                ),
              ),
              label: 'Deutschland (9)',
            ),
        () => server,
      );
      final state = await finished.future;

      expect(state.error, isNull);
      expect(state.shortened, (to: 8, planned: 9));
      final map = await container.read(offlineMapProvider.future);
      expect(map.problem, isNull);
      expect(map.label, 'Deutschland (8)');
      expect(map.archive!.header.maxZoom, 8);

      final path = state.finishedPath!;
      expect(path, contains('-z8-'));
      // The archive, and nothing to resume beside it.
      expect(folder.listSync().map((entry) => entry.path), [path]);
      expect(await container.read(unfinishedDownloadProvider.future), isNull);
    },
  );

  test('a label names the level that is there, and keeps the rest', () {
    String at12(String label) => labelWithLevel(label, planned: 14, to: 12);

    expect(at12('Köln (14)'), 'Köln (12)');
    expect(
      at12('Eigener Ausschnitt, Stufe 14'),
      'Eigener Ausschnitt, Stufe 12',
    );
    // Only the level, which stands last: not a number in a name.
    expect(at12('Bezirk 14 (14)'), 'Bezirk 14 (12)');
    expect(at12('Platz 1914'), 'Platz 1914');
  });
}
