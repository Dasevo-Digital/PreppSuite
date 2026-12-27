import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import 'archive_downloader.dart';
import 'download_folder.dart';
import 'download_rate.dart';

/// One archive to fetch.
class ArchiveDownloadRequest {
  const ArchiveDownloadRequest({
    required this.url,
    required this.fileName,
    required this.label,
    this.estimatedLength,
    this.sha256Url,
    this.replace = false,
  });

  /// Fetch it even when a file of that name is already in the folder,
  /// and put the fresh one in its place once it is complete.
  ///
  /// For "download again, because the file is damaged" (#295). A file
  /// already here used to be taken up without a byte being fetched, so the
  /// damaged copy was simply opened once more.
  final bool replace;

  final Uri url;

  /// What the file is called on disk.
  ///
  /// Comes from a catalogue somebody else serves, so it is untrusted:
  /// [start] refuses anything that is not a plain name inside the folder.
  final String fileName;

  /// Whether [fileName] is a plain name that stays inside the folder.
  bool get hasSafeFileName =>
      fileName.isNotEmpty &&
      // Both separators on every platform: a name is checked where it
      // arrives, not where it was meant for.
      fileName == p.posix.basename(fileName) &&
      fileName == p.windows.basename(fileName) &&
      fileName != '.' &&
      fileName != '..';

  /// What to call it in the interface, and what the feature stores as the
  /// archive's label once it is taken into use.
  final String label;

  /// Roughly how big, for the confirmation dialog and the progress bar.
  /// Catalogues round this up, so nothing is ever checked against it.
  final int? estimatedLength;

  /// Where the file's publisher states its checksum, if it does; see
  /// [ArchiveDownloader.download].
  final Uri? sha256Url;
}

/// The one download in flight, if any.
///
/// One at a time on purpose: these files are measured in gigabytes, and
/// two of them at once means two that finish late instead of one that
/// finishes.
class ArchiveDownloadState {
  const ArchiveDownloadState({
    this.request,
    this.progress,
    this.rate,
    this.error,
    this.finishedPath,
    this.takeUpProblem,
  });

  final ArchiveDownloadRequest? request;
  final DownloadProgress? progress;

  /// How fast it is going and how much longer it has, once there is
  /// enough of a sample to say. Null for the first two seconds, and for
  /// a download the server stated no length for.
  final DownloadRate? rate;

  final Object? error;

  /// Set once the file is whole and in place.
  final String? finishedPath;

  /// Why the finished file could not be taken into use, in words the
  /// user can read — or null when it was.
  ///
  /// A download that arrives and is then refused used to say nothing at
  /// all: the banner reported success and the feature went on showing
  /// no archive. Whatever hands the file over decides the wording, since
  /// only it knows what the file was supposed to be.
  final String? takeUpProblem;

  bool get isRunning =>
      request != null && finishedPath == null && error == null;
}

class ArchiveDownloadController extends Notifier<ArchiveDownloadState> {
  StreamSubscription<DownloadProgress>? _subscription;

  /// When this run started and what was already on disk then.
  ///
  /// Both, because a resumed download begins with gigabytes in place:
  /// measuring from zero would report a speed this connection has never
  /// managed, and a remaining time to match.
  DateTime? _startedAt;
  int? _startedFrom;

  Future<void> Function()? _again;

  @override
  ArchiveDownloadState build() {
    ref.onDispose(() => _subscription?.cancel());
    return const ArchiveDownloadState();
  }

  /// Fetches [request] and hands the finished file to [onFinished],
  /// which returns null if it took the file into use and otherwise a
  /// sentence saying why it could not.
  ///
  /// The callback rather than a direct call into a feature's controller:
  /// a map and an encyclopedia are downloaded the same way and stored in
  /// different places, and this has no business knowing which.
  ///
  /// It is handed this notifier's own [Ref] and must use that one. A
  /// download of tens of gigabytes outlives by hours the screen it was
  /// started from, and a callback that closed over that screen's
  /// `WidgetRef` threw the moment it was called — after the file had
  /// arrived. Nothing caught it, so the banner announced a finished
  /// download and the archive was never taken into use. That is how a
  /// download folder came to hold nine archives and the library none.
  ///
  /// [onReplacing] is called with the same [Ref] when the finished file is
  /// about to take the place of one of the same name -- a download asked
  /// for again -- so that whatever has that file open can let go of it
  /// (#408).
  Future<void> start(
    ArchiveDownloadRequest request, {
    required Future<String?> Function(Ref ref, String path, String label)
    onFinished,
    Future<void> Function(Ref ref, String path)? onReplacing,
  }) async {
    if (state.isRunning) return;
    _again = () =>
        start(request, onFinished: onFinished, onReplacing: onReplacing);

    // `Uri.pathSegments` decodes `%2F`, so a catalogue entry ending in
    // `..%2F..%2Fx` arrives here as `../../x`. Joined onto the folder,
    // that wrote wherever the app may write.
    if (!request.hasSafeFileName) {
      state = ArchiveDownloadState(
        request: request,
        error: const DownloadException('the file name leaves the folder'),
      );
      return;
    }

    state = ArchiveDownloadState(request: request);

    final folder = await const DownloadFolder().current(connect: true);
    final target = '${folder.path}${Platform.pathSeparator}${request.fileName}';

    // A file that is already here is not worth fetching again. It only
    // got its final name after the downloader checked it against the
    // length the server stated, so its presence is the guarantee.
    final existing = File(target);
    if (!request.replace && await existing.exists()) {
      state = ArchiveDownloadState(request: request, finishedPath: target);
      await _takeUp(request, target, onFinished);
      return;
    }

    await _subscription?.cancel();
    _startedAt = null;
    _startedFrom = null;
    _subscription = ArchiveDownloader()
        .download(
          url: request.url,
          targetPath: target,
          estimatedLength: request.estimatedLength,
          sha256Url: request.sha256Url,
          beforeReplace: onReplacing == null
              ? null
              : () => onReplacing(ref, target),
        )
        .listen(
          (progress) {
            final startedAt = _startedAt ??= DateTime.now();
            final startedFrom = _startedFrom ??= progress.received;

            state = ArchiveDownloadState(
              request: request,
              progress: progress,
              rate: downloadRate(
                received: progress.received,
                total: progress.total,
                startedFrom: startedFrom,
                elapsed: DateTime.now().difference(startedAt),
              ),
            );
          },
          onError: (Object error) {
            state = ArchiveDownloadState(request: request, error: error);
          },
          // An error ends this download, and its end must not be heard any
          // more: it comes later than the error, and by then the state can
          // be that of the next one, which it declared finished (#520).
          cancelOnError: true,
          onDone: () async {
            state = ArchiveDownloadState(
              request: request,
              progress: state.progress,
              finishedPath: target,
            );
            await _takeUp(request, target, onFinished);
          },
        );
  }

  /// Hands the finished file over and keeps whatever came back.
  ///
  /// The state is written twice — finished, then finished-and-taken-up —
  /// because opening a fifty-gigabyte archive is not instant and the
  /// banner should say the download is done while that happens.
  Future<void> _takeUp(
    ArchiveDownloadRequest request,
    String target,
    Future<String?> Function(Ref ref, String path, String label) onFinished,
  ) async {
    // Whatever the callback does, this must end in a state that says what
    // happened. An exception escaping here used to leave the banner on
    // its "finished" wording, which is the one thing worse than saying
    // the archive could not be opened: it says the opposite.
    String? problem;
    try {
      problem = await onFinished(ref, target, request.label);
    } on Object catch (error) {
      problem = error.toString();
    }
    // A second download may have been started while this one was being
    // opened; its state is the current one and must not be overwritten.
    if (state.finishedPath != target) return;

    state = ArchiveDownloadState(
      request: request,
      progress: state.progress,
      finishedPath: target,
      takeUpProblem: problem,
    );
  }

  /// Stops the transfer. What has arrived stays on disk and the next
  /// attempt picks it up there.
  Future<void> cancel() async {
    await _subscription?.cancel();
    _subscription = null;
    state = const ArchiveDownloadState();
  }

  /// The download that just failed, once more, as it was asked for.
  Future<void> again() async {
    if (state.error != null) await _again?.call();
  }

  /// Clears a finished or failed download so the banner goes away.
  void dismiss() {
    if (state.isRunning) return;
    state = const ArchiveDownloadState();
  }
}

final archiveDownloadProvider =
    NotifierProvider<ArchiveDownloadController, ArchiveDownloadState>(
      ArchiveDownloadController.new,
    );

/// The folder downloads land in, for the settings screen to show.
final downloadFolderProvider = FutureProvider<Directory>(
  (ref) => const DownloadFolder().current(),
);
