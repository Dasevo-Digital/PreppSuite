import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// Lets the person choose where a file goes, and puts it there (#110).
///
/// The file picker behaves differently by platform, and getting that
/// wrong cost a household its backup on the iPhone:
///
/// * On iOS and Android the picker writes the bytes itself, into a place
///   the person chose -- iCloud Drive, "On My iPhone", a document provider.
///   That place lies outside the app's sandbox. The path that comes back
///   names it, but the app may not open it, and the old follow-up check
///   (`existsSync`, then writing if empty) threw "the file could not be
///   reached" for a file that had in fact just been saved.
/// * On macOS, Windows and Linux the picker used to only name a path; since
///   file_picker 12 it writes there too, and the app checks the file is
///   not empty.
///
/// Returns whether a file was saved; false when the person cancelled.
/// Errors from writing on the desktop are thrown, so the caller can say
/// what went wrong.
Future<bool> saveFileWithPicker({
  required String dialogTitle,
  required String fileName,
  required String extension,
  required Uint8List bytes,
  @visibleForTesting
  Future<String?> Function({
    required String dialogTitle,
    required String fileName,
    required List<String> allowedExtensions,
    required Uint8List bytes,
  })?
  pick,
  @visibleForTesting bool? pickerWrites,
}) async {
  final path = await (pick ?? _pick)(
    dialogTitle: dialogTitle,
    fileName: fileName,
    allowedExtensions: [extension],
    bytes: bytes,
  );
  if (path == null) return false;

  // The picker has written it. Touching the path now is what failed.
  if (pickerWrites ?? _pickerWrites) return true;

  final file = File(path);
  if (!file.existsSync() || file.lengthSync() == 0) {
    await file.writeAsBytes(bytes, flush: true);
  }
  return true;
}

bool get _pickerWrites => !kIsWeb && (Platform.isIOS || Platform.isAndroid);

Future<String?> _pick({
  required String dialogTitle,
  required String fileName,
  required List<String> allowedExtensions,
  required Uint8List bytes,
}) async {
  // Since file_picker 12 the dialog writes the bytes on every platform and
  // answers a `Uri`. The desktop check above stays as a net: it costs one
  // stat of a file that is there. The extension travels in [fileName]:
  // `saveFile` never read a file type or [allowedExtensions], and
  // file_picker 13.2 says so and drops them in 14.
  final uri = await FilePicker.saveFile(
    dialogTitle: dialogTitle,
    fileName: fileName,
    bytes: bytes,
  );
  if (uri == null) return null;
  return uri.scheme == 'file' ? uri.toFilePath() : uri.toString();
}

/// The folder the person picks, as a path, or null when they cancel.
///
/// file_picker 13.4 deprecated `getDirectoryPath` for `pickDirectory`,
/// which answers with a URI instead (#441). Every caller picks through the
/// app's own storage channel where a path is not enough -- Android, iOS,
/// the sandboxed Mac -- and comes here only where a plain path is what it
/// works with. Moving to `pickDirectory` changes what those callers keep,
/// so it is a change of its own and not part of a version update (#476).
Future<String?> pickDirectoryPath({String? dialogTitle}) =>
    // ignore: deprecated_member_use
    FilePicker.getDirectoryPath(dialogTitle: dialogTitle);
