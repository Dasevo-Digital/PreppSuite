import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:preppsuite_flutter/core/app_database_providers.dart';
import 'package:preppsuite_flutter/core/protected_navigation.dart';
import 'package:preppsuite_flutter/features/home/application/shell_layout.dart';
import 'package:preppsuite_flutter/features/incoming_files/application/incoming_file.dart';
import 'package:preppsuite_flutter/features/incoming_files/application/incoming_files.dart';
import 'package:preppsuite_flutter/features/incoming_files/presentation/file_drop_area.dart';
import 'package:preppsuite_flutter/features/incoming_files/presentation/incoming_file_intake.dart';
import 'package:preppsuite_flutter/features/inventory/presentation/inventory_csv_import_screen.dart';
import 'package:preppsuite_flutter/features/knowledge/application/personal_document_store.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/offline_map_store.dart';
import 'package:preppsuite_flutter/features/maps/application/personal_place.dart';
import 'package:preppsuite_flutter/features/settings/presentation/backup_card.dart';
import 'package:preppsuite_flutter/features/settings/presentation/passphrase_dialog.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/maps/pmtiles_fixture.dart';

/// A file another app hands over is asked about, and only then taken to the
/// import it belongs to (#533).
void main() {
  late Directory folder;
  late AppDatabase db;
  late IncomingFiles files;
  late ValueNotifier<bool> open;
  late List<ShellDestination> navigated;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    folder = Directory.systemTemp.createTempSync('preppsuite-intake');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    files = IncomingFiles();
    open = ValueNotifier(true);
    navigated = [];
  });
  tearDown(() async {
    await db.close();
    folder.deleteSync(recursive: true);
  });

  IncomingFile put(String name, Object content, {bool isCopy = false}) {
    final file = File(p.join(folder.path, name));
    content is String
        ? file.writeAsStringSync(content)
        : file.writeAsBytesSync(content as List<int>);
    return IncomingFile(location: file.path, name: name, isCopy: isCopy);
  }

  const gpx =
      '<gpx version="1.1"><wpt lat="52.5" lon="13.4">'
      '<name>Treffpunkt</name></wpt></gpx>';

  Future<ProviderContainer> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late ProviderContainer container;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => ValueListenableBuilder(
            valueListenable: open,
            builder: (context, isOpen, _) => ProtectedSurface.test(
              open: isOpen,
              child: Offstage(offstage: !isOpen, child: child),
            ),
          ),
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context);
                return IncomingFileIntake(
                  profile: const HouseholdProfile(
                    id: 'h',
                    name: 'Familie',
                    countryCode: 'DE',
                  ),
                  onNavigate: navigated.add,
                  screenFor: (destination) =>
                      Scaffold(body: Text('Tab ${destination.name}')),
                  files: files,
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return container;
  }

  /// Files are read outside the test's own clock.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 8)),
      );
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<List<PersonalPlace>> places(WidgetTester tester) async =>
      (await tester.runAsync(() => const PersonalPlaceStore().load()))!;

  testWidgets('places come in after the question, not before', (tester) async {
    await pump(tester);
    files.add([put('treffpunkt.gpx', gpx)]);
    await settle(tester);
    expect(
      find.text('„treffpunkt.gpx“ als Orte importieren?'),
      findsOneWidget,
    );
    expect(await places(tester), isEmpty);

    await tester.tap(find.text('Importieren'));
    await settle(tester);
    expect((await places(tester)).single.label, 'Treffpunkt');
    expect(find.text('Meine Orte'), findsOneWidget, reason: 'shown at once');
  });

  testWidgets('refused, nothing comes in and the copy is deleted', (
    tester,
  ) async {
    await pump(tester);
    final copy = put('treffpunkt.gpx', gpx, isCopy: true);
    files.add([copy]);
    await settle(tester);
    await tester.tap(find.text('Abbrechen'));
    await settle(tester);
    expect(await places(tester), isEmpty);
    expect(File(copy.location).existsSync(), isFalse);
  });

  testWidgets('a locked app says nothing, and asks once it is open', (
    tester,
  ) async {
    open.value = false;
    await pump(tester);
    files.add([put('treffpunkt.gpx', gpx)]);
    await settle(tester);
    expect(find.byType(AlertDialog, skipOffstage: false), findsNothing);
    expect(files.length, 1, reason: 'it waits');

    open.value = true;
    await settle(tester);
    expect(find.textContaining('treffpunkt.gpx'), findsOneWidget);
  });

  testWidgets('several are asked about one after the other', (tester) async {
    await pump(tester);
    files.add([
      put('eins.gpx', gpx),
      put('zwei.jpg', '\xFF\xD8'),
      put('drei.csv', 'name;menge\nReis;2'),
    ]);
    await settle(tester);
    expect(find.textContaining('eins.gpx'), findsOneWidget);
    expect(find.text('Danach kommen noch 2 Dateien.'), findsOneWidget);
    await tester.tap(find.text('Abbrechen'));
    await settle(tester);

    // One the app cannot use, in words that say what it can.
    expect(find.text('Datei nicht übernommen'), findsOneWidget);
    expect(find.textContaining('„zwei.jpg“ kann PreppSuite'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await settle(tester);

    expect(find.textContaining('drei.csv'), findsOneWidget);
    await tester.tap(find.text('Importieren'));
    await settle(tester);
    // The existing import, with its preview: nothing is stored yet.
    expect(find.byType(InventoryCsvImportScreen), findsOneWidget);
    expect(find.textContaining('drei.csv'), findsOneWidget);
    final stored = await tester.runAsync(() => db.inventoryItemsForSync('h'));
    expect(stored, isEmpty);
  });

  testWidgets('one that comes while an import is open is asked about', (
    tester,
  ) async {
    await pump(tester);
    files.add([put('eins.gpx', gpx)]);
    await settle(tester);
    await tester.tap(find.text('Importieren'));
    await settle(tester);
    expect(find.text('Meine Orte'), findsOneWidget);

    files.add([
      put(
        'zwei.gpx',
        '<gpx><wpt lat="1" lon="2"><name>Brunnen</name></wpt></gpx>',
        isCopy: true,
      ),
    ]);
    await settle(tester);
    expect(find.textContaining('zwei.gpx'), findsOneWidget);
    await tester.tap(find.text('Importieren'));
    await settle(tester);
    expect(find.text('Brunnen'), findsOneWidget);
    expect(File(p.join(folder.path, 'zwei.gpx')).existsSync(), isTrue);

    // Closed, its copy goes, and the page below shows the new place too.
    Navigator.of(tester.element(find.text('Brunnen'))).pop();
    await settle(tester);
    expect(File(p.join(folder.path, 'zwei.gpx')).existsSync(), isFalse);
    expect(find.text('Brunnen'), findsOneWidget);
  });

  testWidgets('a backup only leads to the card that restores one', (
    tester,
  ) async {
    await pump(tester);
    files.add([put('haushalt.preppsuite', 'PSBACKUP\x03\x00')]);
    await settle(tester);
    expect(find.textContaining('ist eine Datensicherung'), findsOneWidget);
    await tester.tap(find.text('Weiter'));
    await settle(tester);

    final card = tester.widget<BackupCard>(find.byType(BackupCard));
    expect(card.incoming!.name, 'haushalt.preppsuite');
    expect(find.text('Übergeben: „haushalt.preppsuite“'), findsOneWidget);
    expect(find.byType(PassphraseDialog), findsNothing);
  });

  testWidgets('a document is kept once its question is answered', (
    tester,
  ) async {
    await pump(tester);
    files.add([put('Notiz.md', '# Plan')]);
    await settle(tester);
    await tester.tap(find.text('Hinzufügen'));
    await settle(tester);
    final before = await tester.runAsync(const PersonalDocumentStore().load);
    expect(before, isEmpty);

    await tester.tap(find.widgetWithText(FilledButton, 'Dokument hinzufügen'));
    await settle(tester);
    final documents = await tester.runAsync(const PersonalDocumentStore().load);
    expect(documents!.single.label, 'Notiz.md');
  });

  testWidgets('a map says which one it replaces, and is used', (tester) async {
    final old = put(
      'alt.pmtiles',
      buildArchive(minZoom: 1, maxZoom: 6, tiles: {(3, 4, 5): 'a'}),
    );
    await tester.runAsync(
      () => const OfflineMapStore().save(location: old.location, label: 'Alt'),
    );
    final container = await pump(tester);
    files.add([
      put(
        'neu.pmtiles',
        buildArchive(minZoom: 1, maxZoom: 6, tiles: {(3, 4, 5): 'b'}),
      ),
    ]);
    await settle(tester);
    expect(find.textContaining('ersetzt „Alt“'), findsOneWidget);
    await tester.tap(find.text('Verwenden'));
    await settle(tester);
    expect(container.read(offlineMapProvider).value!.label, 'neu.pmtiles');
    expect(navigated, [ShellDestination.map]);
  });

  testWidgets('a map that is none leaves the old one in use', (tester) async {
    await pump(tester);
    final broken = put('kaputt.pmtiles', 'PMTiles\x03 und sonst nichts');
    files.add([broken]);
    await settle(tester);
    await tester.tap(find.text('Verwenden'));
    await settle(tester);
    expect(navigated, isEmpty);
    expect(find.textContaining('lässt sich nicht lesen'), findsOneWidget);
    final stored = await tester.runAsync(const OfflineMapStore().archive);
    expect(stored, isNull);
    expect(File(broken.location).existsSync(), isTrue, reason: 'not ours');
  });

  testWidgets('an open dialog is not covered', (tester) async {
    await pump(tester);
    final context = tester.element(find.byType(IncomingFileIntake));
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(content: Text('Kennwort')),
      ),
    );
    await settle(tester);
    files.add([put('treffpunkt.gpx', gpx)]);
    await settle(tester);
    expect(find.textContaining('treffpunkt.gpx'), findsNothing);

    Navigator.of(context).pop();
    await settle(tester);
    expect(find.textContaining('treffpunkt.gpx'), findsOneWidget);
  });

  testWidgets('a file dropped into the window waits for the question', (
    tester,
  ) async {
    if (!FileDropArea.supported) return;
    final file = put('treffpunkt.gpx', gpx);
    final sub = Directory(p.join(folder.path, 'Ordner'))..createSync();
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: FileDropArea(child: Text('App')),
      ),
    );
    Future<void> native(String method, Object? arguments) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'desktop_drop',
        const StandardMethodCodec().encodeMethodCall(
          MethodCall(method, arguments),
        ),
        (_) {},
      );
    }

    await native('entered', [10.0, 10.0]);
    await tester.pump();
    expect(find.text('Zum Übernehmen hier ablegen'), findsOneWidget);
    if (!Platform.isMacOS) return;
    await native('performOperation_macos', [
      for (final path in [file.location, sub.path])
        {
          'path': path,
          'isDirectory': path == sub.path,
          'fromPromise': path == file.location,
        },
    ]);
    await settle(tester);
    expect(find.text('Zum Übernehmen hier ablegen'), findsNothing);
    final waiting = IncomingFiles.instance;
    expect(waiting.length, 1, reason: 'a folder is no file');
    final dropped = waiting.take();
    expect(dropped.location, file.location);
    expect(dropped.isCopy, isTrue);
  });
}
