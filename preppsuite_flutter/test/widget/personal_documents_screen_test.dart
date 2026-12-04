import 'dart:io';

import 'package:drift/drift.dart' show QueryExecutor;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/local_database_encryption.dart';
import 'package:preppsuite_flutter/core/platform_storage.dart';
import 'package:preppsuite_flutter/features/knowledge/application/document_text_recognition.dart';
import 'package:preppsuite_flutter/features/knowledge/application/personal_document_index.dart';
import 'package:preppsuite_flutter/features/knowledge/application/personal_document_store.dart';
import 'package:preppsuite_flutter/features/knowledge/application/text_recognition.dart';
import 'package:preppsuite_flutter/features/knowledge/presentation/personal_documents_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'accessibility.dart';

/// The household's own documents.
///
/// The screen had no test, and it is the one holding the most sensitive
/// thing the app stores: a full-text index of whatever somebody scanned
/// in — insurance policies, medical letters, contracts. What it promises
/// about that index is therefore not decoration, and neither is the
/// question in front of throwing it away.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> show(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const PersonalDocumentsScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('with nothing added it says so rather than looking broken', (
    tester,
  ) async {
    await show(tester);

    expect(find.textContaining('Noch keine eigenen Dokumente'), findsOneWidget);
  });

  testWidgets('it states that the files themselves are not duplicated', (
    tester,
  ) async {
    // The fact somebody adding a medical letter needs from this screen:
    // nothing is copied anywhere they would afterwards have to remember
    // about. The other half — that the text index stays on the device —
    // is said in the dialog that offers the indexing, which is where the
    // choice is made.
    await show(tester);

    expect(find.textContaining('nicht dupliziert'), findsOneWidget);
    expect(find.textContaining('bleiben an ihrem Speicherort'), findsOneWidget);
  });

  testWidgets('clearing the index asks first, and says what survives', (
    tester,
  ) async {
    // Not undoable — the index has to be rebuilt from the files, which
    // may be on a drive that is no longer plugged in. So this one asks,
    // and the question says the originals are untouched, because the
    // sentence somebody fears is "your documents are gone".
    await show(tester);

    await tester.tap(find.byTooltip('Suchindex löschen'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.textContaining('Originaldateien bleiben erhalten'),
      findsOneWidget,
    );
  });

  testWidgets('and abandoning that question changes nothing', (tester) async {
    await show(tester);
    await tester.tap(find.byTooltip('Suchindex löschen'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('the screen meets the accessibility guidelines', (tester) async {
    await show(tester);
    await expectAccessible(tester);
  });

  testWidgets('the screen survives twice the font size', (tester) async {
    useLargeText(tester);
    await show(tester);
  });

  testWidgets('a file changed since indexing is named, with a way out', (
    tester,
  ) async {
    // #77: documents are read where they lie, so a newer edition saved
    // over one leaves its index answering from the old text. The real
    // file below no longer matches the fingerprint the index was built
    // with.
    late Directory dir;
    await tester.runAsync(() async {
      dir = await Directory.systemTemp.createTemp('docs');
      final file = File('${dir.path}/Police.md');
      await file.writeAsString('Neue Fassung', flush: true);
      const store = PersonalDocumentStore();
      final id = (await store.add(
        location: file.path,
        label: 'Police.md',
      )).single.id;
      await store.updateIndex(
        id,
        status: 'ready',
        characters: 12,
        fingerprint: 'f1:5:1:alt',
      );
    });
    addTearDown(() => dir.delete(recursive: true));

    await show(tester);
    // The check reads the file for real, one await after another, and
    // each real read only completes outside the test's fake clock.
    final changed = find.textContaining('Datei geändert');
    for (var i = 0; i < 50 && changed.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }

    expect(find.textContaining('Datei geändert'), findsOneWidget);
    expect(find.textContaining('Ein Dokument hat sich'), findsOneWidget);
    expect(find.text('Index aktualisieren'), findsOneWidget);
  });

  group('documents in the Downloads folder (#33)', () {
    late Directory downloads;

    setUp(() async {
      downloads = await Directory.systemTemp.createTemp('downloads');
      await File('${downloads.path}/Broschuere.pdf').writeAsString('x');
    });
    tearDown(() => downloads.delete(recursive: true));

    /// Lets the real file reads behind the suggestions finish: each step
    /// of them waits on the one before, and a fake clock moves none.
    Future<void> settle(WidgetTester tester) async {
      for (var round = 0; round < 10; round++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
    }

    Future<void> showWith(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      // The folder is read for real, so the screen is built where real
      // file reads can finish.
      await tester.runAsync(() async {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PersonalDocumentsScreen(
              downloadsDirectory: () async => downloads,
            ),
          ),
        );
      });
      await settle(tester);
    }

    testWidgets('are offered, with what the app reads to offer them', (
      tester,
    ) async {
      await showWith(tester);

      expect(find.text('Im Download-Ordner'), findsOneWidget);
      expect(find.text('Broschuere.pdf'), findsOneWidget);
      expect(find.textContaining('nur die Dateinamen'), findsOneWidget);
    });

    testWidgets('one that cannot be turned down says so, and stays (#435)', (
      tester,
    ) async {
      // Turning it down was started with nothing to catch a refused
      // write, which reached only the error log.
      await showWith(tester);
      final prefs = await SharedPreferences.getInstance();
      SharedPreferencesStorePlatform.instance = _RefusedWrite({
        for (final key in prefs.getKeys()) 'flutter.$key': prefs.get(key)!,
      });

      await tester.tap(find.byTooltip('Nicht mehr vorschlagen'));
      await settle(tester);

      expect(
        find.textContaining('Das System hat das abgelehnt'),
        findsOneWidget,
      );
      expect(find.text('Broschuere.pdf'), findsOneWidget);
    });

    testWidgets('and one turned down does not come back', (tester) async {
      await showWith(tester);

      await tester.tap(find.byTooltip('Nicht mehr vorschlagen'));
      await settle(tester);

      expect(find.text('Broschuere.pdf'), findsNothing);
      expect(find.text('Im Download-Ordner'), findsNothing);
    });
  });

  group('a scan without text (#66)', () {
    Future<void> showScan(
      WidgetTester tester, {
      required String label,
      required TextRecognitionSupport support,
      Future<PageSource> Function(PersonalDocument document)? pageSource,
      Future<PickedStorage?> Function()? pickFile,
    }) async {
      await tester.runAsync(() async {
        const store = PersonalDocumentStore();
        final added = await store.add(location: '/Scans/$label', label: label);
        await store.updateIndex(added.single.id, status: 'noText');
      });
      await tester.binding.setSurfaceSize(const Size(600, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PersonalDocumentsScreen(
            downloadsDirectory: () async => null,
            textRecognizer: _Recognizer(support),
            pageSource: pageSource,
            pickFile: pickFile,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('offers to recognise the text of a PDF', (tester) async {
      await showScan(
        tester,
        label: 'Broschuere.pdf',
        support: TextRecognitionSupport.available,
      );

      expect(find.byTooltip('Text erkennen'), findsOneWidget);
      await tester.tap(find.byTooltip('Text erkennen'));
      await tester.pumpAndSettle();

      // What it costs and what it cannot promise, before it starts.
      expect(find.textContaining('kann Lücken haben'), findsOneWidget);
      expect(find.textContaining('nichts verlässt es'), findsOneWidget);
    });

    testWidgets('says what is missing where nothing can read it', (
      tester,
    ) async {
      await showScan(
        tester,
        label: 'Broschuere.pdf',
        support: TextRecognitionSupport.needsTesseract,
      );

      await tester.tap(find.byTooltip('Text erkennen'));
      await tester.pumpAndSettle();

      expect(find.textContaining('tesseract-ocr-deu'), findsOneWidget);
    });

    testWidgets('a file the app lost its way to is asked for again', (
      tester,
    ) async {
      // A book in iCloud Drive after an update: the bookmark from the
      // earlier build no longer opened, and the screen said "failed".
      final opened = <String>[];
      await showScan(
        tester,
        label: 'Pilze.pdf',
        support: TextRecognitionSupport.available,
        pageSource: (document) async {
          opened.add(document.location);
          if (opened.length == 1) throw const PersonalDocumentUnreachable();
          throw StateError('stop here');
        },
        pickFile: () async => const PickedStorage(
          value: '/Neu/Pilze.pdf',
          label: 'Pilze.pdf',
        ),
      );

      await tester.tap(find.byTooltip('Text erkennen'));
      await tester.pumpAndSettle();
      // The run reads the file for real, and spins while it does, so it
      // is moved along by hand rather than settled.
      Future<void> run() async {
        for (var round = 0; round < 40; round++) {
          await tester.pump(const Duration(milliseconds: 100));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
        }
      }

      await tester.tap(find.widgetWithText(FilledButton, 'Text erkennen'));
      await run();

      expect(find.text('Kein Zugriff mehr auf „Pilze.pdf“'), findsOneWidget);
      expect(find.textContaining('außerhalb ihres Download-Ordners'), findsOne);
      await tester.tap(find.text('Datei neu auswählen'));
      await run();

      // The document points at what was picked, keeps its id, and the
      // recognition runs again without asking a second time.
      expect(opened, ['/Scans/Pilze.pdf', '/Neu/Pilze.pdf']);
      final stored = await tester.runAsync(
        () => const PersonalDocumentStore().load(),
      );
      expect(stored!.single.location, '/Neu/Pilze.pdf');
      expect(find.text('Text erkennen'), findsNothing);
    });

    testWidgets('an EPUB without text is not offered it', (tester) async {
      await showScan(
        tester,
        label: 'Buch.epub',
        support: TextRecognitionSupport.available,
      );

      expect(find.byTooltip('Text erkennen'), findsNothing);
    });
  });

  group('while the databases are being encrypted (#435)', () {
    // What reaches the index database was started with nothing to catch
    // its failure: the database refusing it put the failure into the
    // error log, and the list went on as if nothing had been asked.
    late LocalDatabaseEncryption original;
    late AppLocalizations l10n;
    late String id;

    setUp(() {
      original = LocalDatabaseEncryption.instance;
      LocalDatabaseEncryption.instance = _Busy();
    });
    tearDown(() => LocalDatabaseEncryption.instance = original);

    /// Lets a run finish until [until] is on the screen: it reads files
    /// for real, which only completes outside the test's fake clock.
    Future<void> settle(WidgetTester tester, {Finder? until}) async {
      for (var round = 0; round < 50; round++) {
        if (until != null && until.evaluate().isNotEmpty) break;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
        if (until == null && round >= 9) break;
      }
      await tester.pumpAndSettle();
    }

    Future<void> showIndexed(
      WidgetTester tester, {
      Directory? downloads,
      Future<PickedStorage?> Function()? pickFile,
      Future<PickedStorage?> Function()? pickFolder,
    }) async {
      await tester.runAsync(() async {
        const store = PersonalDocumentStore();
        id = (await store.add(
          location: '/Dokumente/Police.pdf',
          label: 'Police.pdf',
        )).single.id;
        await store.updateIndex(
          id,
          status: 'ready',
          characters: 1200,
          fingerprint: 'f1:5:1:police',
        );
      });
      await tester.binding.setSurfaceSize(const Size(600, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PersonalDocumentsScreen(
            downloadsDirectory: () async => downloads,
            pickFile: pickFile,
            pickFolder: pickFolder,
          ),
        ),
      );
      await settle(tester);
      l10n = AppLocalizations.of(
        tester.element(find.byType(PersonalDocumentsScreen)),
      )!;
    }

    /// Chooses [action] from the document's menu and lets the run finish.
    Future<void> choose(WidgetTester tester, String action) async {
      await tester.tap(find.byTooltip(l10n.documentActions));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await settle(tester, until: find.byType(SnackBar));
    }

    testWidgets('removing a document says so, and keeps it', (tester) async {
      await showIndexed(tester);

      await choose(tester, l10n.knowledgeDocumentRemove);

      expect(find.text(l10n.errorLocalDataBusy), findsOneWidget);
      expect(find.text('Police.pdf'), findsOneWidget);
      final stored = await tester.runAsync(
        () => const PersonalDocumentStore().load(),
      );
      expect(stored!.single.id, id);
    });

    testWidgets('indexing again says so, and is not left running', (
      tester,
    ) async {
      // Left "being indexed", the row would offer no new run: the menu
      // entry is off while one is under way.
      await showIndexed(tester);

      await choose(tester, l10n.knowledgeDocumentReindex);

      expect(find.text(l10n.errorLocalDataBusy), findsOneWidget);
      expect(find.textContaining(l10n.knowledgeDocumentIndexing), findsNothing);
      expect(
        find.textContaining(l10n.knowledgeDocumentIndexed),
        findsOneWidget,
      );
      final stored = (await tester.runAsync(
        () => const PersonalDocumentStore().load(),
      ))!.single;
      expect(stored.indexStatus, 'ready');
      expect(stored.indexedCharacters, 1200);
      expect(stored.sourceFingerprint, 'f1:5:1:police');
    });

    testWidgets('clearing the index says so', (tester) async {
      await showIndexed(tester);

      await tester.tap(find.byTooltip(l10n.knowledgeDocumentClearIndex));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, l10n.knowledgeDocumentClearIndex),
      );
      await settle(tester, until: find.byType(SnackBar));

      expect(find.text(l10n.errorLocalDataBusy), findsOneWidget);
      final stored = (await tester.runAsync(
        () => const PersonalDocumentStore().load(),
      ))!.single;
      expect(stored.indexStatus, 'ready');
    });

    testWidgets('taking a suggestion in says so, and is not left running', (
      tester,
    ) async {
      final downloads = Directory.systemTemp.createTempSync('downloads');
      addTearDown(() => downloads.deleteSync(recursive: true));
      File('${downloads.path}/Broschuere.pdf').writeAsStringSync('x');
      await showIndexed(tester, downloads: downloads);

      await tester.tap(find.text(l10n.knowledgeDownloadsTake));
      await settle(tester, until: find.text(l10n.errorLocalDataBusy));

      expect(find.text(l10n.errorLocalDataBusy), findsOneWidget);
      expect(find.textContaining(l10n.knowledgeDocumentIndexing), findsNothing);
      final taken = (await tester.runAsync(
        () => const PersonalDocumentStore().load(),
      ))!.singleWhere((document) => document.label == 'Broschuere.pdf');
      expect(taken.indexStatus, 'notIndexed');
    });

    testWidgets('adding a document says so, and is not left running', (
      tester,
    ) async {
      final folder = Directory.systemTemp.createTempSync('neu');
      addTearDown(() => folder.deleteSync(recursive: true));
      final file = File('${folder.path}/Notiz.md')
        ..writeAsStringSync('# Notiz');
      await showIndexed(
        tester,
        pickFile: () async =>
            PickedStorage(value: file.path, label: 'Notiz.md'),
      );

      await tester.tap(find.text(l10n.knowledgeDocumentAdd));
      await settle(tester, until: find.byType(AlertDialog));
      await tester.tap(
        find.widgetWithText(FilledButton, l10n.knowledgeDocumentAdd),
      );
      await settle(tester, until: find.text(l10n.errorLocalDataBusy));

      expect(find.text(l10n.errorLocalDataBusy), findsOneWidget);
      expect(find.textContaining(l10n.knowledgeDocumentIndexing), findsNothing);
      final added = (await tester.runAsync(
        () => const PersonalDocumentStore().load(),
      ))!.singleWhere((document) => document.label == 'Notiz.md');
      expect(added.indexStatus, 'notIndexed');
    });

    testWidgets('a folder import says so, and its progress ends', (
      tester,
    ) async {
      // The progress stayed when a run threw, and with it the folder
      // button stayed off until the screen was opened again.
      final folder = Directory.systemTemp.createTempSync('ordner');
      addTearDown(() => folder.deleteSync(recursive: true));
      File('${folder.path}/Notfallplan.md').writeAsStringSync('# Plan');
      File('${folder.path}/Kontakte.md').writeAsStringSync('# Kontakte');
      await showIndexed(
        tester,
        pickFolder: () async =>
            PickedStorage(value: folder.path, label: 'Ordner'),
      );

      await tester.tap(find.byTooltip(l10n.knowledgeDocumentAddFolder));
      await settle(tester, until: find.byType(AlertDialog));
      await tester.tap(
        find.widgetWithText(FilledButton, l10n.knowledgeDocumentAdd),
      );
      await settle(tester, until: find.text(l10n.errorLocalDataBusy));
      // Behind the message that the files were taken in.
      for (var round = 0; round < 3; round++) {
        if (find.text(l10n.errorLocalDataBusy).evaluate().isNotEmpty) break;
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }

      expect(find.text(l10n.errorLocalDataBusy), findsOneWidget);
      final button = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.folder_open_outlined),
      );
      expect(button.onPressed, isNotNull);
      expect(find.textContaining(l10n.knowledgeDocumentIndexing), findsNothing);
    });
  });
}

/// Preferences whose writes fail the way a platform channel fails.
class _RefusedWrite extends InMemorySharedPreferencesStore {
  _RefusedWrite(super.data) : super.withData();

  @override
  Future<bool> setValue(String type, String key, Object value) async =>
      throw PlatformException(code: 'write-failed');
}

/// An installation in the middle of encrypting its databases: nothing may
/// open one until that is done.
class _Busy extends LocalDatabaseEncryption {
  @override
  QueryExecutor open(String name) => throw const LocalDataBusy();
}

class _Recognizer implements TextRecognizer {
  const _Recognizer(this.answer);

  final TextRecognitionSupport answer;

  @override
  Future<TextRecognitionSupport> support({List<String>? languages}) async =>
      answer;

  @override
  Future<String> recognize(PageImage page, {List<String>? languages}) async =>
      '';
}
