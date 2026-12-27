import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/downloads/application/archive_downloader.dart';
import 'package:preppsuite_flutter/features/downloads/application/download_folder.dart';
import 'package:preppsuite_flutter/features/downloads/application/download_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What happens to a finished download once it is handed over.
///
/// These archives are tens of gigabytes and take hours, and the banner
/// exists precisely so the user can go elsewhere meanwhile — so the
/// screen that started a download is normally gone by the time it
/// arrives. A take-up that closed over that screen's `WidgetRef` threw
/// the moment it ran; nothing caught it, and the banner went on saying
/// the download had finished. That is how a download folder came to hold
/// nine archives and the library none.
final markerProvider = Provider<String>((ref) => 'library');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the take-up of a finished download', () {
    late Directory folder;
    late ArchiveDownloadRequest request;
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      container = ProviderContainer();

      folder = Directory.systemTemp.createTempSync('preppsuite-takeup');
      await const DownloadFolder().use(folder.path);

      // Already on disk, so start() goes straight to the take-up — the
      // same branch a finished transfer reaches, without a server.
      File(
        '${folder.path}${Platform.pathSeparator}archive.zim',
      ).writeAsStringSync('not really an archive');
      request = ArchiveDownloadRequest(
        url: Uri.parse('https://example.invalid/archive.zim'),
        fileName: 'archive.zim',
        label: 'Klexikon',
      );
    });

    tearDown(() {
      container.dispose();
      folder.deleteSync(recursive: true);
    });

    test('asked for again, it fetches rather than reopening the copy on '
        'disk (#295)', () async {
      var tookUp = false;
      final notifier = container.read(archiveDownloadProvider.notifier);
      await notifier.start(
        ArchiveDownloadRequest(
          url: request.url,
          fileName: request.fileName,
          label: request.label,
          replace: true,
        ),
        onFinished: (downloadRef, path, label) async {
          tookUp = true;
          return null;
        },
      );

      // "Download again, because the file is damaged" used to open the
      // damaged file once more without a byte being fetched.
      expect(tookUp, isFalse);
      expect(container.read(archiveDownloadProvider).finishedPath, isNull);
      await notifier.cancel();
    });

    test('is handed a ref that reads providers', () async {
      String? seen;
      await container
          .read(archiveDownloadProvider.notifier)
          .start(
            request,
            onFinished: (downloadRef, path, label) async {
              seen = downloadRef.read(markerProvider);
              return null;
            },
          );

      expect(seen, 'library');
      final state = container.read(archiveDownloadProvider);
      expect(state.finishedPath, endsWith('archive.zim'));
      expect(state.takeUpProblem, isNull);
    });

    test('says so when it throws, instead of announcing success', () async {
      await container
          .read(archiveDownloadProvider.notifier)
          .start(
            request,
            onFinished: (downloadRef, path, label) async =>
                throw StateError('the screen is gone'),
          );

      final state = container.read(archiveDownloadProvider);
      expect(state.finishedPath, isNotNull, reason: 'the file did arrive');
      expect(
        state.takeUpProblem,
        contains('the screen is gone'),
        reason: 'the banner must not say the download simply finished',
      );
    });
  });

  test('a download that did not match its checksum is asked for again as it '
      'was (#520)', () async {
    SharedPreferences.setMockInitialValues({});
    final folder = await Directory.systemTemp.createTemp('preppsuite-again');
    addTearDown(() => folder.delete(recursive: true));
    await const DownloadFolder().use(folder.path);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    // Real sockets rather than the binding's answer of 400 to everything.
    HttpOverrides.global = null;

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var served = 'vertauscht';
    server.listen((request) {
      request.response.write(
        request.uri.path.endsWith('.sha256')
            // Of "klexikon!!".
            ? '9b9939c96635e36140be154ddff01519'
                  '32fbdca1bd6a9eabf4250e8dc173e9ea  a.zim'
            : served,
      );
      unawaited(request.response.close());
    });

    final taken = <String>[];
    final notifier = container.read(archiveDownloadProvider.notifier);
    Future<ArchiveDownloadState> settled() async {
      while (container.read(archiveDownloadProvider).isRunning) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      return container.read(archiveDownloadProvider);
    }

    await notifier.start(
      ArchiveDownloadRequest(
        url: Uri.parse('http://127.0.0.1:${server.port}/a.zim'),
        sha256Url: Uri.parse('http://127.0.0.1:${server.port}/a.zim.sha256'),
        fileName: 'a.zim',
        label: 'Klexikon',
      ),
      onFinished: (downloadRef, path, label) async {
        taken.add(label);
        return null;
      },
    );
    expect(
      (await settled()).error,
      isA<DownloadException>().having(
        (e) => e.problem,
        'problem',
        DownloadProblem.checksum,
      ),
    );
    expect(taken, isEmpty);
    expect(folder.listSync(), isEmpty);

    served = 'klexikon!!';
    await notifier.again();
    final state = await settled();
    expect(state.error, isNull);
    expect(state.progress?.matchedChecksum, isTrue);
    await pumpEventQueue();
    expect(taken, ['Klexikon']);
  });

  // A catalogue is somebody else's server, and the file name comes out of
  // its download link — `Uri.pathSegments` decodes `%2F`, so a link ending
  // in `..%2F..%2Fx.zim` used to land two folders above the download one.
  group('a file name from a catalogue', () {
    late Directory folder;
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      container = ProviderContainer();
      folder = Directory.systemTemp.createTempSync('preppsuite-name');
      await const DownloadFolder().use(
        '${folder.path}${Platform.pathSeparator}downloads',
      );
      Directory(
        '${folder.path}${Platform.pathSeparator}downloads',
      ).createSync();
    });

    tearDown(() {
      container.dispose();
      folder.deleteSync(recursive: true);
    });

    final link = Uri.parse('https://example.invalid/zim/..%2Fescaped.zim');

    test('decodes to a path, which is why it has to be checked', () {
      expect(link.pathSegments.last, '../escaped.zim');
    });

    for (final name in [
      link.pathSegments.last,
      r'..\escaped.zim',
      'sub/escaped.zim',
      '..',
      '',
    ]) {
      test('is refused when it is "$name"', () async {
        // Lying where it would land, so a refusal that only checked for
        // an existing file would still be caught taking it up.
        File(
          '${folder.path}${Platform.pathSeparator}escaped.zim',
        ).writeAsStringSync('outside');
        var takenUp = false;

        await container
            .read(archiveDownloadProvider.notifier)
            .start(
              ArchiveDownloadRequest(
                url: link,
                fileName: name,
                label: 'Klexikon',
              ),
              onFinished: (ref, path, label) async {
                takenUp = true;
                return null;
              },
            );

        final state = container.read(archiveDownloadProvider);
        expect(state.error, isA<DownloadException>());
        expect(state.finishedPath, isNull);
        expect(takenUp, isFalse);
      });
    }

    test('is accepted when it is a plain name', () {
      expect(
        ArchiveDownloadRequest(
          url: link,
          fileName: 'wikipedia_de_all_nopic_2026-09.zim',
          label: 'Wikipedia',
        ).hasSafeFileName,
        isTrue,
      );
    });
  });

  testWidgets('a callback holding a screen ref fails once the screen is gone', (
    tester,
  ) async {
    // Why the callback is handed the notifier's ref rather than closing
    // over the starting screen's. No download here: this is about the
    // lifetime of a `WidgetRef`, which is what the old shape got wrong.
    late Future<String> Function() later;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              later = () async => ref.read(markerProvider);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    expect(await later(), 'library', reason: 'while the screen is there');

    // The user goes back to the encyclopedia; the download runs on.
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: Placeholder())),
    );

    await expectLater(later(), throwsA(anything));
  });
}
