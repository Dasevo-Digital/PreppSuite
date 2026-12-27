import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:preppsuite_flutter/features/downloads/application/archive_downloader.dart';
import 'package:preppsuite_flutter/features/downloads/application/growing_file_digest.dart';

/// Kiwix as it is: a server of its own that knows the checksum, and a
/// mirror that has the bytes. Two ports of this machine, so that the two
/// are told apart the way the app tells them apart.
class _Kiwix {
  _Kiwix._(this._publisher, this._mirror, this.published) {
    _publisher.listen(_answerForPublisher);
    _mirror.listen(_answerForMirror);
  }

  static Future<_Kiwix> start(Uint8List published) async => _Kiwix._(
    await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    published,
  );

  final HttpServer _publisher;
  final HttpServer _mirror;

  /// The file as its publisher describes it.
  final Uint8List published;

  /// What the mirror has under that name.
  late Uint8List mirrored = published;

  /// The answer to `.sha256`, or null for a 404.
  late String? stated = '${sha256.convert(published)}  archiv.zim\n';

  /// The status the next `.sha256` requests get before a real answer.
  final silences = <int>[];

  /// Sends whoever asks for the checksum on to the mirror.
  bool checksumFromMirror = false;

  /// Names the digest on the redirect, as MirrorBrain does.
  bool digestOnRedirect = false;

  /// Cuts the first transfer after this many bytes.
  int? cutAfter;

  final asked = <String>[];

  Uri get url => Uri.parse('http://127.0.0.1:${_publisher.port}/archiv.zim');
  Uri get sha256Url => Uri.parse('$url.sha256');

  Future<void> close() async {
    await _publisher.close(force: true);
    await _mirror.close(force: true);
  }

  Future<void> _answerForPublisher(HttpRequest request) async {
    final response = request.response;
    final path = request.uri.path;
    asked.add('publisher $path');
    final elsewhere = 'http://127.0.0.1:${_mirror.port}$path';
    if (path.endsWith('.sha256')) {
      if (silences.isNotEmpty) {
        response.statusCode = silences.removeAt(0);
      } else if (checksumFromMirror) {
        response
          ..statusCode = 302
          ..headers.set('location', elsewhere);
      } else if (stated case final text?) {
        response.write(text);
      } else {
        response.statusCode = 404;
      }
    } else {
      response
        ..statusCode = 302
        ..headers.set('location', elsewhere);
      if (digestOnRedirect) {
        response.headers
          ..add('digest', 'MD5=qHVnRLT3FQeu/7T7J/CrMw==')
          ..add(
            'digest',
            'SHA-256=${base64Encode(sha256.convert(published).bytes)}',
          );
      }
    }
    await response.close();
  }

  Future<void> _answerForMirror(HttpRequest request) async {
    final response = request.response;
    asked.add('mirror ${request.uri.path}');
    if (request.uri.path.endsWith('.sha256')) {
      // Its own bytes, faithfully described.
      response.write('${sha256.convert(mirrored)}  archiv.zim\n');
      return response.close();
    }
    final range = request.headers.value('range');
    final from = range == null
        ? 0
        : int.parse(range.substring(6, range.length - 1));
    if (from >= mirrored.length) {
      response
        ..statusCode = 416
        ..headers.set('content-range', 'bytes */${mirrored.length}');
      return response.close();
    }
    if (cutAfter case final cut?) {
      cutAfter = null;
      final socket = await response.detachSocket(writeHeaders: false);
      socket
        ..write('HTTP/1.1 200 OK\r\ncontent-length: ${mirrored.length}\r\n\r\n')
        ..add(Uint8List.sublistView(mirrored, 0, cut));
      await socket.flush();
      await socket.close();
      return;
    }
    if (range != null) {
      response
        ..statusCode = 206
        ..headers.set(
          'content-range',
          'bytes $from-${mirrored.length - 1}/${mirrored.length}',
        );
    }
    response.contentLength = mirrored.length - from;
    response.add(Uint8List.sublistView(mirrored, from));
    await response.close();
  }
}

void main() {
  late Directory folder;
  late String target;
  late _Kiwix kiwix;

  // Several of the blocks the digest reads in, and no round number.
  final archive = Uint8List.fromList([
    for (var i = 0, random = Random(520); i < 3 * 1024 * 1024 + 517; i++)
      random.nextInt(256),
  ]);
  Uint8List flipped() => Uint8List.fromList(archive)..[1234567] ^= 1;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('archive-checksum');
    target = '${folder.path}/archiv.zim';
    kiwix = await _Kiwix.start(archive);
  });
  tearDown(() async {
    await kiwix.close();
    await folder.delete(recursive: true);
  });

  Stream<DownloadProgress> download({Uri? url, http.Client? client}) =>
      ArchiveDownloader(
        httpClient: client,
        reportEvery: Duration.zero,
        retryDelays: const [Duration.zero, Duration.zero],
      ).download(
        url: url ?? kiwix.url,
        targetPath: target,
        sha256Url: kiwix.sha256Url,
      );

  List<String> files() => [
    for (final entry in folder.listSync()) entry.uri.pathSegments.last,
  ];

  Matcher endsWithProblem(DownloadProblem problem) => throwsA(
    isA<DownloadException>()
        .having((e) => e.problem, 'problem', problem)
        .having((e) => e.retryable, 'retryable', isFalse),
  );

  test('one flipped byte in a file of the right length is refused, and '
      'nothing of it stays (#520)', () async {
    kiwix.mirrored = flipped();

    await expectLater(
      download().drain<void>(),
      endsWithProblem(DownloadProblem.checksum),
    );
    expect(files(), isEmpty);

    // Asked for again, from a mirror that has the right file.
    kiwix.mirrored = archive;
    expect((await download().last).matchedChecksum, isTrue);
    expect(await File(target).readAsBytes(), archive);
  });

  test('the file its publisher describes is taken, and says so', () async {
    final last = await download().last;

    expect(last.matchedChecksum, isTrue);
    expect(last.received, archive.length);
    expect(files(), ['archiv.zim']);
    expect(kiwix.asked, [
      'publisher /archiv.zim.sha256',
      'publisher /archiv.zim',
      'mirror /archiv.zim',
    ], reason: 'asked once, before the first byte, and not of the mirror');
  });

  test('a dropped connection is resumed and still adds up', () async {
    kiwix.cutAfter = 1500000;

    expect((await download().last).matchedChecksum, isTrue);
    expect(await File(target).readAsBytes(), archive);
    expect(kiwix.asked.where((a) => a == 'mirror /archiv.zim'), hasLength(2));
  });

  test(
    'a download picked up after a restart counts what was on disk',
    () async {
      await File('$target.part')
          .writeAsBytes(Uint8List.sublistView(archive, 0, 2000000));

      expect((await download().last).matchedChecksum, isTrue);
      expect(await File(target).readAsBytes(), archive);
    },
  );

  test('and a part that went bad on the disk is found out', () async {
    await File('$target.part')
        .writeAsBytes(Uint8List.sublistView(flipped(), 0, 2000000));

    await expectLater(
      download().drain<void>(),
      endsWithProblem(DownloadProblem.checksum),
    );
    expect(files(), isEmpty);
  });

  test(
    'a part that was already whole is compared before it is taken',
    () async {
      await File('$target.part').writeAsBytes(flipped());
      await expectLater(
        download().drain<void>(),
        endsWithProblem(DownloadProblem.checksum),
      );
      expect(files(), isEmpty);

      await File('$target.part').writeAsBytes(archive);
      expect((await download().last).matchedChecksum, isTrue);
      expect(files(), ['archiv.zim']);
    },
  );

  test('cancelled part-way, it leaves the part and picks it up', () async {
    final some = Completer<void>();
    final subscription = download().listen((progress) {
      if (progress.received > 0 && !some.isCompleted) some.complete();
    });
    await some.future;
    await subscription.cancel();
    expect(File(target).existsSync(), isFalse);

    expect((await download().last).matchedChecksum, isTrue);
    expect(await File(target).readAsBytes(), archive);
  });

  for (final (what, text) in [
    ('none', null),
    ('an error page', '<html><body>Not here</body></html>'),
    ('half a checksum', '${'ab' * 31}  archiv.zim'),
    ('a longer one', '${'ab' * 64}  archiv.zim'),
    ('another kind', 'SHA256 (archiv.zim) = ${'ab' * 32}'),
    ('an endless answer', 'x' * 100000),
  ]) {
    test('a publisher that states $what is no reason to refuse the file, '
        'which goes down as not compared', () async {
      kiwix
        ..stated = text
        ..mirrored = flipped();

      expect((await download().last).matchedChecksum, isFalse);
      expect(files(), ['archiv.zim']);
    });
  }

  test('upper-case hex without a file name is a checksum too', () async {
    kiwix.stated = '${sha256.convert(archive)}'.toUpperCase();
    expect((await download().last).matchedChecksum, isTrue);
  });

  test('a mirror does not get to state the checksum', () async {
    kiwix
      ..checksumFromMirror = true
      ..mirrored = flipped();

    expect((await download().last).matchedChecksum, isFalse);
    expect(kiwix.asked, isNot(contains('mirror /archiv.zim.sha256')));
  });

  test('without its own file, the digest on the redirect counts', () async {
    kiwix
      ..stated = null
      ..digestOnRedirect = true
      ..mirrored = flipped();
    await expectLater(
      download().drain<void>(),
      endsWithProblem(DownloadProblem.checksum),
    );

    kiwix.mirrored = archive;
    expect((await download().last).matchedChecksum, isTrue);
  });

  test('a publisher that did not answer at first is asked again before '
      'the file is taken', () async {
    kiwix
      ..silences.add(503)
      ..mirrored = flipped();
    await expectLater(
      download().drain<void>(),
      endsWithProblem(DownloadProblem.checksum),
    );
  });

  test('without a place to ask, nothing is asked and nothing said', () async {
    final last = await ArchiveDownloader()
        .download(url: kiwix.url, targetPath: target)
        .last;

    expect(last.matchedChecksum, isNull);
    expect(kiwix.asked, ['publisher /archiv.zim', 'mirror /archiv.zim']);
  });

  group('a redirect', () {
    test('from https to an address without it is not followed', () async {
      final client = _Redirecting({
        'https://kiwix.invalid/archiv.zim': 'https://mirror.invalid/archiv.zim',
        'https://mirror.invalid/archiv.zim': 'http://mirror.invalid/archiv.zim',
      });

      await expectLater(
        ArchiveDownloader(httpClient: client, retryDelays: const [])
            .download(
              url: Uri.parse('https://kiwix.invalid/archiv.zim'),
              targetPath: target,
            )
            .drain<void>(),
        endsWithProblem(DownloadProblem.insecureRedirect),
      );
      expect(client.asked, [
        'https://kiwix.invalid/archiv.zim',
        'https://mirror.invalid/archiv.zim',
      ]);
      expect(files(), isEmpty);
    });

    test('goes on over https, and to it, with the range it had', () async {
      final client = _Redirecting({
        'http://a.invalid/x': 'https://b.invalid/y',
        'https://b.invalid/y': '/z',
      });
      await File('$target.part').writeAsString('ab');

      await ArchiveDownloader(httpClient: client, retryDelays: const [])
          .download(url: Uri.parse('http://a.invalid/x'), targetPath: target)
          .drain<void>();

      expect(client.asked.last, 'https://b.invalid/z');
      expect(client.ranges, ['bytes=2-', 'bytes=2-', 'bytes=2-']);
      expect(await File(target).readAsString(), 'abc');
    });

    test('in a circle ends', () async {
      final client = _Redirecting({'https://a.invalid/': 'https://a.invalid/'});
      await expectLater(
        ArchiveDownloader(httpClient: client, retryDelays: const [])
            .download(url: Uri.parse('https://a.invalid/'), targetPath: target)
            .drain<void>(),
        throwsA(isA<DownloadException>()),
      );
      expect(client.asked, hasLength(6));
    });
  });

  group('the digest of a file that is still being written', () {
    late File file;
    late GrowingFileDigest digest;

    setUp(() async {
      file = File('${folder.path}/wachsend');
      digest = await GrowingFileDigest.start(file.path);
    });
    tearDown(() => digest.close());

    test('is that of the whole, in whatever steps it grew', () async {
      final out = await file.open(mode: FileMode.write);
      var length = 0;
      for (final step in [1, 700000, 1, 2000000]) {
        await out.writeFrom(archive, length, length + step);
        length += step;
        digest.grownTo(length);
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await out.close();

      expect(
        await digest.finish(length),
        '${sha256.convert(Uint8List.sublistView(archive, 0, length))}',
      );
      expect(digest.hashed, length);
    });

    test('forgets a file that was begun again', () async {
      await file.writeAsBytes(archive);
      digest.grownTo(archive.length);
      await digest.restart();
      expect(digest.hashed, 0);

      await file.writeAsString('abc');
      expect(await digest.finish(3), '${sha256.convert(utf8.encode('abc'))}');
    });

    test('fails on a file shorter than it is said to be', () async {
      await file.writeAsString('abc');
      await expectLater(
        digest.finish(4),
        throwsA(isA<FileSystemException>()),
      );
      // And on one that is not there, without taking the app with it.
      await digest.restart();
      await file.delete();
      await expectLater(
        digest.finish(3),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('ends when it is told to, and not twice', () async {
      await file.writeAsBytes(archive);
      digest.grownTo(archive.length);
      await digest.close();
      await digest.close();
      await digest.restart();
      await expectLater(digest.finish(3), throwsStateError);
    });
  });
}

/// Sends every address in [steps] on, and has the bytes `abc` at the end.
class _Redirecting extends http.BaseClient {
  _Redirecting(this.steps);

  final Map<String, String> steps;
  final asked = <String>[];
  final ranges = <String?>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    expect(request.followRedirects, isFalse);
    asked.add('${request.url}');
    ranges.add(request.headers['range']);
    final next = steps['${request.url}'];
    if (next != null) {
      return http.StreamedResponse(
        Stream.value(utf8.encode('moved')),
        302,
        headers: {'location': next},
      );
    }
    final range = request.headers['range'];
    if (range == null) {
      return http.StreamedResponse(
        Stream.value(utf8.encode('abc')),
        200,
        contentLength: 3,
      );
    }
    return http.StreamedResponse(
      Stream.value(utf8.encode('c')),
      206,
      headers: {'content-range': 'bytes 2-2/3'},
    );
  }
}
