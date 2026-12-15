import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:preppsuite_flutter/core/app_user_agent.dart';
import 'package:preppsuite_flutter/core/http_client.dart';
import 'package:preppsuite_flutter/features/maps/application/tile_download_limits.dart';
import 'package:preppsuite_flutter/features/warnings/application/pegel_client.dart';
import 'package:preppsuite_flutter/features/warnings/application/radiation_client.dart';

/// Every request names the app and its version (#437).
///
/// Six places sent a fixed `PreppSuite/1.0`, and the warning feeds, the
/// gauges, the probes and the downloads went out under Dart's own name,
/// `Dart/<version> (dart:io)`. Overpass answers that with 406 (#119); a warning service
/// that did the same would drop warnings without a word.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(resetInstalledAppVersion);
  tearDown(resetInstalledAppVersion);

  void installed(String version) => PackageInfo.setMockInitialValues(
    appName: 'PreppSuite',
    packageName: 'de.dasevo.preppsuite',
    version: version,
    buildNumber: '1',
    buildSignature: '',
  );

  group('the name', () {
    test('is the app, its version and where its code is', () {
      expect(
        appUserAgent('3.1.0'),
        'PreppSuite/3.1.0 (+https://github.com/Dasevo-Digital/PreppSuite)',
      );
    });

    test('without a version it does not make one up', () {
      expect(
        appUserAgent(),
        'PreppSuite (+https://github.com/Dasevo-Digital/PreppSuite)',
      );
    });

    test('the map download is the same name with its purpose', () {
      expect(
        mapDownloadUserAgent('3.1.0'),
        'PreppSuite/3.1.0 (offline map download; '
        '+https://github.com/Dasevo-Digital/PreppSuite)',
      );
    });

    test('before the version is known it goes without, then with it', () async {
      installed('3.1.0');

      expect(currentAppUserAgent(), appUserAgent());
      await installedAppVersion();
      expect(currentAppUserAgent(), appUserAgent('3.1.0'));
    });

    test('carries the installed version', () async {
      installed('3.1.0');

      expect(await installedAppUserAgent(), appUserAgent('3.1.0'));
      expect(
        await installedMapDownloadUserAgent(),
        mapDownloadUserAgent('3.1.0'),
      );
    });
  });

  group('the default client', () {
    late List<http.BaseRequest> asked;
    late TimeoutClient client;

    setUp(() async {
      installed('3.1.0');
      // What `main` does before the first screen.
      await installedAppVersion();
      asked = [];
      client = TimeoutClient(
        inner: MockClient((request) async {
          asked.add(request);
          return http.Response('[]', 200);
        }),
      );
    });

    tearDown(() => client.close());

    test('names the app on a request that does not', () async {
      await client.get(Uri.parse('https://warnung.bund.de/api31/x.json'));

      expect(asked.single.headers['User-Agent'], appUserAgent('3.1.0'));
    });

    test('leaves a request its own name, however it is spelt', () async {
      await client.get(
        Uri.parse('https://tiles.openfreemap.org/planet'),
        headers: {'user-agent': 'PreppSuite/3.1.0 (test)'},
      );

      expect(asked.single.headers['User-Agent'], 'PreppSuite/3.1.0 (test)');
    });

    test('a gauge and a probe ask under it', () async {
      // Two of the feeds that went out as "Dart/<version>" until #437,
      // with the client the app gives them.
      await PegelClient(httpClient: client).fetchStations();
      await RadiationClient(
        httpClient: client,
      ).fetchReading(const RadiationStation(id: '083170410', name: 'Hausach'));

      expect(asked, hasLength(3));
      for (final request in asked) {
        expect(request.headers['User-Agent'], appUserAgent('3.1.0'));
      }
    });
  });

  group('the source', () {
    final sources = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.contains('/generated/'))
          file,
    ];

    test('every client starts from TimeoutClient', () {
      // A client of its own would go out under Dart's name again. The
      // local handover talks to another phone on the same network, not
      // to a service, and keeps its own.
      final own = RegExp(r'\bhttp\.Client\(\)|\bIOClient\(|\bHttpClient\(\)');
      final offenders = [
        for (final file in sources)
          if (!file.path.endsWith('core/http_client.dart') &&
              !file.path.endsWith('transfer/application/local_handover.dart') &&
              own.hasMatch(file.readAsStringSync()))
            file.path,
      ];

      expect(offenders, isEmpty);
    });

    test('no request names itself with a fixed string', () {
      final fixed = RegExp(r'''['"]User-Agent['"]\s*:\s*['"]''');
      final offenders = [
        for (final file in sources)
          if (fixed.hasMatch(file.readAsStringSync())) file.path,
      ];

      expect(offenders, isEmpty);
    });
  });
}
