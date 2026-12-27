import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/platform_storage.dart';
import '../../../core/http_client.dart';
import 'growing_file_digest.dart';

/// How far a download has got.
class DownloadProgress {
  const DownloadProgress({
    required this.received,
    required this.total,
    this.resuming = false,
    this.checked,
    this.matchedChecksum,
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

  /// How much of the finished file has been compared with its checksum so
  /// far, while that is still going on; null otherwise. Most of it was done
  /// while the bytes arrived, but what a resumed download found on disk is
  /// read again, and that is minutes for tens of gigabytes.
  final int? checked;

  /// With the last report of a download that asked for a checksum: true
  /// when the file is the one its publisher describes, false when the
  /// publisher named no checksum and nothing could be compared. Null
  /// before that, and where none was asked for.
  final bool? matchedChecksum;

  double? get fraction {
    final size = total;
    if (size == null || size <= 0) return null;
    return ((checked ?? received) / size).clamp(0.0, 1.0);
  }
}

/// The reasons a download ends that are worth their own words.
enum DownloadProblem {
  /// All of it arrived, and it is not the file its publisher describes. It
  /// is gone from the disk, so there is nothing to pick up from (#520).
  checksum,

  /// A server reached over https sent the download on to an address
  /// without it.
  insecureRedirect,
}

/// A download that stopped without finishing.
class DownloadException implements Exception {
  const DownloadException(this.message, {this.retryable = false, this.problem});

  final String message;

  final DownloadProblem? problem;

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
  ///
  /// [sha256Url] is where the publisher states the file's SHA-256, on the
  /// server [url] is on: the bytes usually come from a mirror, which
  /// states the length it likes. Asked before the first byte, worked out
  /// while the file is written ([GrowingFileDigest]), and a file that does
  /// not match never gets its name (#520). A publisher that names none is
  /// no reason to refuse the file; [DownloadProgress.matchedChecksum] says
  /// which it was. Callers that know the checksum beforehand leave this
  /// out and compare it themselves.
  Stream<DownloadProgress> download({
    required Uri url,
    required String targetPath,
    int? estimatedLength,
    Uri? sha256Url,
    Future<void> Function()? beforeReplace,
  }) {
    // Each subscription owns its transport lifetime. Cancel is available
    // while headers or a retry delay are pending, not just at the next yield.
    final client = _providedClient ?? TimeoutClient();
    final checksum = sha256Url == null ? null : _Checksum(url, sha256Url);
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
              checksum: checksum,
              beforeReplace: beforeReplace,
            ).listen(
              controller.add,
              onError: controller.addError,
              onDone: () async {
                stop();
                await checksum?.close();
                await controller.close();
              },
            );
      },
      onPause: () => subscription?.pause(),
      onResume: () => subscription?.resume(),
      onCancel: () async {
        stop();
        await subscription?.cancel();
        await checksum?.close();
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
    _Checksum? checksum,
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
          checksum: checksum,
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
    _Checksum? checksum,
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

    http.StreamedResponse? response;
    var bodyListened = false;
    try {
      await checksum?.ask(client, attemptAbort.future);
      response = await _get(
        client,
        url,
        abort: attemptAbort.future,
        headers: {if (received > 0) 'range': 'bytes=$received-'},
        onRedirect: checksum?.readRedirect,
      );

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
            await checksum?.letGo();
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
          await checksum?.letGo();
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
            await for (final progress in _check(
              checksum,
              client,
              partial,
              identityFile,
              whole,
              attemptAbort,
            )) {
              yield progress;
            }
            if (attemptAbort.isCompleted) return;
            await _moveInto(partial, targetPath, beforeReplace);
            await _forget(identityFile);
            // This attempt wrote nothing and marked nothing; a partial file
            // from before #408 may never have been marked either.
            await _excludeFromBackup(targetPath);
            yield DownloadProgress(
              received: whole,
              total: whole,
              matchedChecksum: checksum?.isKnown,
            );
            return;
          }
          await checksum?.letGo();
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
        await checksum?.follow(partial.path, received);

        bodyListened = true;
        await for (final chunk in response.stream) {
          await file.writeFrom(chunk);
          received += chunk.length;
          checksum?.written(received);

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

      await for (final progress in _check(
        checksum,
        client,
        partial,
        identityFile,
        onDisk,
        attemptAbort,
      )) {
        yield progress;
      }
      if (attemptAbort.isCompleted) return;
      await _moveInto(partial, targetPath, beforeReplace);
      await _forget(identityFile);
      // Again under the final name. The flag is an extended attribute and
      // survives a rename on the same volume, but this is the state that
      // has to be right, and it costs one call.
      await _excludeFromBackup(targetPath);
      yield DownloadProgress(
        received: onDisk,
        total: onDisk,
        matchedChecksum: checksum?.isKnown,
      );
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

  /// Compares the whole [partial], [length] bytes long, with its checksum,
  /// and reports how far it has got while that takes. A file that does not
  /// match is deleted: kept, the next attempt would find it complete.
  Stream<DownloadProgress> _check(
    _Checksum? checksum,
    http.Client client,
    File partial,
    File identityFile,
    int length,
    Completer<void> abort,
  ) async* {
    if (checksum == null) return;
    // Once more where the publisher could not be reached before.
    await checksum.ask(client, abort.future);
    if (!checksum.isKnown || abort.isCompleted) return;

    final matches = checksum.matches(partial.path, length);
    var over = false;
    final end = Future.any<void>([matches.then((_) {}), abort.future]).then(
      (_) => over = true,
      onError: (Object _) => over = true,
    );
    while (!over) {
      final pause = Completer<void>();
      final timer = Timer(_reportEvery, pause.complete);
      await Future.any<void>([end, pause.future]);
      timer.cancel();
      if (over) break;
      yield DownloadProgress(
        received: length,
        total: length,
        checked: checksum.compared,
      );
    }
    if (abort.isCompleted || await matches) return;

    await checksum.letGo();
    await _startOver(partial, identityFile);
    throw const DownloadException(
      'the file does not match its checksum',
      problem: DownloadProblem.checksum,
    );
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

/// Asks for [url] and follows where the server sends it, one step at a
/// time.
///
/// `dart:io` follows by itself, also from https to an address without it,
/// and says nothing of the steps in between. [onRedirect] sees each one
/// before it is taken and may throw to stop there.
Future<http.StreamedResponse> _get(
  http.Client client,
  Uri url, {
  required Future<void> abort,
  Map<String, String> headers = const {},
  void Function(Uri from, Map<String, String> answer, Uri to)? onRedirect,
}) async {
  var at = url;
  for (var steps = 0; ; steps++) {
    final request = http.AbortableRequest('GET', at, abortTrigger: abort)
      ..followRedirects = false
      ..headers.addAll(headers);
    final response = await client.send(request);
    final location = response.headers['location'];
    if (location == null ||
        !const {301, 302, 303, 307, 308}.contains(response.statusCode)) {
      return response;
    }
    await _discard(response);
    if (steps == 5) throw const DownloadException('too many redirects');

    final to = Uri.tryParse(location);
    if (to == null) throw const DownloadException('a redirect to nowhere');
    final next = at.resolveUri(to);
    if (at.isScheme('https') && !next.isScheme('https')) {
      throw const DownloadException(
        'a redirect from https to an address without it',
        problem: DownloadProblem.insecureRedirect,
      );
    }
    onRedirect?.call(at, response.headers, next);
    at = next;
  }
}

/// Lets go of an answer whose body is of no interest.
Future<void> _discard(http.StreamedResponse response) =>
    response.stream.listen((_) {}, onError: (Object _) {}).cancel();

/// What a file has to add up to, as its publisher states it, and whether
/// it does (#520).
class _Checksum {
  _Checksum(this._fileUrl, this._url);

  final Uri _fileUrl;
  final Uri _url;

  /// In lower-case hex.
  String? _expected;

  /// The publisher has answered, with a checksum or without one.
  var _answered = false;

  GrowingFileDigest? _digest;
  var _told = 0;

  bool get isKnown => _expected != null;

  /// How far the file has been read for the comparison.
  int get compared => _digest?.hashed ?? 0;

  /// Asks the publisher, unless it has answered already.
  ///
  /// Nothing that goes wrong here stops the download, and only an answer
  /// counts as one: a server that cannot be reached is asked again.
  Future<void> ask(http.Client client, Future<void> abort) async {
    if (_answered || isKnown) return;
    final stop = Completer<void>();
    void end() {
      if (!stop.isCompleted) stop.complete();
    }

    final timer = Timer(const Duration(seconds: 15), end);
    unawaited(abort.then((_) => end()));
    try {
      final response = await _get(
        client,
        _url,
        abort: stop.future,
        // A checksum from a mirror says nothing about what the mirror
        // sends.
        onRedirect: (_, _, to) {
          if (!_isPublisher(to)) throw const _NotThePublisher();
        },
      );
      final status = response.statusCode;
      if (status != 200) {
        await _discard(response);
        _answered = status >= 400 && status < 500 && status != 429;
        return;
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response.stream) {
        bytes.add(chunk);
        // One line of a hundred characters. An error page is longer.
        if (bytes.length > 4096) break;
      }
      _answered = true;
      _expected = _hexLine
          .firstMatch(latin1.decode(bytes.takeBytes()))
          ?.group(1)
          ?.toLowerCase();
    } on _NotThePublisher {
      _answered = true;
    } on Object {
      // Not reached. Asked again with the next attempt.
    } finally {
      timer.cancel();
    }
  }

  /// `<digest>  <file name>`, as `sha256sum` writes it.
  static final _hexLine = RegExp(r'^\s*([0-9a-fA-F]{64})(?:\s|$)');

  /// Kiwix names the digest on the redirect to a mirror as well, which
  /// does where the file of its own cannot be had.
  void readRedirect(Uri from, Map<String, String> answer, Uri to) {
    if (isKnown || !_isPublisher(from)) return;
    final stated = _digestHeader.firstMatch(answer['digest'] ?? '')?.group(1);
    if (stated == null) return;
    _expected = [
      for (final byte in base64Decode(stated))
        byte.toRadixString(16).padLeft(2, '0'),
    ].join();
  }

  static final _digestHeader = RegExp(
    r'(?:^|,)\s*SHA-256=([A-Za-z0-9+/]{43}=)',
    caseSensitive: false,
  );

  /// The server the file was asked for from, or one under its name:
  /// `download.kiwix.org` hands over to `lb.download.kiwix.org`.
  bool _isPublisher(Uri url) =>
      url.scheme == _fileUrl.scheme &&
      url.port == _fileUrl.port &&
      (url.host == _fileUrl.host || url.host.endsWith('.${_fileUrl.host}'));

  /// Starts on the first [length] bytes of the file at [path], and on
  /// what is [written] from now on. Without a checksum to compare with
  /// there is nothing to work out.
  Future<void> follow(String path, int length) async {
    if (!isKnown) return;
    final digest = _digest ??= await GrowingFileDigest.start(path);
    _told = length;
    digest.grownTo(length);
  }

  void written(int length) {
    // A chunk is a few kilobytes, and a message for each would cost more
    // than reading them does.
    if (length - _told < 1024 * 1024) return;
    _told = length;
    _digest?.grownTo(length);
  }

  /// Whether the whole file, [length] bytes of it, is the one described.
  Future<bool> matches(String path, int length) async {
    final digest = _digest ??= await GrowingFileDigest.start(path);
    return await digest.finish(length) == _expected;
  }

  /// Before the partial file is deleted or begun again.
  Future<void> letGo() async {
    _told = 0;
    await _digest?.restart();
  }

  Future<void> close() async => _digest?.close();
}

class _NotThePublisher implements Exception {
  const _NotThePublisher();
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
