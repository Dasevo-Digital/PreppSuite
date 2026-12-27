import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:preppsuite_flutter/features/knowledge/application/article_traces.dart';
import 'package:preppsuite_flutter/features/knowledge/application/zim_archive.dart';
import 'package:preppsuite_flutter/features/knowledge/application/zim_http_server.dart';
import 'package:preppsuite_flutter/features/knowledge/presentation/article_screen.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart'
    show FileByteRangeSource;
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

import '../test/features/knowledge/zim_fixture.dart';

/// What the system's browser engine leaves on the disk of an article that
/// was read (#521). Looks into the engine's own files, so it needs the real
/// one: iOS or Android, on a simulator or an emulator.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Put together here: as a constant it would stand in the program itself,
  // which a debug build unpacks into one of the folders searched.
  final article = 'Blinddarmprobe${DateTime.now().microsecondsSinceEpoch}';

  testWidgets('an article that was read is nowhere on the disk', (
    tester,
  ) async {
    // Outside the folders searched below, or the archive itself is found.
    final workspace = Directory.systemTemp.createTempSync('traces-fixture');
    final path = writeZim(
      workspace,
      ZimFixture(
        entries: [
          ZimFixtureEntry(
            namespace: 'C',
            url: article,
            title: article,
            // The title is what the page finds of its own last visit.
            content: utf8.encode(
              '<!doctype html><meta charset="utf-8"><title>-</title>'
              '<h1>$article</h1><img src="$article.png">'
              '<script>document.title = "stored: " + '
              'localStorage.getItem("read");'
              'localStorage.setItem("read", "yes");</script>',
            ),
          ),
          ZimFixtureEntry(
            namespace: 'C',
            url: '$article.png',
            title: '$article.png',
            content: base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9Q'
              'DwADhgGAWjR9awAAAABJRU5ErkJggg==',
            ),
            mimeType: 1,
          ),
        ],
      ),
    );
    final archive = await ZimArchive.open(
      await FileByteRangeSource.open(File(path)),
    );
    final server = await ZimHttpServer.start(archive);
    addTearDown(() async {
      await server.close();
      await archive.close();
      workspace.deleteSync(recursive: true);
    });
    final uri = server.uriFor((await archive.findByUrl('C', article))!);

    Future<void> read(String expected) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ArticleScreen(title: article, uri: uri),
        ),
      );
      final deadline = DateTime.now().add(const Duration(seconds: 60));
      while (find.text(expected).evaluate().isEmpty) {
        if (DateTime.now().isAfter(deadline)) {
          final bar = tester.widget<AppBar>(find.byType(AppBar));
          fail('"$expected" never came, the title is ${bar.title}');
        }
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }

    await read('stored: null');
    await read('stored: yes');
    // The engines write behind the page.
    await tester.pump(const Duration(seconds: 1));
    await Future<void>.delayed(const Duration(seconds: 8));

    final engine = Platform.isAndroid
        ? (await getApplicationSupportDirectory()).parent
        : await getLibraryDirectory();
    final needle = ascii.encode(article);
    var searched = 0;
    final found = <String>[];
    await for (final file in engine.list(recursive: true, followLinks: false)) {
      if (file is! File || file.path.startsWith(workspace.path)) continue;
      final List<int> bytes;
      try {
        bytes = await file.readAsBytes();
      } on FileSystemException {
        continue;
      }
      searched++;
      if (file.path.contains(article) || _contains(bytes, needle)) {
        found.add(file.path.substring(engine.path.length));
      }
    }
    expect(searched, greaterThan(0));
    expect(found, isEmpty);

    // What a script of the archive stored itself goes with the household.
    await const ArticleTraces().clear();
    await read('stored: null');
  });
}

bool _contains(List<int> bytes, List<int> needle) {
  outer:
  for (var i = 0; i <= bytes.length - needle.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (bytes[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}
