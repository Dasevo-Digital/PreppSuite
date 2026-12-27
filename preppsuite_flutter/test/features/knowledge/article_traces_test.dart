import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:preppsuite_flutter/features/knowledge/application/article_traces.dart';
import 'package:preppsuite_flutter/features/knowledge/application/article_viewer.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the browser engine keeps of the articles read in it (#521).
///
/// That the engines really have nothing left afterwards is the business of
/// `integration_test/native_article_traces_test.dart`; this is about when
/// they are asked.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the embedded engine', () {
    var emptied = 0;
    Object? failure;
    ArticleTraces traces() => ArticleTraces(
      viewer: ArticleViewer.panel,
      windowFolder: () => fail('there is no folder to look for'),
      emptyEngine: () async {
        emptied++;
        if (failure case final failure?) throw failure;
      },
    );
    setUp(() {
      emptied = 0;
      failure = null;
    });

    test('is emptied once after the update, not at every start', () async {
      await traces().clearLeftOver();
      await traces().clearLeftOver();
      expect(emptied, 1);
    });

    test('is emptied again where it did not work', () async {
      failure = StateError('no engine right now');
      await traces().clearLeftOver();
      failure = null;
      await traces().clearLeftOver();
      expect(emptied, 2);
    });

    test('goes with the household every time, and once more at the next '
        'start if it refused', () async {
      await traces().clearLeftOver();
      await traces().clear();
      expect(emptied, 2);

      failure = StateError('no engine right now');
      await traces().clear();
      failure = null;
      await traces().clearLeftOver();
      expect(emptied, 4);
      await traces().clearLeftOver();
      expect(emptied, 4);
    });
  });

  group('the folder of the article window', () {
    late Directory home;
    late Directory folder;
    setUp(() {
      home = Directory.systemTemp.createTempSync('preppsuite-traces');
      folder = Directory(p.join(home.path, 'webview2'));
    });
    tearDown(() {
      Process.runSync('chmod', ['755', home.path]);
      home.deleteSync(recursive: true);
    });

    void read() =>
        File(
            p.join(folder.path, 'EBWebView', 'Default', 'History'),
          )
          ..createSync(recursive: true)
          ..writeAsStringSync('Diabetes');

    final traces = ArticleTraces(
      viewer: ArticleViewer.window,
      windowFolder: () async => folder,
      emptyEngine: () => fail('there is no engine to ask'),
    );

    test('is gone after every start', () async {
      for (var start = 0; start < 2; start++) {
        read();
        await traces.clearLeftOver();
        // Out of the way at once, so that a window can open; the files
        // themselves go behind the start.
        expect(folder.existsSync(), isFalse);
        while (home.listSync().isNotEmpty) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
      }
    });

    test('goes with the household, and what an interrupted start left '
        'behind does too', () async {
      read();
      folder.renameSync('${folder.path}.alt');
      read();
      await traces.clear();
      expect(home.listSync(), isEmpty);
    });

    test('nothing there is nothing to do', () async {
      await traces.clear();
      await traces.clearLeftOver();
      expect(home.listSync(), isEmpty);
    });

    test(
      'stays whole while it is in use, and goes at the next start',
      () async {
        read();
        // Stands in for Windows, which refuses to rename a folder with an
        // open file in it.
        Process.runSync('chmod', ['555', home.path]);
        await traces.clear();
        expect(
          File(
            p.join(folder.path, 'EBWebView', 'Default', 'History'),
          ).existsSync(),
          isTrue,
        );
        Process.runSync('chmod', ['755', home.path]);
        await traces.clearLeftOver();
        expect(folder.existsSync(), isFalse);
      },
      skip: Platform.isWindows ? 'needs chmod' : false,
    );
  });

  test('the reader the app draws itself keeps nothing', () async {
    final traces = ArticleTraces(
      viewer: ArticleViewer.builtIn,
      windowFolder: () => fail('no folder'),
      emptyEngine: () => fail('no engine'),
    );
    await traces.clearLeftOver();
    await traces.clear();
  });
}
