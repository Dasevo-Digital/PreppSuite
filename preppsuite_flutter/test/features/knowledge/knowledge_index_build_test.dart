import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/knowledge/application/knowledge_index_database.dart';
import 'package:preppsuite_flutter/features/knowledge/application/knowledge_providers.dart';
import 'package:preppsuite_flutter/features/knowledge/application/zim_archive.dart';
import 'package:preppsuite_flutter/features/knowledge/application/zim_store.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart'
    show FileByteRangeSource;

import 'zim_fixture.dart';

/// The one archive, open.
class _Open extends KnowledgeController {
  _Open(this.archive);

  final ZimArchive archive;

  @override
  Future<KnowledgeState> build() async => KnowledgeState(
    library: const [
      StoredArchive(id: 'a', location: '/archiv.zim', label: 'Archiv'),
    ],
    selectedId: 'a',
    archive: archive,
  );
}

/// An index on a disk that has filled up, or gone: every write fails, and
/// once [gone] every read as well.
class _Failing extends KnowledgeIndexDatabase {
  _Failing() : super.forTesting(NativeDatabase.memory());

  var gone = false;

  static const _full = FileSystemException(
    'No space left on device',
    null,
    OSError('No space left on device', 28),
  );

  @override
  Future<void> addArticles(
    List<({int entryIndex, String text})> articles, {
    required int position,
  }) async {
    gone = true;
    throw _full;
  }

  @override
  Future<String?> indexedArchive() async {
    if (gone) throw _full;
    return super.indexedArchive();
  }
}

/// A build that fails ends as stopped, never as running for ever (#340).
void main() {
  test('an index that cannot even be read back stands as stopped', () async {
    final workspace = Directory.systemTemp.createTempSync('index_build');
    addTearDown(() => workspace.deleteSync(recursive: true));
    final path = writeZim(
      workspace,
      ZimFixture(
        entries: [
          for (var i = 0; i < 3; i++)
            ZimFixtureEntry(
              namespace: 'C',
              url: 'Artikel$i',
              title: 'Artikel$i',
              content: utf8.encode('<p>Wasser $i</p>'),
            ),
        ],
      ),
    );
    final archive = await ZimArchive.open(
      await FileByteRangeSource.open(File(path)),
    );
    addTearDown(archive.close);
    final index = _Failing();
    addTearDown(index.close);
    final container = ProviderContainer(
      overrides: [
        knowledgeProvider.overrideWith(() => _Open(archive)),
        knowledgeIndexDatabaseProvider.overrideWithValue(index),
      ],
    );
    addTearDown(container.dispose);
    await container.read(knowledgeProvider.future);
    await container.read(knowledgeIndexProvider.future);

    await container.read(knowledgeIndexProvider.notifier).buildIndex();

    final state = container.read(knowledgeIndexProvider).value!;
    expect(state.status, isNot(KnowledgeIndexStatus.running));
    expect(state.status, KnowledgeIndexStatus.partial);
  });
}
