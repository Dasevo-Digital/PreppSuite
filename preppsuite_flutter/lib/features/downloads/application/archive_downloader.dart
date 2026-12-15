import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/platform_storage.dart';
import '../../../core/http_client.dart';

/// How far a download has got.
class DownloadProgress {
  const DownloadProgress({
    required this.received,
    required this.total,
    this.resuming = false,
  });

  /// Bytes on disk, including anything a resumed download found there.
  final int received;

  /// The whole file's size, as the server states it — or the catalogue's
  /// estimate until the server has answered. Null is not an error: a
  /// mirror behind a redirect sometimes gives no length at all.
  final int? total;

  /// Whether the transfer has stopped and is waiting to be picked up
  /// again.
  ///
  /// Said out loud because the wait is up to a minute, and a progress bar
  /// that simply stops moving for a minute reads as a hung app rather
  /// than as a mirror having a bad moment.
  final bool resuming;

  double? get fraction {
    final size = total;
    if (size == null || size <= 0) return null;
    return (received / size).clamp(0.0, 1.0);
  }
}

/// A download that stopped without finishing.
class DownloadException implements Exception {
  const DownloadException(this.message, {this.retryable = false});

  final String message;

  /// Whether trying again from where it stopped could work.
  ///
  /// A dropped connection can; "the server answered 404" cannot, and
  /// retrying it would only hammer a mirror that has already given its
  /// answer.
  final bool retryable;

  @override
  String toString() => 'DownloadException: $message';
}

/// Streams a large archive to a file, resuming where a previous attempt
/// stopped.
///
/// Written for files that are measured in gigabytes and take hours: the
/// bytes go straight to disk and are never held in memory, and a partial
/// download survives the app being closed — on a phone that is not an edge
/// case but the normal course of events.
class ArchiveDownloader {
  ArchiveDownloader({
    http.Client? httpClient,
    Duration? reportEvery,
    List<Duration>? retryDelays,
    Future<void> Function(String path)? markExcludedFromBackup,
  }) : _providedClient = httpClient,
       _reportEvery = reportEvery ?? const Duration(milliseconds: 250),
       _retryDelays = retryDelays ?? defaultRetryDelays,
       _excludeFromBackup = markExcludedFromBackup ?? excludeFromBackup;

  final http.Client? _providedClient;

  /// [excludeFromBackup] outside a test.
  final Future<void> Function(String path) _excludeFromBackup;

  /// How long to wait before each retry, and — by its length — how many
  /// times in a row to bother.
  ///
  /// Rising, because a mirror that just dropped the connection is often
  /// busy rather than broken, and asking again immediately is what made
  /// it drop. Six is enough to ride out a lost minute without turning a
  /// mirror that is genuinely gone into a quarter of an hour of waiting.
  final List<Duration> _retryDelays;

  static const defaultRetryDelays = [
    Duration(seconds: 1),
    Duration(seconds: 3),
    Duration(seconds: 8),
    Duration(seconds: 20),
    Duration(seconds: 45),
    Duration(seconds: 60),
  ];

  /// Progress is reported on a timer rather than per chunk: a fast
  /// connection delivers thousands of chunks a second, and rebuilding the
  /// UI for each one costs more than the download does.
  final Duration _reportEvery;

  /// The half-finished file sits beside the target under this suffix, so
  /// nothing ever points a reader at an archive that is still growing.
  static const partialSuffix = '.part';

  /// Beside the partial file: which file it is a part of, as the server
  /// named it when the download began (#372).
  static const identitySuffix = '.part.id';

  /// Fetches [url] into [targetPath], appending to an existing partial
  /// file if there is one.
  ///
  /// [estimatedLength] is only ever shown, never checked. Kiwix's
  /// catalogue rounds its figures up — it offered 6,941,696 bytes for a
  /// file of 6,940,898 — so treating it as the size would reject every
  /// download it describes. What the file has to match is the length the
  /// server itself states.
  ///
  /// The stream ends when the file is complete and in place. Cancelling
  /// the subscription stops the transfer and leaves the partial file for
  /// a later attempt.
  ///
  /// A connection that drops part-way is resumed here rather than
  /// reported. These files take hours — 11 GB from a public mirror is a
  /// normal ask — and over that span a mirror closing the socket is an
  /// ordinary event, not a failure of the download. What used to happen
  /// was that the banner showed the mirror's own words ("Connection
  /// closed while receiving data") and the user had to press download
  /// again, which resumed from the partial file and then usually stopped
  /// somewhere else.
  ///
  /// Every attempt after the first picks up from what is on disk, so no
  /// byte is fetched twice. The budget resets whenever an attempt brings
  /// new bytes in: a download that is making progress may drop as often
  /// as the mirror likes, while one that cannot get a single byte gives
  /// up after [_retryDelays] tries.
  ///
  /// [beforeReplace] runs once the new file is complete and a file of the
  /// same name is still in its place, right before it is replaced (#408).
  /// Windows does not rename onto a file that is open, and an archive
  /// downloaded again is usually the one open in the reader: every attempt
  /// fetched the last byte and then failed on the rename. The caller
  /// closes it there.
  Stream<DownloadProgress> download({
    required Uri url,
    required String targetPath,
    int? estimatedLength,
    Future<void> Function()? beforeReplace,
  }) {
    // Each subscription owns its transport lifetime. Cancel is available
    // while headers or a retry delay are pending, not just at the next yield.
    final client = _providedClient ?? TimeoutClient();
    final abort = Completer<void>();
    StreamSubscription<DownloadProgress>? subscription;
    void stop() {
      if (!abort.isCompleted) abort.complete();
      if (_providedClient == null) client.close();
    }

    late final StreamController<DownloadProgress> controller;
    controller = StreamController<DownloadProgress>(
      onListen: () {
        subscription =
            _download(
              client: client,
              abort: abort,
              url: url,
              targetPath: targetPath,
              estimatedLength: estimatedLength,
              beforeReplace: beforeReplace,
            ).listen(
              controller.add,
              onError: controller.addError,
              onDone: () {
                stop();
                unawaited(controller.close());
              },
            );
      },
      onPause: () => subscription?.pause(),
      onResume: () => subscription?.resume(),
      onCancel: () {
        stop();
        return subscription?.cancel();
      },
    );
    return controller.stream;
  }

  Stream<DownloadProgress> _download({
    required http.Client client,
    required Completer<void> abort,
    required Uri url,
    required String targetPath,
    int? estimatedLength,
    Future<void> Function()? beforeReplace,
  }) async* {
    final partial = File('$targetPath$partialSuffix');
    var failures = 0;
    DownloadProgress? last;

    while (!abort.isCompleted) {
      var before = await partial.exists() ? await partial.length() : 0;

      try {
        // `await for` rather than `yield*`: an error out of a yielded
        // stream goes straight to whoever is listening and never touches
        // the try around it, so with `yield*` the retry below would never
        // run once.
        await for (final progress in _fetch(
          client: client,
          abort: abort.future,
          url: url,
          targetPath: targetPath,
          estimatedLength: estimatedLength,
          beforeReplace: beforeReplace,
        )) {
          last = progress;
          yield progress;
        }
        return;
      } on Object catch (error) {
        if (abort.isCompleted) return;
        if (!_worthRetrying(error)) rethrow;

        final after = await partial.exists() ? await partial.length() : 0;
        // Bytes arrived, so the mirror is working and this was a hiccup.
        if (after > before) failures = 0;
        before = after;

        if (failures >= _retryDelays.length) rethrow;

        yield DownloadProgress(
          received: after,
          total: last?.total,
          resuming: true,
        );
        final ready = Completer<void>();
        final timer = Timer(_retryDelays[failures], ready.complete);
        try {
          await Future.any<void>([ready.future, abort.future]);
        } finally {
          timer.cancel();
        }
        failures++;
      }
    }
  }

  /// Whether [error] is the kind a second attempt can get past.
  ///
  /// Everything the network does to a long transfer is; everything a
  /// server says on purpose is not. Asking a mirror six more times for
  /// something it has already answered 404 to is rude and pointless.
  static bool _worthRetrying(Object error) {
    if (error is DownloadException) return error.retryable;
    return error is http.ClientException ||
        error is SocketException ||
        error is HandshakeException ||
        error is TimeoutException;
  }

  /// One attempt, from wherever the partial file currently ends.
  Stream<DownloadProgress> _fetch({
    required http.Client client,
    required Future<void> abort,
    required Uri url,
    required String targetPath,
    int? estimatedLength,
    Future<void> Function()? beforeReplace,
  }) async* {
    final target = File(targetPath);
    final partial = File('$targetPath$partialSuffix');

    await target.parent.create(recursive: true);

    var received = await partial.exists() ? await partial.length() : 0;
    final identityFile = File('$targetPath$identitySuffix');
    final known = received > 0 ? await _PartIdentity.read(identityFile) : null;

    final attemptAbort = Completer<void>();
    unawaited(
      abort.then((_) {
        if (!attemptAbort.isCompleted) attemptAbort.complete();
      }),
    );
    final request = http.AbortableRequest(
      'GET',
      url,
      abortTrigger: attemptAbort.future,
    );
    if (received > 0) request.headers['range'] = 'bytes=$received-';

    http.StreamedResponse? response;
    var bodyListened = false;
    try {
      response = await client.send(request);

      var append = true;

      /// What the server says the whole file is. Null means it did not say.
      int? stated;

      final answered = _PartIdentity.of(response.headers);
      switch (response.statusCode) {
        case 206:
          // The rest of the same file, from where the partial one ends, or
          // nothing. The range used to be appended as it came: when the
          // file behind the address had been replaced since the download
          // began, the end of the new one went onto the start of the old,
          // and with the new length the mix counted as finished (#372).
          final range = response.headers['content-range'];
          if (_startFromContentRange(range) != received ||
              (known != null && !known.matches(answered))) {
            await _startOver(partial, identityFile);
            throw const DownloadException(
              'the file changed since the download began',
              retryable: true,
            );
          }
          stated = _totalFromContentRange(range);
        case 200:
          // The server ignored the range and is sending the whole file
          // again. Starting over is the only correct reading of that.
          append = false;
          received = 0;
          stated = response.contentLength;
          await answered.write(identityFile);
        case 416:
          // "Range not satisfiable": the partial file is at least as long
          // as the whole one. Servers state the real length here as
          // `bytes */N`, which is the only way to tell a finished download
          // from a corrupted one.
          final whole = _totalFromContentRange(
            response.headers['content-range'],
          );
          if (whole != null &&
              await partial.length() == whole &&
              (known == null || known.matches(answered))) {
            await _moveInto(partial, targetPath, beforeReplace);
            await _forget(identityFile);
            // This attempt wrote nothing and marked nothing; a partial file
            // from before #408 may never have been marked either.
            await _excludeFromBackup(targetPath);
            yield DownloadProgress(received: whole, total: whole);
            return;
          }
          await _startOver(partial, identityFile);
          throw const DownloadException('the partial file does not match');
        default:
          throw DownloadException('the server answered ${response.statusCode}');
      }

      final total = stated ?? estimatedLength;

      // Marked before a byte is written, so an interrupted download is not
      // backed up either — those are the large ones that sit around
      // longest. Created first: the mark is set on a file, and on the first
      // attempt there was none yet, so iOS answered no without a word and
      // the partial file went into the iCloud backup (#408).
      if (!await partial.exists()) await partial.create();
      await _excludeFromBackup(partial.path);

      // A [RandomAccessFile] and each chunk awaited, not an [IOSink]
      // (#340). A sink whose write fails outside a `flush` -- a full disk,
      // a USB disk pulled out -- only fails its `done`, and the next
      // `flush` waited for ever: the banner hung, `cancel` never returned,
      // and the next download counted as already running until a restart.
      // Awaiting each write also keeps a fast link from filling memory
      // while a slow disk catches up, which the flushes were for.
      final file = await partial.open(
        mode: append ? FileMode.append : FileMode.write,
      );

      var reported = DateTime.now();
      try {
        yield DownloadProgress(received: received, total: total);

        bodyListened = true;
        await for (final chunk in response.stream) {
          await file.writeFrom(chunk);
          received += chunk.length;

          final now = DateTime.now();
          if (now.difference(reported) >= _reportEvery) {
            reported = now;
            yield DownloadProgress(received: received, total: total);
          }
        }
      } finally {
        await file.close();
      }

      final onDisk = await partial.length();
      if (stated != null && onDisk != stated) {
        // Handing over a truncated archive would look like a corrupt file
        // rather than an interrupted download, so it stays a partial file
        // and the next attempt resumes it.
        throw DownloadException(
          'got $onDisk bytes of an expected $stated',
          // The usual cause is the connection being dropped mid-transfer,
          // which on an 11 GB file over a public mirror is an ordinary
          // event rather than a failure of the download.
          retryable: true,
        );
      }

      await _moveInto(partial, targetPath, beforeReplace);
      await _forget(identityFile);
      // Again under the final name. The flag is an extended attribute and
      // survives a rename on the same volume, but this is the state that
      // has to be right, and it costs one call.
      await _excludeFromBackup(targetPath);
      yield DownloadProgress(received: onDisk, total: onDisk);
    } finally {
      // Status rejection and the 416 shortcut never enter the body loop.
      // Listen before aborting so IOClient can cancel the native response;
      // never drain an arbitrary error page to completion.
      if (response != null && !bodyListened) {
        final abandoned = response.stream.listen(
          (_) {},
          onError: (Object _) {},
        );
        if (!attemptAbort.isCompleted) attemptAbort.complete();
        await abandoned.cancel();
      } else if (!attemptAbort.isCompleted) {
        attemptAbort.complete();
      }
    }
  }

  /// Gives the finished [partial] its final name, letting the caller
  /// release a file of that name first.
  static Future<void> _moveInto(
    File partial,
    String targetPath,
    Future<void> Function()? beforeReplace,
  ) async {
    if (beforeReplace != null && await File(targetPath).exists()) {
      await beforeReplace();
    }
    await partial.rename(targetPath);
  }

  /// `bytes 200-1023/1024` — the 200.
  static int? _startFromContentRange(String? header) {
    if (header == null) return null;
    final match = RegExp(r'bytes\s+(\d+)-').firstMatch(header);
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  static Future<void> _startOver(File partial, File identity) async {
    if (await partial.exists()) await partial.delete();
    await _forget(identity);
  }

  static Future<void> _forget(File identity) async {
    try {
      if (await identity.exists()) await identity.delete();
    } on FileSystemException {
      // A note that stays behind is compared, never trusted blindly.
    }
  }

  /// `bytes 200-1023/1024` — the part after the slash.
  static int? _totalFromContentRange(String? header) {
    if (header == null) return null;
    final slash = header.lastIndexOf('/');
    if (slash < 0) return null;
    return int.tryParse(header.substring(slash + 1).trim());
  }
}

/// Which file a partial download is part of: what the server said about
/// the file when the download began (#372).
///
/// Compared rather than sent as `If-Range`. Kiwix hands each request to
/// one of several mirrors, which name the same file with different ETags;
/// `If-Range` would answer every resumed attempt with the whole file
/// again, and an archive of ten gigabytes would never get past its first
/// dropped connection. The date of the file is the same on every mirror
/// and changes when the file does, so it is what counts where a server
/// gives one; a strong ETag only where there is no date.
class _PartIdentity {
  const _PartIdentity({this.lastModified, this.etag});

  factory _PartIdentity.of(Map<String, String> headers) {
    final etag = headers['etag']?.trim();
    return _PartIdentity(
      lastModified: headers['last-modified']?.trim(),
      // A weak one says "the same meaning", not "the same bytes".
      etag: etag == null || etag.startsWith('W/') ? null : etag,
    );
  }

  final String? lastModified;
  final String? etag;

  bool get isEmpty => lastModified == null && etag == null;

  /// False only where both sides say something and it differs. A server
  /// that names nothing cannot be held to anything.
  bool matches(_PartIdentity other) {
    if (lastModified != null && other.lastModified != null) {
      return lastModified == other.lastModified;
    }
    if (etag != null && other.etag != null) return etag == other.etag;
    return true;
  }

  static Future<_PartIdentity?> read(File file) async {
    try {
      if (!await file.exists()) return null;
      final json = jsonDecode(await file.readAsString());
      if (json is! Map) return null;
      final identity = _PartIdentity(
        lastModified: json['lastModified'] as String?,
        etag: json['etag'] as String?,
      );
      return identity.isEmpty ? null : identity;
    } on Object {
      return null;
    }
  }

  Future<void> write(File file) async {
    try {
      if (isEmpty) {
        if (await file.exists()) await file.delete();
        return;
      }
      await file.writeAsString(
        jsonEncode({'lastModified': ?lastModified, 'etag': ?etag}),
        flush: true,
      );
    } on FileSystemException {
      // Without the note the download still works; it only cannot tell a
      // replaced file on resuming, as before.
    }
  }
}
