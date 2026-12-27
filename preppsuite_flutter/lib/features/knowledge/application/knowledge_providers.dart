import 'dart:async' show unawaited;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_log.dart';
import '../../../core/memory_pressure_listener.dart';
import '../../../core/platform_storage.dart';
import '../../maps/application/map_archive_access.dart' show openMapArchive;
import 'knowledge_bookmark_store.dart';
import 'knowledge_index_database.dart';
import 'knowledge_indexer.dart';
import 'stemmers.dart';
import 'zim_archive.dart';
import 'zim_http_server.dart';
import 'zim_store.dart';

/// Why an archive cannot be used.
enum KnowledgeProblem {
  /// Missing, unreadable, or not a ZIM archive at all.
  unreadable,

  /// On a drive that is not connected (#523). It stays in the library, and
  /// [KnowledgeController.select] asks for the drive.
  away,
}

class KnowledgeState {
  const KnowledgeState({
    this.library = const [],
    this.selectedId,
    this.archive,
    this.server,
    this.title,
    this.problem,
  });

  /// Every archive the device knows about, in the order they were added.
  ///
  /// They stay registered; only one is open at a time. Opening a ZIM costs
  /// a header and a mime list — switching is a moment — but each open one
  /// holds a file handle and a listening port, and a library is meant to
  /// be allowed to grow.
  final List<StoredArchive> library;

  /// Which entry of [library] is open, if any.
  final String? selectedId;

  final ZimArchive? archive;

  /// Serves the archive to the article view. Started with the archive and
  /// stopped with it.
  final ZimHttpServer? server;

  /// The archive's own title, e.g. "Wikipedia (de, alle Artikel)".
  final String? title;

  final KnowledgeProblem? problem;

  StoredArchive? get selected {
    for (final archive in library) {
      if (archive.id == selectedId) return archive;
    }
    return null;
  }

  /// What to call the open file.
  String? get label => selected?.label;

  bool get isReady => archive != null && server != null;

  /// Whether anything has been added, whether or not it opens.
  bool get isConfigured => library.isNotEmpty;

  /// Identifies the archive an index was built from.
  ///
  /// Name, entry count and cluster count together: not a checksum — that
  /// would mean reading tens of gigabytes — but enough that swapping one
  /// download for another is noticed, and an index of entry numbers is
  /// never used against the wrong file.
  String? get fingerprint {
    final header = archive?.header;
    final name = label;
    if (header == null || name == null) return null;
    return '$name|${header.entryCount}|${header.clusterCount}';
  }
}

class KnowledgeController extends AsyncNotifier<KnowledgeState> {
  static const _store = ZimStore();

  /// The archive currently open, held here rather than read back out of
  /// [state] so that closing it does not depend on the state still being
  /// readable.
  ZimArchive? _currentArchive;
  ZimHttpServer? _currentServer;

  @override
  Future<KnowledgeState> build() async {
    ref.onDispose(_closeCurrent);
    final memory = MemoryPressureListener(
      () => _currentArchive?.clearClusterCache(),
    );
    ref.onDispose(memory.dispose);

    final stored = await _store.library();
    // Not waited for: the library opens as it always did. What is deleted
    // belongs to no archive in the library as it is when the file comes up.
    unawaited(
      _deleteOrphanedIndexes(
        () => {
          for (final archive in state.value?.library ?? stored.archives)
            archive.id,
        },
      ),
    );
    if (stored.archives.isEmpty) return const KnowledgeState();

    // A selection that names nothing falls back to the first entry rather
    // than opening a library with nothing in it.
    final wanted = stored.archives.firstWhere(
      (archive) => archive.id == stored.selectedId,
      orElse: () => stored.archives.first,
    );

    final opened = await _open(stored.archives, wanted);
    final changed =
        !identical(opened.library, stored.archives) ||
        opened.selectedId != stored.selectedId;
    if (opened.isReady && changed) {
      await _store.save(opened.library, selectedId: opened.selectedId);
    }
    _currentArchive = opened.archive;
    _currentServer = opened.server;
    return opened;
  }

  /// Adds the archive at [location] to the library and opens it, or
  /// explains why it cannot be opened.
  ///
  /// A rejected file leaves the library and the open archive exactly where
  /// they were — trying a second archive and failing should not cost the
  /// first one. Adding a file that is already in the library re-opens that
  /// entry rather than making a second one, so a download that is started
  /// twice does not show up twice.
  Future<KnowledgeProblem?> useArchive({
    required String location,
    required String label,

    /// The file name it came down under from the Kiwix library, when it
    /// did; see [StoredArchive.fileName].
    String? fileName,
  }) async {
    final current = state.value ?? const KnowledgeState();

    final existing = _entryAt(current.library, location);
    // The same download again under another handle (#295). On a Mac every
    // remembered file gets a fresh bookmark, so the location alone never
    // matched: downloading an archive a second time added a second entry,
    // with an id of its own and an empty index. The Kiwix file name says
    // which build it is wherever it sits.
    final sameFile = existing != null || fileName == null
        ? null
        : current.library
              .where((archive) => archive.fileName == fileName)
              .firstOrNull;
    // The open archive, chosen again where it is and unchanged: the same
    // file picked once more, or a backup that found an identical copy
    // already there. Opening it anew only closed the reader a running
    // index build held, and the build then went on against it (#407).
    final open = current.archive;
    if (existing != null &&
        existing.id == current.selectedId &&
        current.isReady &&
        open != null &&
        await _isStill(open, location) &&
        identical(state.value?.archive, open)) {
      return null;
    }

    final entry =
        existing ??
        sameFile?.relocated(location) ??
        StoredArchive(
          id: ZimStore.newId(),
          location: location,
          label: label,
          fileName: fileName,
        );

    final library = existing != null
        ? current.library
        : sameFile != null
        ? [
            for (final archive in current.library)
              archive.id == sameFile.id ? entry : archive,
          ]
        : [...current.library, entry];

    return _switchTo(library, entry);
  }

  /// Keeps with the archive at [location] whether it matched the checksum
  /// Kiwix states for it, or had none to match (#520).
  Future<void> noteChecksum(String location, {required bool matched}) async {
    final current = state.value;
    if (current == null) return;
    final entry = _entryAt(current.library, location);
    if (entry == null || entry.matchedChecksum == matched) return;

    final library = [
      for (final archive in current.library)
        archive.id == entry.id
            ? archive.copyWith(matchedChecksum: matched)
            : archive,
    ];
    await _store.save(library, selectedId: current.selectedId);
    state = AsyncData(
      KnowledgeState(
        library: library,
        selectedId: current.selectedId,
        archive: current.archive,
        server: current.server,
        title: current.title,
        problem: current.problem,
      ),
    );
  }

  /// Opens an archive that is already in the library, because somebody
  /// chose it: the drive it is on is connected for that (#523).
  Future<KnowledgeProblem?> select(String id) async {
    final current = state.value ?? const KnowledgeState();
    if (id == current.selectedId && current.isReady) return null;

    for (final entry in current.library) {
      if (entry.id != id) continue;
      if (!isNativeStorageHandle(entry.location)) {
        return _switchTo(current.library, entry);
      }
      await connectStorage(entry.location);
      if (!ref.mounted) return null;
      // Connecting may take a while; the library may have changed.
      final now = state.value ?? const KnowledgeState();
      if (!now.library.any((archive) => archive.id == id)) return null;
      return _switchTo(now.library, entry);
    }
    return null;
  }

  /// Closes the open archive if it is the file at [path], so that a fresh
  /// download can take its place (#408).
  ///
  /// Windows does not rename onto a file that is open, so downloading the
  /// open archive again failed on the last step, every time. Matched by
  /// [fileName] as well, because on a Mac the open entry is a bookmark
  /// that names no path. It stays selected; taking the new file up opens
  /// it again, and until then the library offers it as one that is not
  /// open.
  Future<void> release({required String path, String? fileName}) async {
    final current = state.value;
    final open = current?.selected;
    if (current == null || open == null || !current.isReady) return;
    final same =
        open.location == path ||
        (fileName != null && open.fileName == fileName);
    if (!same) return;

    final server = _currentServer;
    final archive = _currentArchive;
    _currentServer = null;
    _currentArchive = null;
    state = AsyncData(
      KnowledgeState(library: current.library, selectedId: current.selectedId),
    );
    await server?.close();
    await archive?.close();
  }

  /// Whether the file at [location] is still [open]: the same header and
  /// the same checksum at its end. Anything that cannot be read says no.
  static Future<bool> _isStill(ZimArchive open, String location) async {
    try {
      final source = await openMapArchive(location);
      try {
        final header = ZimHeader.parse(
          await source.read(0, ZimHeader.byteLength),
        );
        if (header != open.header) return false;
        final now = await source.read(header.checksumPosition, 16);
        return now.length == 16 && listEquals(now, await open.checksum());
      } finally {
        await source.close();
      }
    } on Object {
      return false;
    }
  }

  /// The entry pointing at [location], or null.
  static StoredArchive? _entryAt(
    List<StoredArchive> library,
    String location,
  ) {
    for (final archive in library) {
      if (archive.location == location) return archive;
    }
    return null;
  }

  /// Takes an archive out of the library. The file itself is left alone —
  /// the app never owned it.
  ///
  /// Its full-text index is dropped, because nothing would ever reach it
  /// again and it is the largest thing the app writes -- once the library
  /// has moved off it, so that nothing reads it any more (#408).
  Future<void> remove(String id) async {
    final current = state.value ?? const KnowledgeState();
    final library = [
      for (final archive in current.library)
        if (archive.id != id) archive,
    ];
    if (library.length == current.library.length) return;

    try {
      await _removeFrom(current, library, id);
    } finally {
      unawaited(_discardIndexFor(id));
    }
  }

  Future<void> _removeFrom(
    KnowledgeState current,
    List<StoredArchive> library,
    String id,
  ) async {
    if (library.isEmpty) {
      await _store.save(const [], selectedId: null);
      _closeCurrent();
      state = const AsyncData(KnowledgeState());
      return;
    }

    // Removing the open one moves to whatever is left; removing another
    // leaves the open one alone.
    if (id != current.selectedId) {
      await _store.save(library, selectedId: current.selectedId);
      state = AsyncData(
        KnowledgeState(
          library: library,
          selectedId: current.selectedId,
          archive: current.archive,
          server: current.server,
          title: current.title,
          problem: current.problem,
        ),
      );
      return;
    }

    final problem = await _switchTo(library, library.first);
    if (problem == null) return;
    // What is left would not open -- an unplugged disk, say. The entry just
    // removed must not stay open and selected behind the list that no
    // longer holds it, with its index deleted underneath it (#295): nothing
    // is open now, and the problem is still said.
    await _store.save(library, selectedId: null);
    _closeCurrent();
    state = AsyncData(KnowledgeState(library: library, problem: problem));
  }

  /// Removes every archive from the library.
  Future<void> forget() async {
    final gone = state.value?.library ?? const <StoredArchive>[];
    await _store.save(const [], selectedId: null);
    _closeCurrent();
    state = const AsyncData(KnowledgeState());
    for (final archive in gone) {
      unawaited(_discardIndexFor(archive.id));
    }
  }

  /// Opens [entry], and only on success writes the library and swaps the
  /// open archive for it.
  Future<KnowledgeProblem?> _switchTo(
    List<StoredArchive> library,
    StoredArchive entry,
  ) async {
    final before = state.value ?? const KnowledgeState();
    final known = before.library.any((archive) => archive.id == entry.id);

    final opened = await _open(library, entry);
    if (opened.problem != null) {
      // A file being added for the first time is simply refused. One that
      // was already in the library stays in it — an unplugged disk comes
      // back, and the alternative is making the user find the file again —
      // but the archive that is open stays open, and the problem is
      // reported so the screen can say what happened.
      if (!known) return opened.problem;

      await _store.save(library, selectedId: before.selectedId);
      state = AsyncData(
        KnowledgeState(
          library: library,
          selectedId: before.selectedId,
          archive: before.archive,
          server: before.server,
          title: before.title,
          problem: opened.problem,
        ),
      );
      return opened.problem;
    }

    await _store.save(opened.library, selectedId: entry.id);

    final previousArchive = _currentArchive;
    final previousServer = _currentServer;
    _currentArchive = opened.archive;
    _currentServer = opened.server;
    state = AsyncData(opened);

    if (previousServer != null) unawaited(previousServer.close());
    if (previousArchive != null) unawaited(previousArchive.close());
    return null;
  }

  /// What [KnowledgeIndexDatabase.deleteFor] left behind, at start (#408).
  Future<void> _deleteOrphanedIndexes(Set<String> Function() ids) async {
    try {
      // An unreadable library reads as an empty one, which would make
      // every index an orphan.
      if (!await _store.libraryIsReadable()) return;
      await KnowledgeIndexDatabase.deleteAllBut(ids);
    } on Object {
      // No database folder to be had, or one that cannot be listed. The
      // next start tries again.
    }
  }

  Future<void> _discardIndexFor(String id) async {
    try {
      await KnowledgeIndexDatabase.deleteFor(id);
    } on Object {
      // An index that cannot be deleted is one nothing reaches anyway.
      // This runs unawaited, so an error escaping here would surface far
      // from anything the user did.
    }
  }

  void _closeCurrent() {
    final server = _currentServer;
    final archive = _currentArchive;
    _currentServer = null;
    _currentArchive = null;
    if (server != null) unawaited(server.close());
    if (archive != null) unawaited(archive.close());
  }

  /// The archive's own cover, or null where it has none.
  ///
  /// Every openZIM archive carries one under this name, a PNG of a few
  /// kilobytes. Reading it costs decompressing the cluster it sits in,
  /// which is why it is read while the archive is being opened anyway
  /// and then kept.
  static Future<Uint8List?> _cover(ZimArchive archive) async {
    try {
      final entry = await archive.findByUrl('M', 'Illustration_48x48@1');
      if (entry == null) return null;
      final resolved = await archive.resolve(entry);
      if (resolved == null) return null;
      return await archive.readBlob(resolved);
    } on Object {
      // An archive without a readable cover is still a perfectly good
      // archive; this must never be the reason one will not open.
      return null;
    }
  }

  Future<KnowledgeState> _open(
    List<StoredArchive> library,
    StoredArchive entry,
  ) async {
    ZimArchive? archive;
    ZimHttpServer? server;
    try {
      // Same reader as the map archive: a file that is never copied, read
      // in ranges, and on Android reached through the Storage Access
      // Framework rather than as a path.
      archive = await ZimArchive.open(await openMapArchive(entry.location));
      // Held in locals rather than built inline in the state, so that a
      // failure after the server is listening still has something to
      // close it by. A rejected archive used to leave its port bound.
      server = await ZimHttpServer.start(archive);

      final sizeBytes = archive.header.checksumPosition + 16;
      final entryCount = archive.header.entryCount;
      // Stored for this very file, which is what the size and the count
      // stand for: an archive replaced under the same id has neither.
      final same =
          entry.sizeBytes == sizeBytes && entry.entryCount == entryCount;
      final enrichedEntry = same && entry.isDescribed
          ? entry
          : entry.copyWith(
              sizeBytes: sizeBytes,
              entryCount: entryCount,
              // Read here, once, because a library screen shows every
              // archive at the same time and only one of them is ever open.
              // Only what is missing: this ran at every start and unpacked
              // a whole cluster for a cover already stored (#302).
              title:
                  (same ? entry.title : null) ??
                  await archive.metadata('Title'),
              name:
                  (same ? entry.name : null) ?? await archive.metadata('Name'),
              description:
                  (same ? entry.description : null) ??
                  await archive.metadata('Description'),
              cover: (same ? entry.cover : null) ?? await _cover(archive),
            );
      // Bookmarks set before 2.8.0 know this archive only by its id,
      // which no other device shares. Here both are known (#240).
      final name = enrichedEntry.name;
      if (name != null) {
        await const KnowledgeBookmarkStore().adoptArchiveName(entry.id, name);
      }
      final enrichedLibrary = identical(enrichedEntry, entry)
          ? library
          : [
              for (final item in library)
                if (item.id == entry.id) enrichedEntry else item,
            ];

      return KnowledgeState(
        library: enrichedLibrary,
        selectedId: entry.id,
        archive: archive,
        server: server,
        title: enrichedEntry.title,
      );
    } on StorageAwayException {
      return KnowledgeState(
        library: library,
        selectedId: entry.id,
        problem: KnowledgeProblem.away,
      );
    } on Object {
      await server?.close();
      await archive?.close();
      return KnowledgeState(
        library: library,
        selectedId: entry.id,
        problem: KnowledgeProblem.unreadable,
      );
    }
  }
}

/// The full-text index of whichever archive is open, or null when none
/// is.
///
/// One database file per archive, named after its id. Before that they
/// shared one file and switching threw the index away — which was fine
/// while there was one archive and is not fine now that switching is the
/// point.
final knowledgeIndexDatabaseProvider = Provider<KnowledgeIndexDatabase?>((ref) {
  final id = ref.watch(
    knowledgeProvider.select((state) => state.value?.selectedId),
  );
  if (id == null) return null;

  final database = KnowledgeIndexDatabase(id);
  ref.onDispose(database.close);
  return database;
});

final knowledgeProvider =
    AsyncNotifierProvider<KnowledgeController, KnowledgeState>(
      KnowledgeController.new,
    );

/// Whether a usable index exists, and how far it got.
enum KnowledgeIndexStatus {
  /// No index, or one built from a different archive.
  none,

  /// Being built right now.
  running,

  /// Stopped part-way. It answers about what it has, which beats
  /// answering nothing until the rest is done.
  partial,

  ready,
}

class KnowledgeIndexState {
  const KnowledgeIndexState({
    this.status = KnowledgeIndexStatus.none,
    this.progress,
    this.articleCount,
    this.storageBytes = 0,
    this.ranked = true,
  });

  KnowledgeIndexState copyWith({
    KnowledgeIndexStatus? status,
    IndexProgress? progress,
    int? articleCount,
    int? storageBytes,
    bool? ranked,
  }) {
    return KnowledgeIndexState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      articleCount: articleCount ?? this.articleCount,
      storageBytes: storageBytes ?? this.storageBytes,
      ranked: ranked ?? this.ranked,
    );
  }

  final KnowledgeIndexStatus status;

  /// Set while [KnowledgeIndexStatus.running].
  final IndexProgress? progress;

  /// Articles the archive holds, once counted.
  final int? articleCount;

  /// Disk use including SQLite's write-ahead log, if one exists.
  final int storageBytes;

  /// False for an index in the layout that cannot rank (#391). It still
  /// answers, in the archive's order, and the panel offers to rebuild it.
  final bool ranked;

  bool get isUsable =>
      status == KnowledgeIndexStatus.ready ||
      status == KnowledgeIndexStatus.partial;
}

class KnowledgeIndexController extends AsyncNotifier<KnowledgeIndexState> {
  bool _cancelled = false;

  @override
  Future<KnowledgeIndexState> build() async {
    final knowledge = ref.watch(knowledgeProvider).value;
    final fingerprint = knowledge?.fingerprint;
    final archiveId = knowledge?.selectedId;
    if (fingerprint == null || archiveId == null) {
      return const KnowledgeIndexState();
    }

    final index = ref.watch(knowledgeIndexDatabaseProvider);
    if (index == null || await index.indexedArchive() != fingerprint) {
      return const KnowledgeIndexState();
    }

    return _stored(index, archiveId);
  }

  /// What the index on disk says about itself.
  ///
  /// A partial one says how far it got. The screen reads that as "stopped
  /// at x of y", and without it said 0 of y every time (#286).
  Future<KnowledgeIndexState> _stored(
    KnowledgeIndexDatabase index,
    String archiveId,
  ) async {
    final complete = await index.isComplete();
    final total = await index.total();
    return KnowledgeIndexState(
      status: complete
          ? KnowledgeIndexStatus.ready
          : KnowledgeIndexStatus.partial,
      progress: complete
          ? null
          : IndexProgress(
              phase: IndexPhase.indexing,
              done: await index.progress(),
              total: total,
            ),
      articleCount: total,
      storageBytes: await index.storageBytes(archiveId),
      ranked: await index.ranksResults(),
    );
  }

  /// Counts the articles without indexing them, so the screen can say what
  /// it is about to ask for.
  Future<int?> countArticles() async {
    final archive = ref.read(knowledgeProvider).value?.archive;
    if (archive == null) return null;

    final indexer = _indexerFor(archive);
    if (indexer == null) return null;

    final plan = await indexer.plan();
    state = AsyncData(
      (state.value ?? const KnowledgeIndexState()).copyWith(
        articleCount: plan.articleCount,
      ),
    );
    return plan.articleCount;
  }

  /// Builds the index, reporting progress as it goes.
  ///
  /// The run belongs to the archive that was open when it began. Opening
  /// another one, opening the same one anew or closing it closes the reader
  /// the run holds, and the run stops there (#407): it used to go on
  /// against the closed reader, every read failing, and mark the index
  /// complete. A run that has lost its archive then leaves this state alone,
  /// which by then is the next archive's.
  Future<void> buildIndex() async {
    final knowledge = ref.read(knowledgeProvider).value;
    final archive = knowledge?.archive;
    final fingerprint = knowledge?.fingerprint;
    final archiveId = knowledge?.selectedId;
    if (archive == null || fingerprint == null || archiveId == null) return;

    _cancelled = false;
    final indexer = _indexerFor(archive);
    if (indexer == null) return;
    final index = indexer.index;

    bool ours() => ref.mounted && !archive.isClosed;

    void report(IndexProgress progress) {
      if (!ours()) return;
      final current = state.value;
      state = AsyncData(
        KnowledgeIndexState(
          status: KnowledgeIndexStatus.running,
          progress: progress,
          articleCount: current?.articleCount,
          storageBytes: current?.storageBytes ?? 0,
          ranked: current?.ranked ?? true,
        ),
      );
    }

    final current = state.value;
    state = AsyncData(
      KnowledgeIndexState(
        status: KnowledgeIndexStatus.running,
        articleCount: current?.articleCount,
        storageBytes: current?.storageBytes ?? 0,
        ranked: current?.ranked ?? true,
      ),
    );

    IndexPlan? plan;
    var finished = false;
    try {
      plan = await indexer.plan(
        onProgress: report,
        cancelled: () => _cancelled,
      );
      finished = await indexer.run(
        plan,
        fingerprint: fingerprint,
        onProgress: report,
        cancelled: () => _cancelled,
      );
    } on Object catch (error, stack) {
      // A read or a write that failed as the archive was closed, or as its
      // index went with it. Anything else ends the run like a stop, and the
      // panel shows what is on disk; the protocol keeps the reason.
      if (!ours()) return;
      ErrorLog.instance.record(error, stack, context: 'Volltextindex');
    }

    if (!ours()) return;
    // Read back rather than assumed: a run stopped during the scan never
    // touched the index, which is then as it was -- partial, or not there
    // at all for an archive that was never begun.
    final KnowledgeIndexState stored;
    try {
      stored = await index.indexedArchive() == fingerprint
          ? await _stored(index, archiveId)
          : const KnowledgeIndexState();
    } on Object catch (error, stack) {
      // The index would not even say how far it got: a full disk, or the
      // disk it is on gone (#340). The run is over all the same, and left
      // "running" the panel waited for ever and its stop did nothing. It
      // stands as stopped where it was last seen, to be taken up again.
      if (!ours()) return;
      ErrorLog.instance.record(error, stack, context: 'Volltextindex');
      final last = state.value;
      state = AsyncData(
        KnowledgeIndexState(
          status: KnowledgeIndexStatus.partial,
          progress: last?.progress,
          articleCount: last?.articleCount,
          storageBytes: last?.storageBytes ?? 0,
          ranked: last?.ranked ?? true,
        ),
      );
      return;
    }
    if (!ours()) return;
    state = AsyncData(
      finished && plan != null
          ? stored.copyWith(articleCount: plan.articleCount)
          : stored,
    );
  }

  /// Stops after the current batch. What is already indexed stays.
  void cancel() => _cancelled = true;

  Future<void> discard() async {
    _cancelled = true;
    await ref.read(knowledgeIndexDatabaseProvider)?.discard();
    if (!ref.mounted) return;
    state = const AsyncData(KnowledgeIndexState());
  }

  /// Builds an index in an outdated layout afresh, in the current one.
  Future<void> rebuild() async {
    await discard();
    if (!ref.mounted) return;
    await buildIndex();
  }

  /// Null when no archive is open, which is also when there is nothing to
  /// index.
  KnowledgeIndexer? _indexerFor(ZimArchive archive) {
    final index = ref.read(knowledgeIndexDatabaseProvider);
    if (index == null) return null;
    return KnowledgeIndexer(archive: archive, index: index);
  }
}

final knowledgeIndexProvider =
    AsyncNotifierProvider<KnowledgeIndexController, KnowledgeIndexState>(
      KnowledgeIndexController.new,
    );

/// Articles whose text matches [query], from the index the app builds
/// itself.
///
/// Kiwix archives carry an index of their own, but it is a Xapian
/// database, and Xapian's GPL does not go with this app's licence; since
/// 2.5.8 the app reads none of it (#186). Its own index stems German,
/// English, Spanish and French instead.
final knowledgeFullTextProvider = FutureProvider.autoDispose
    .family<List<ZimEntry>, String>((ref, query) async {
      final archive = ref.watch(knowledgeProvider).value?.archive;
      if (archive == null || query.trim().isEmpty) return const [];

      final indexState = ref.watch(knowledgeIndexProvider).value;
      if (!(indexState?.isUsable ?? false)) return const [];

      final index = ref.watch(knowledgeIndexDatabaseProvider);
      if (index == null) return const [];

      final asked = query.trim();
      final hits = [
        for (final entryIndex in await index.search(asked))
          await archive.entryAt(entryIndex),
      ];
      return titleMatchesFirst(
        hits,
        asked,
        titleOf: (entry) => entry.title,
        stem: stemmerNamed(await index.stemmerName()),
      );
    });

/// Titles matching [query], or an empty list while nothing is configured.
final knowledgeSearchProvider = FutureProvider.autoDispose
    .family<List<ZimEntry>, String>((ref, query) async {
      final archive = ref.watch(knowledgeProvider).value?.archive;
      if (archive == null || query.trim().isEmpty) return const [];

      return archive.searchTitles(query.trim());
    });
