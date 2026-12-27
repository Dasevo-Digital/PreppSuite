import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/platform_storage.dart';
import 'package:preppsuite_flutter/features/downloads/application/relink_files.dart';
import 'package:preppsuite_flutter/features/downloads/presentation/storage_away_notice.dart';
import 'package:preppsuite_flutter/features/knowledge/application/knowledge_providers.dart';
import 'package:preppsuite_flutter/features/knowledge/application/zim_store.dart';
import 'package:preppsuite_flutter/features/maps/application/map_archive_access.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_store.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../knowledge/zim_fixture.dart';
import '../maps/pmtiles_fixture.dart';

/// Files on a drive that is not connected (#523).
///
/// macOS connected it by itself, on the main thread, while the app was
/// starting: with the server switched off, the window froze. Now such a
/// file is away until somebody asks for it, and nothing is forgotten
/// meanwhile. The native half is checked by `tool/storage_bridge_check.py`
/// with a real drive.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const handle = 'bookmark://nas';
  late Directory workspace;

  /// The file on the drive, whether the drive is connected, and whether it
  /// can be.
  late Uint8List contents;
  late bool connected;
  late bool reachable;
  late List<String> calls;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    workspace = Directory.systemTemp.createTempSync('preppsuite-away');
    connected = false;
    reachable = true;
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeStorageChannel, (call) async {
          calls.add(call.method);
          final arguments = call.arguments as Map;
          switch (call.method) {
            case 'mount':
              return connected = reachable;
            case 'openFile':
              if (!connected) throw PlatformException(code: 'volume-away');
              return true;
            case 'readRange':
              final from = arguments['offset'] as int;
              final to = from + (arguments['length'] as int);
              return contents.sublist(
                from.clamp(0, contents.length),
                to.clamp(0, contents.length),
              );
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeStorageChannel, null);
    workspace.deleteSync(recursive: true);
  });

  test('a file on it is away, not broken', () async {
    await expectLater(
      NativeByteRangeSource.open(handle),
      throwsA(isA<StorageAwayException>()),
    );
    expect(calls, ['openFile'], reason: 'opening connects nothing');
  });

  test('the start does not take another map for it', () async {
    // The one map file in the download folder is another region's. Before,
    // it was remembered in place of the one on the drive.
    final other = File('${workspace.path}/andere.pmtiles')
      ..writeAsBytesSync([1]);
    await const OfflineMapStore().save(location: handle, label: 'NAS-Karte');
    FileRelinker relinker() => FileRelinker(
      folders: () async => [workspace],
      opens: locationOpens,
      remember: (path, label) async => path,
    );

    expect(await relinker().run(), 0);
    expect((await const OfflineMapStore().archive())!.location, handle);
    expect(calls, isNot(contains('mount')));

    // A file that is really gone from a connected drive is still looked for.
    connected = true;
    contents = Uint8List(0);
    expect(await relinker().run(), 1);
    expect((await const OfflineMapStore().archive())!.location, other.path);
  });

  test('the map stays remembered and comes back when asked for', () async {
    contents = buildArchive(
      minZoom: 1,
      maxZoom: 6,
      tiles: {(3, 4, 5): 'tile bytes'},
    );
    await const OfflineMapStore().save(location: handle, label: 'NAS-Karte');
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final state = await container.read(offlineMapProvider.future);
    expect(state.problem, OfflineMapProblem.away);
    expect(state.label, 'NAS-Karte');
    expect((await const OfflineMapStore().archive())!.location, handle);
    expect(calls, isNot(contains('mount')));
    if (!usesStorageBookmarks) return;

    final controller = container.read(offlineMapProvider.notifier);
    reachable = false;
    expect(await controller.reconnect(), isFalse);
    expect(
      container.read(offlineMapProvider).value!.problem,
      OfflineMapProblem.away,
    );

    reachable = true;
    expect(await controller.reconnect(), isTrue);
    expect(container.read(offlineMapProvider).value!.isReady, isTrue);
  });

  test('an archive stays in the library, and choosing it connects', () async {
    contents = File(
      writeZim(
        workspace,
        ZimFixture(
          entries: [
            ZimFixtureEntry(
              namespace: 'C',
              url: 'Artikel',
              title: 'Artikel',
              content: utf8.encode('<h1>Wasser</h1>'),
            ),
          ],
        ),
        name: 'nas.zim',
      ),
    ).readAsBytesSync();
    await const ZimStore().save(const [
      StoredArchive(id: 'nas', location: handle, label: 'nas.zim'),
    ], selectedId: 'nas');
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final state = await container.read(knowledgeProvider.future);
    expect(state.problem, KnowledgeProblem.away);
    expect(state.library.single.id, 'nas');
    expect(calls, isNot(contains('mount')));
    if (!usesStorageBookmarks) return;

    expect(
      await container.read(knowledgeProvider.notifier).select('nas'),
      isNull,
    );
    expect(container.read(knowledgeProvider).value!.isReady, isTrue);
    expect(calls.indexOf('mount'), lessThan(calls.lastIndexOf('openFile')));
  });

  test('a server that does not answer is not waited for without end', () async {
    if (!usesStorageBookmarks) return;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          nativeStorageChannel,
          (call) => Completer<Object?>().future,
        );
    expect(
      await connectStorage(handle, patience: const Duration(milliseconds: 20)),
      isFalse,
    );
    // A plain path has no drive to ask for.
    expect(await connectStorage('/Users/me/karte.pmtiles'), isTrue);
  });

  testWidgets('the notice says what is wrong and whether it worked', (
    tester,
  ) async {
    final answer = Completer<bool>();
    var asked = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StorageAwayNotice(
            onConnect: () {
              asked++;
              return answer.future;
            },
          ),
        ),
      ),
    );
    expect(find.textContaining('nicht verbunden'), findsOneWidget);

    await tester.tap(find.text('Laufwerk verbinden'));
    await tester.pump();
    // Asked once: the second tap finds the button waiting.
    await tester.tap(find.text('Laufwerk verbinden'), warnIfMissed: false);
    expect(asked, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    answer.complete(false);
    await tester.pumpAndSettle();
    expect(find.textContaining('ließ sich nicht verbinden'), findsOneWidget);
  });
}
