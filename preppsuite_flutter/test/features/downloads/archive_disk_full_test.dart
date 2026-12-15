import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:preppsuite_flutter/core/error_text.dart';
import 'package:preppsuite_flutter/features/downloads/application/archive_downloader.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

/// Sends [body] in many small pieces.
class _Server extends http.BaseClient {
  _Server(this.body);

  final Uint8List body;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(
      Stream<List<int>>.fromIterable([
        for (var i = 0; i < body.length; i += 64) body.sublist(i, i + 64),
      ]),
      200,
      contentLength: body.length,
      headers: {'content-length': '${body.length}'},
    );
  }
}

const _full = OSError('No space left on device', 28);

/// The partial file on a disk that fills up after [room] bytes.
class _FullFile implements File {
  _FullFile(this._real, this.room);

  final File _real;
  final int room;

  @override
  String get path => _real.path;

  @override
  Future<bool> exists() => _real.exists();

  @override
  Future<int> length() => _real.length();

  @override
  Future<File> create({bool recursive = false, bool exclusive = false}) =>
      _real.create(recursive: recursive, exclusive: exclusive);

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) =>
      _real.delete(recursive: recursive);

  @override
  Future<File> rename(String newPath) => _real.rename(newPath);

  @override
  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) async =>
      _FullHandle(await _real.open(mode: mode), room);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

class _FullHandle implements RandomAccessFile {
  _FullHandle(this._real, this._room);

  final RandomAccessFile _real;
  int _room;

  @override
  Future<RandomAccessFile> writeFrom(
    List<int> buffer, [
    int start = 0,
    int? end,
  ]) async {
    final length = (end ?? buffer.length) - start;
    if (length > _room) {
      throw const FileSystemException('write failed', null, _full);
    }
    _room -= length;
    await _real.writeFrom(buffer, start, end);
    return this;
  }

  @override
  Future<void> close() => _real.close();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

/// A disk that fills up during a download ends it with an error that says
/// so, at once (#340). Through an `IOSink` the failed write only failed
/// the sink's `done`, and the next `flush` waited for ever: the banner
/// hung, and cancelling never returned.
void main() {
  test('a full disk ends the download with a full disk', () async {
    final folder = Directory.systemTemp.createTempSync('disk_full');
    addTearDown(() => folder.deleteSync(recursive: true));
    final target = '${folder.path}/wikipedia_de_2026-12.zim';
    final body = Uint8List.fromList(List.generate(64 * 100, (i) => i % 251));

    final error = await IOOverrides.runZoned(
      () async {
        try {
          await ArchiveDownloader(
                httpClient: _Server(body),
                markExcludedFromBackup: (_) async {},
              )
              .download(
                url: Uri.parse('https://x.test/a.zim'),
                targetPath: target,
              )
              .drain<void>()
              .timeout(const Duration(seconds: 5));
          return null;
        } on Object catch (error) {
          return error;
        }
      },
      createFile: (path) {
        final real = Zone.root.run(() => File(path));
        return path.endsWith(ArchiveDownloader.partialSuffix)
            ? _FullFile(real, 64 * 10)
            : real;
      },
    );

    expect(error, isA<FileSystemException>());
    final de = await AppLocalizations.delegate.load(const Locale('de'));
    expect(describeError(de, error!), de.errorDiskFull);
    expect(File(target).existsSync(), isFalse);
  });
}
