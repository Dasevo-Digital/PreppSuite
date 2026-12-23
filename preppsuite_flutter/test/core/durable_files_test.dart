import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/durable_files.dart';

/// A rename Windows refuses while a virus scanner has the file open.
void main() {
  FileSystemException refused(int code) =>
      FileSystemException('rename', '', OSError('in use', code));

  Future<int> attempts(
    int code, {
    required bool windows,
    int until = 99,
  }) async {
    var calls = 0;
    try {
      await renameOver(
        File('von'),
        'nach',
        windows: windows,
        firstWait: Duration.zero,
        rename: (_, _) async {
          if (++calls < until) throw refused(code);
        },
      );
    } on FileSystemException {
      return -calls;
    }
    return calls;
  }

  test('is asked for again on Windows until it goes through', () async {
    expect(await attempts(32, windows: true, until: 3), 3);
    expect(await attempts(5, windows: true, until: 7), 7);
  });

  test('and counts as failed after the seventh time', () async {
    expect(await attempts(32, windows: true), -7);
  });

  test('is not asked for again where waiting changes nothing', () async {
    expect(await attempts(112, windows: true), -1, reason: 'disk full');
    expect(await attempts(5, windows: false), -1);
  });
}
