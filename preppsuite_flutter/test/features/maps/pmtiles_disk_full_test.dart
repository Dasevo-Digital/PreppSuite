import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_writer.dart';

/// The journal on a disk that is full.
class _FullFile implements File {
  _FullFile(this._real);

  final File _real;

  @override
  String get path => _real.path;

  @override
  Future<bool> exists() => _real.exists();

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) =>
      _real.delete(recursive: recursive);

  @override
  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) async =>
      _FullHandle(await _real.open(mode: mode));

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

class _FullHandle implements RandomAccessFile {
  _FullHandle(this._real);

  final RandomAccessFile _real;

  @override
  Future<RandomAccessFile> writeString(
    String string, {
    Encoding encoding = utf8,
  }) async => throw const FileSystemException(
    'write failed',
    null,
    OSError('No space left on device', 28),
  );

  @override
  Future<void> close() => _real.close();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

/// A map download whose journal cannot be written fails the tile, and
/// putting the download down still returns (#340). Through an `IOSink`
/// the failed line only failed the sink's `done`, and closing it waited
/// for ever.
void main() {
  test('a full disk fails the tile and lets the download close', () async {
    final dir = Directory.systemTemp.createTempSync('pmtiles_full');
    addTearDown(() => dir.deleteSync(recursive: true));

    await IOOverrides.runZoned(
      () async {
        final writer = await PmTilesWriter.create(dir);
        await expectLater(
          writer.add(3, 1, 2, Uint8List.fromList([1, 2, 3])),
          throwsA(isA<FileSystemException>()),
        );
        await writer.close().timeout(const Duration(seconds: 5));
      },
      createFile: (path) {
        final real = Zone.root.run(() => File(path));
        return path.endsWith('tiles.journal') ? _FullFile(real) : real;
      },
    );
  });
}
