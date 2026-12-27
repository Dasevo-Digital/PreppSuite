import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// The SHA-256 of a file that is still being written, worked out alongside
/// it in an isolate of its own (#520).
///
/// It reads the file rather than being handed the bytes. A download that
/// is picked up again has gigabytes on disk already, and those are caught
/// up on while the rest arrives, instead of holding it up; what falls
/// behind waits on the disk and not in memory; and what is checked is what
/// was written, not what was meant to be.
class GrowingFileDigest {
  GrowingFileDigest._(this._replies, this._commands, Stream<Object?> replies) {
    replies.listen(_receive);
  }

  static Future<GrowingFileDigest> start(String path) async {
    final port = ReceivePort('growing file digest');
    try {
      await Isolate.spawn(
        _work,
        (path, port.sendPort),
        debugName: 'growing file digest',
        onExit: port.sendPort,
      );
      final replies = port.asBroadcastStream();
      final commands = await replies.first;
      if (commands is! SendPort) throw StateError('the digest did not start');
      return GrowingFileDigest._(port, commands, replies);
    } on Object {
      port.close();
      rethrow;
    }
  }

  final ReceivePort _replies;
  final SendPort _commands;

  Completer<void>? _restarted;
  Completer<String>? _result;
  final _ended = Completer<void>();

  /// How far the file has been read.
  int get hashed => _hashed;
  var _hashed = 0;

  /// The first [length] bytes are on disk.
  void grownTo(int length) => _commands.send(length);

  /// The file is about to be begun again, or taken away. Done once this
  /// isolate has let go of it: Windows neither deletes nor renames a file
  /// that somebody has open.
  Future<void> restart() async {
    if (_ended.isCompleted) return;
    final restarted = _restarted = Completer<void>();
    _commands.send(_Command.restart);
    await restarted.future;
    _hashed = 0;
  }

  /// The digest of the file's first [length] bytes, in lower-case hex, with
  /// the file closed again. Fails where the file cannot be read or is
  /// shorter than that.
  Future<String> finish(int length) {
    final result = _result = Completer<String>();
    if (_ended.isCompleted) {
      result.completeError(StateError('the digest has ended'));
    } else {
      _commands
        ..send(length)
        ..send(_Command.finish);
    }
    return result.future;
  }

  /// Ends the isolate, whatever it is at, once it has closed the file.
  Future<void> close() {
    if (!_ended.isCompleted) _commands.send(_Command.close);
    return _ended.future;
  }

  void _receive(Object? reply) {
    switch (reply) {
      case final int hashed:
        _hashed = hashed;
      case final String digest:
        _result?.complete(digest);
        _result = null;
      case _Failure(:final message, :final code):
        _result?.completeError(
          FileSystemException(
            message,
            null,
            code == null ? null : OSError(message, code),
          ),
        );
        _result = null;
      case _Command.restart:
        _restarted?.complete();
        _restarted = null;
      case null:
        // The isolate has ended, asked to or not.
        _replies.close();
        _ended.complete();
        _restarted?.complete();
        _restarted = null;
        _result?.completeError(StateError('the digest has ended'));
        _result = null;
    }
  }
}

enum _Command { restart, finish, close }

class _Failure {
  const _Failure(this.message, [this.code]);

  final String message;
  final int? code;
}

const _blockLength = 1024 * 1024;

Future<void> _work((String, SendPort) start) async {
  final (path, reply) = start;
  final block = Uint8List(_blockLength);

  RandomAccessFile? file;
  var sum = _Sum();
  var hashed = 0;
  _Failure? failure;

  var available = 0;
  var restart = false;
  var finish = false;
  var close = false;
  var news = Completer<void>();

  final commands = ReceivePort();
  commands.listen((command) {
    switch (command) {
      case final int length:
        available = length;
      case _Command.restart:
        restart = true;
        available = 0;
      case _Command.finish:
        finish = true;
      case _Command.close:
        close = true;
    }
    if (!news.isCompleted) news.complete();
  });
  reply.send(commands.sendPort);

  // One thing at a time, so that the file is never closed under a read.
  while (!close) {
    if (restart) {
      restart = false;
      finish = false;
      await file?.close();
      file = null;
      sum = _Sum();
      hashed = 0;
      failure = null;
      reply.send(_Command.restart);
    } else if (failure == null && hashed < available) {
      try {
        file ??= await File(path).open();
        final read = await file.readInto(
          block,
          0,
          min(block.length, available - hashed),
        );
        if (restart) continue;
        if (read == 0) {
          failure = const _Failure('the file ends early');
          continue;
        }
        sum.update(Uint8List.sublistView(block, 0, read));
        hashed += read;
        reply.send(hashed);
      } on FileSystemException catch (error) {
        failure = _Failure(error.message, error.osError?.errorCode);
      }
    } else if (finish) {
      finish = false;
      await file?.close();
      file = null;
      reply.send(failure ?? sum.finish());
    } else {
      news = Completer<void>();
      await news.future;
    }
  }
  await file?.close();
  commands.close();
}

/// `sha256` over blocks as they come.
class _Sum implements Sink<Digest> {
  _Sum() {
    _input = sha256.startChunkedConversion(this);
  }

  late final ByteConversionSink _input;
  late final Digest _digest;

  void update(Uint8List bytes) => _input.add(bytes);

  String finish() {
    _input.close();
    return '$_digest';
  }

  @override
  void add(Digest digest) => _digest = digest;

  @override
  void close() {}
}
