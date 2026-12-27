import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform_storage.dart';
import '../../../core/settings_arrival.dart';
import '../../downloads/application/download_folder.dart';
import '../../downloads/application/download_providers.dart';
import 'map_area_download.dart';
import 'map_download_plan.dart';
import 'map_download_session.dart';
import 'map_source_store.dart';
import 'offline_map_providers.dart';
import 'tile_download_limits.dart';
import 'tile_source.dart';

class MapDownloadState {
  const MapDownloadState({
    this.progress,
    this.error,
    this.finishedPath,
    this.shortened,
    this.running = false,
  });

  final MapDownloadProgress? progress;
  final Object? error;

  /// Set once the archive is built and has been taken into use.
  final String? finishedPath;

  /// Set beside [finishedPath] when the provider's byte limit ended the
  /// download early: the level the map goes to, and the one it was planned
  /// for (#503).
  final ({int to, int planned})? shortened;

  final bool running;

  bool get isIdle => !running && error == null && finishedPath == null;
}

/// The unfinished download waiting to be picked up, if there is one.
///
/// A country is over an hour of tiles, so the normal end of a download is
/// the app being closed, not the archive being finished. Asked of the
/// download folder in use, and again when it changes (#246).
final unfinishedDownloadProvider =
    FutureProvider<({MapDownloadSession session, int stored})?>((ref) async {
      const store = MapDownloadSessionStore();
      final folder = await ref.watch(downloadFolderProvider.future);

      final session = await store.read(folder);
      if (session == null) return null;
      return (session: session, stored: await store.storedTileCount(folder));
    });

/// A map's [label] with the level the map really goes to (#503).
///
/// The label is written when a download begins, before that is known, and
/// ends with the deepest level planned: "Köln (14)", "Eigener Ausschnitt,
/// Stufe 14".
String labelWithLevel(String label, {required int planned, required int to}) {
  final number = RegExp('(?<![0-9])$planned(?![0-9])');
  final last = number.allMatches(label).lastOrNull;
  return last == null ? label : label.replaceRange(last.start, last.end, '$to');
}

/// Builds an offline map for a chosen area.
class MapDownloadController extends Notifier<MapDownloadState> {
  StreamSubscription<MapDownloadProgress>? _subscription;

  @override
  MapDownloadState build() {
    ref.onDispose(() => _subscription?.cancel());
    return const MapDownloadState();
  }

  /// Begins a new download, discarding anything half-finished.
  Future<void> start({
    required MapDownloadPlan plan,
    required String label,
  }) async {
    if (state.running) return;

    final folder = await _folderForRun();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(RegExp(r'[:.]'), '-')
        .substring(0, 16);

    await _run(
      session: MapDownloadSession(
        plan: plan,
        targetPath:
            '${folder.path}${Platform.pathSeparator}'
            'preppsuite-map-z${plan.maxZoom}-$stamp.pmtiles',
        label: label,
        startedAt: DateTime.now(),
      ),
      folder: folder,
      resume: false,
    );
  }

  /// Picks up the download a previous run left behind.
  Future<void> resumeSession(MapDownloadSession session) async {
    if (state.running) return;
    await _run(
      session: session,
      folder: await _folderForRun(),
      resume: true,
    );
  }

  /// Throws the half-finished download away.
  Future<void> discard() async {
    if (state.running) return;
    final folder = await const DownloadFolder().current();
    await const MapDownloadSessionStore().clear(folder);
    ref.invalidate(unfinishedDownloadProvider);
    state = const MapDownloadState();
  }

  /// The folder for a run somebody has just started. Running from here on:
  /// connecting the drive it is on can take a while (#523), and a second
  /// tap must not begin a second run.
  Future<Directory> _folderForRun() async {
    state = const MapDownloadState(running: true);
    try {
      return await const DownloadFolder().current(connect: true);
    } on Object {
      state = const MapDownloadState();
      rethrow;
    }
  }

  Future<void> _run({
    required MapDownloadSession session,
    required Directory folder,
    required bool resume,
  }) async {
    state = const MapDownloadState(running: true);

    final plan = session.plan;
    final target = session.targetPath;
    final VectorTileSource source;
    final userAgent = await installedMapDownloadUserAgent();

    try {
      const store = MapSourceStore();
      source = await TileSourceClient(userAgent: userAgent).load(
        await store.provider(),
        apiKey: await store.apiKey(),
      );

      // Written before the first tile, so a download interrupted at any
      // point after this can be found again.
      await const MapDownloadSessionStore().write(folder, session);
      ref.invalidate(unfinishedDownloadProvider);
    } on Object catch (error) {
      state = MapDownloadState(error: error);
      return;
    }

    _subscription = MapAreaDownloader(userAgent: userAgent)
        .download(
          plan: plan,
          source: source,
          targetPath: target,
          workingDirectory: folder,
          resume: resume,
        )
        .listen(
          (progress) => state = MapDownloadState(
            progress: progress,
            running: true,
          ),
          onError: (Object error) async {
            state = MapDownloadState(error: error);
            // Past the provider's byte limit the downloader has thrown
            // the tiles away (#427); the session would offer to resume
            // nothing.
            if (error is MapDownloadOverLimit &&
                error.limit == MapDownloadLimit.bytes) {
              await const MapDownloadSessionStore().clear(folder);
              ref.invalidate(unfinishedDownloadProvider);
            }
          },
          onDone: () async {
            if (state.error != null) return;

            // The archive exists, so nothing is left to resume.
            await const MapDownloadSessionStore().clear(folder);
            ref.invalidate(unfinishedDownloadProvider);

            var path = target;
            var label = session.label;
            ({int to, int planned})? shortened;
            if (state.progress?.shortenedTo case final to?) {
              shortened = (to: to, planned: plan.maxZoom);
              label = labelWithLevel(label, planned: plan.maxZoom, to: to);
              path = await _renamed(target, planned: plan.maxZoom, to: to);
            }

            // Taking it into use is the point of building it; the map
            // switches to the new archive without a further step.
            //
            // What gets remembered is a handle where the platform has
            // them, not the path. The path works for the rest of this
            // run — the download folder's scope is open — and is unusable
            // on the next launch, which is how a finished download turned
            // into one the user had to go and find again by hand.
            final remembered = await rememberStoragePath(
              path,
              label: label,
            );
            await ref
                .read(offlineMapProvider.notifier)
                .useArchive(
                  location: remembered?.value ?? path,
                  label: label,
                );
            state = MapDownloadState(
              progress: state.progress,
              finishedPath: path,
              shortened: shortened,
            );
          },
        );
  }

  /// The archive under a name that says the level it reached. Where it
  /// cannot be renamed it keeps the one it has: the name is for whoever
  /// looks into the folder, the map is not read from it.
  static Future<String> _renamed(
    String path, {
    required int planned,
    required int to,
  }) async {
    final file = File(path);
    final name = path.split(Platform.pathSeparator).last;
    final better = name.replaceFirst('-z$planned-', '-z$to-');
    if (better == name) return path;
    try {
      return (await file.rename(
        '${file.parent.path}${Platform.pathSeparator}$better',
      )).path;
    } on FileSystemException {
      return path;
    }
  }

  /// Stops the transfer. What arrived stays on disk, session and all, so
  /// the next attempt picks it up instead of starting the hour again.
  Future<void> cancel() async {
    await _subscription?.cancel();
    _subscription = null;
    ref.invalidate(unfinishedDownloadProvider);
    state = const MapDownloadState();
  }

  void dismiss() {
    if (state.running) return;
    state = const MapDownloadState();
  }
}

final mapDownloadProvider =
    NotifierProvider<MapDownloadController, MapDownloadState>(
      MapDownloadController.new,
    );

/// The provider new downloads use, and its key.
final mapSourceProvider = FutureProvider((ref) async {
  // The provider can arrive with a household or a backup (#237).
  ref.watch(settingsArrivalProvider);
  const store = MapSourceStore();
  return (provider: await store.provider(), apiKey: await store.apiKey());
});
