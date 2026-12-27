import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/knowledge/application/knowledge_index_database.dart';
import 'package:preppsuite_flutter/features/knowledge/application/knowledge_providers.dart';
import 'package:preppsuite_flutter/features/knowledge/application/zim_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'zim_fixture.dart';

/// Several archives at once, and switching between them.
///
/// Before this the app held one: choosing a second one replaced the first,
/// which meant that keeping the school material and the encyclopedia meant
/// finding one of them again every time.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory workspace;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    workspace = Directory.systemTemp.createTempSync('preppsuite-library');
  });

  tearDown(() => workspace.deleteSync(recursive: true));

  /// A tiny but genuine archive, named by its own `M/Title` entry so the
  /// test can tell which one is open.
  String writeArchive(String title, String fileName) {
    return writeZim(
      workspace,
      ZimFixture(
        entries: [
          ZimFixtureEntry(
            namespace: 'C',
            url: 'Artikel',
            title: 'Artikel',
            content: utf8.encode('<h1>$title</h1>'),
          ),
          ZimFixtureEntry(
            namespace: 'M',
            url: 'Title',
            content: utf8.encode(title),
          ),
        ],
      ),
      name: fileName,
    );
  }

  Future<KnowledgeState> load(ProviderContainer container) =>
      container.read(knowledgeProvider.future);

  test('a second archive is added rather than replacing the first', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await load(container);

    final notifier = container.read(knowledgeProvider.notifier);
    final wikibooks = writeArchive('Wikibooks', 'wikibooks.zim');
    final klexikon = writeArchive('Klexikon', 'klexikon.zim');

    expect(
      await notifier.useArchive(location: wikibooks, label: 'Wikibooks'),
      isNull,
    );
    expect(
      await notifier.useArchive(location: klexikon, label: 'Klexikon'),
      isNull,
    );

    final state = container.read(knowledgeProvider).requireValue;
    expect(state.library.map((a) => a.label), ['Wikibooks', 'Klexikon']);
    expect(state.label, 'Klexikon');
    expect(state.title, 'Klexikon');
    expect(state.isReady, isTrue);
  });

  test('switching opens the other one and keeps the library', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await load(container);

    final notifier = container.read(knowledgeProvider.notifier);
    await notifier.useArchive(
      location: writeArchive('Wikibooks', 'wikibooks.zim'),
      label: 'Wikibooks',
    );
    await notifier.useArchive(
      location: writeArchive('Klexikon', 'klexikon.zim'),
      label: 'Klexikon',
    );

    final wikibooksId = container
        .read(knowledgeProvider)
        .requireValue
        .library
        .first
        .id;

    expect(await notifier.select(wikibooksId), isNull);

    final state = container.read(knowledgeProvider).requireValue;
    expect(state.selectedId, wikibooksId);
    expect(state.title, 'Wikibooks');
    expect(state.library, hasLength(2), reason: 'switching is not removing');
  });

  test('adding the same file twice does not list it twice', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await load(container);

    final notifier = container.read(knowledgeProvider.notifier);
    final path = writeArchive('Wikibooks', 'wikibooks.zim');

    await notifier.useArchive(location: path, label: 'Wikibooks');
    await notifier.useArchive(location: path, label: 'Wikibooks');

    expect(
      container.read(knowledgeProvider).requireValue.library,
      hasLength(1),
    );
  });

  test('what came of the checksum is kept with the archive (#520)', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await load(container);

    final notifier = container.read(knowledgeProvider.notifier);
    final path = writeArchive('Wikibooks', 'wikibooks.zim');
    await notifier.useArchive(location: path, label: 'Wikibooks');
    bool? noted() => container
        .read(knowledgeProvider)
        .requireValue
        .library
        .single
        .matchedChecksum;
    expect(noted(), isNull, reason: 'nothing is claimed of a file picked');

    final open = container.read(knowledgeProvider).requireValue.archive;
    await notifier.noteChecksum(path, matched: false);
    expect(noted(), isFalse);
    expect(
      container.read(knowledgeProvider).requireValue.archive,
      same(open),
      reason: 'the open archive stays open',
    );
    final stored = await const ZimStore().library();
    expect(stored.archives.single.matchedChecksum, isFalse);
    expect(
      stored.archives.single.relocated('/elsewhere').matchedChecksum,
      isFalse,
    );

    // Downloaded again, with a checksum this time.
    await notifier.noteChecksum(path, matched: true);
    expect(noted(), isTrue);
    await notifier.noteChecksum('/not/in/the/library.zim', matched: false);
    expect(noted(), isTrue);
  });

  test('the open archive chosen again is not opened anew (#407)', () async {
    // Choosing the same file again, or a backup that finds an identical
    // copy in place, reopened it -- and closed the reader a running index
    // build held, which then went on against it.
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await load(container);

    final notifier = container.read(knowledgeProvider.notifier);
    final path = writeArchive('Wikibooks', 'wikibooks.zim');
    await notifier.useArchive(location: path, label: 'Wikibooks');
    final before = container.read(knowledgeProvider).requireValue.archive!;

    expect(
      await notifier.useArchive(location: path, label: 'Wikibooks'),
      isNull,
    );

    final after = container.read(knowledgeProvider).requireValue;
    expect(after.archive, same(before));
    expect(before.isClosed, isFalse);
    expect(after.isReady, isTrue);
  });

  test('another file at the same place is opened anew (#407)', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await load(container);

    final notifier = container.read(knowledgeProvider.notifier);
    final path = writeArchive('Wikibooks', 'wikibooks.zim');
    await notifier.useArchive(location: path, label: 'Wikibooks');
    final before = container.read(knowledgeProvider).requireValue.archive!;

    // Replaced under the same name, with other contents.
    File(path).deleteSync();
    writeArchive('Wikibooks, neuer Stand mit mehr drin', 'wikibooks.zim');

    expect(
      await notifier.useArchive(location: path, label: 'Wikibooks'),
      isNull,
    );

    final after = container.read(knowledgeProvider).requireValue;
    expect(after.archive, isNot(same(before)));
    expect(before.isClosed, isTrue);
    expect(after.title, 'Wikibooks, neuer Stand mit mehr drin');
  });

  test('a download of the open archive gets it closed first (#408)', () async {
    // Windows does not rename onto an open file, so a download of the open
    // archive asks for it to be let go before it takes its place.
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await load(container);

    final notifier = container.read(knowledgeProvider.notifier);
    final path = writeArchive('Wikibooks', 'wikibooks.zim');
    await notifier.useArchive(
      location: path,
      label: 'Wikibooks',
      fileName: 'wikibooks.zim',
    );
    final before = container.read(knowledgeProvider).requireValue;

    await notifier.release(path: '${workspace.path}/other.zim');
    expect(container.read(knowledgeProvider).requireValue.isReady, isTrue);

    await notifier.release(path: path);
    final released = container.read(knowledgeProvider).requireValue;
    expect(released.isReady, isFalse);
    expect(before.archive!.isClosed, isTrue);
    expect(released.selectedId, before.selectedId, reason: 'still chosen');
    expect(released.library, hasLength(1));

    // The new file taken up opens it again, under the same entry.
    expect(
      await notifier.useArchive(
        location: path,
        label: 'Wikibooks',
        fileName: 'wikibooks.zim',
      ),
      isNull,
    );
    final reopened = container.read(knowledgeProvider).requireValue;
    expect(reopened.isReady, isTrue);
    expect(reopened.selectedId, before.selectedId);
  });

  test('on a Mac the open archive is known by its file name (#408)', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await load(container);

    final notifier = container.read(knowledgeProvider.notifier);
    await notifier.useArchive(
      location: writeArchive('Wikibooks', 'wikibooks.zim'),
      label: 'Wikibooks',
      fileName: 'wikibooks.zim',
    );

    // The library holds a bookmark there, which names no path.
    await notifier.release(
      path: '/Users/someone/Downloads/wikibooks.zim',
      fileName: 'wikibooks.zim',
    );
    expect(container.read(knowledgeProvider).requireValue.isReady, isFalse);
  });

  test('removing the open archive falls back to what is left', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await load(container);

    final notifier = container.read(knowledgeProvider.notifier);
    await notifier.useArchive(
      location: writeArchive('Wikibooks', 'wikibooks.zim'),
      label: 'Wikibooks',
    );
    await notifier.useArchive(
      location: writeArchive('Klexikon', 'klexikon.zim'),
      label: 'Klexikon',
    );

    final open = container.read(knowledgeProvider).requireValue.selectedId!;
    await notifier.remove(open);

    final state = container.read(knowledgeProvider).requireValue;
    expect(state.library.map((a) => a.label), ['Wikibooks']);
    expect(state.title, 'Wikibooks');
    expect(state.isReady, isTrue);
  });

  test(
    'a file that will not open leaves the library and the open one',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await load(container);

      final notifier = container.read(knowledgeProvider.notifier);
      await notifier.useArchive(
        location: writeArchive('Wikibooks', 'wikibooks.zim'),
        label: 'Wikibooks',
      );

      final nonsense = '${workspace.path}/nonsense.zim';
      File(nonsense).writeAsBytesSync(List.filled(200, 0));

      expect(
        await notifier.useArchive(location: nonsense, label: 'Unsinn'),
        KnowledgeProblem.unreadable,
      );

      final state = container.read(knowledgeProvider).requireValue;
      expect(state.library.map((a) => a.label), ['Wikibooks']);
      expect(state.title, 'Wikibooks', reason: 'the working one stayed open');
    },
  );

  test('the library survives a restart, with the same one open', () async {
    final first = ProviderContainer();
    await load(first);
    await first
        .read(knowledgeProvider.notifier)
        .useArchive(
          location: writeArchive('Wikibooks', 'wikibooks.zim'),
          label: 'Wikibooks',
        );
    await first
        .read(knowledgeProvider.notifier)
        .useArchive(
          location: writeArchive('Klexikon', 'klexikon.zim'),
          label: 'Klexikon',
        );
    first.dispose();

    final second = ProviderContainer();
    addTearDown(second.dispose);
    final state = await load(second);

    expect(state.library.map((a) => a.label), ['Wikibooks', 'Klexikon']);
    expect(state.title, 'Klexikon');
  });

  test('a library that cannot be read is not taken for none (#408)', () async {
    // It reads as an empty library, and with that every index on the disk
    // would have looked like one whose archive had gone.
    SharedPreferences.setMockInitialValues({'knowledgeArchives': '{kaputt'});
    expect(await const ZimStore().libraryIsReadable(), isFalse);

    SharedPreferences.setMockInitialValues({});
    expect(await const ZimStore().libraryIsReadable(), isTrue);

    await const ZimStore().save(const [], selectedId: null);
    expect(await const ZimStore().libraryIsReadable(), isTrue);
  });

  group('what the library already knows about an archive (#302)', () {
    Future<StoredArchive> added() async {
      final first = ProviderContainer();
      addTearDown(first.dispose);
      await load(first);
      await first
          .read(knowledgeProvider.notifier)
          .useArchive(
            location: writeArchive('Im Archiv', 'archiv.zim'),
            label: 'Archiv',
          );
      return (await load(first)).library.single;
    }

    Future<KnowledgeState> restart(StoredArchive stored) async {
      await const ZimStore().save([stored], selectedId: stored.id);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      return load(container);
    }

    StoredArchive described(StoredArchive entry, {int? sizeBytes}) =>
        entry.copyWith(
          sizeBytes: sizeBytes,
          title: 'Gespeichert',
          name: 'name',
          description: 'Beschreibung',
          cover: Uint8List.fromList([1, 2, 3]),
        );

    test('is not read from the file again at every start', () async {
      final state = await restart(described(await added()));

      expect(state.title, 'Gespeichert');
      expect(state.library.single.title, 'Gespeichert');
    });

    test('another file under the same id is read after all', () async {
      final entry = await added();

      final state = await restart(
        described(entry, sizeBytes: entry.sizeBytes! + 1),
      );

      expect(state.title, 'Im Archiv');
      expect(state.library.single.sizeBytes, entry.sizeBytes);
    });
  });

  group('carrying over a single-archive setup', () {
    test('the stored archive becomes a library of one', () async {
      SharedPreferences.setMockInitialValues({
        'knowledgeArchiveLocation': '/somewhere/wikipedia_de_all_maxi.zim',
        'knowledgeArchiveLabel': 'Wikipedia',
      });

      final stored = await const ZimStore().library();

      expect(stored.archives, hasLength(1));
      expect(stored.archives.single.label, 'Wikipedia');
      expect(stored.selectedId, legacyArchiveId);

      // The old keys are gone, so removing every archive later does not
      // resurrect this one.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('knowledgeArchiveLocation'), isNull);
    });

    test('its index keeps the file name it already has on disk', () {
      // Rebuilding a full-text index over a whole encyclopedia is hours.
      expect(
        KnowledgeIndexDatabase.fileNameFor(legacyArchiveId),
        'preppsuite_knowledge',
      );
      expect(
        KnowledgeIndexDatabase.fileNameFor('a1b2c3'),
        'preppsuite_knowledge_a1b2c3',
      );
    });
  });
}
