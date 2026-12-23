import 'dart:io';

/// Writing files so that a power cut, a full disk or a pulled stick leaves
/// the old one or the new one, never neither (#480, #496, #497).
///
/// The one order that does this: write beside, flush, look at what was
/// written, rename. A rename within a folder is one step for the file
/// system; everything before it happens to a file nobody reads yet.

/// Puts the bytes of [file] on the disk rather than into the system's cache.
///
/// Without it the rename can reach the disk before the contents do, and
/// after a power cut the file has its name and nothing in it.
Future<void> flushFile(File file) async {
  final handle = await file.open(mode: FileMode.append);
  try {
    await handle.flush();
  } finally {
    await handle.close();
  }
}

/// Windows' "access denied", "in use by another process" and "another
/// process has locked a portion of the file".
const _heldOnWindows = {5, 32, 33};

/// Gives [from] the name [to], over whatever is there.
///
/// On Windows that fails while anything has either file open, and
/// something often has for a moment: a virus scanner reading what was just
/// written, the search index, a second window. It is asked again for about
/// a second and a half before it counts as failed. Elsewhere a rename does
/// not care who has the file open, and an error is an error.
Future<void> renameOver(
  File from,
  String to, {
  Future<void> Function(File from, String to) rename = _rename,
  bool? windows,
  Duration firstWait = const Duration(milliseconds: 20),
}) async {
  var wait = firstWait;
  for (var attempt = 1; ; attempt++) {
    try {
      return await rename(from, to);
    } on FileSystemException catch (error) {
      if (attempt == 7 ||
          !(windows ?? Platform.isWindows) ||
          !_heldOnWindows.contains(error.osError?.errorCode)) {
        rethrow;
      }
      await Future<void>.delayed(wait);
      wait *= 2;
    }
  }
}

Future<void> _rename(File from, String to) async {
  await from.rename(to);
}

/// Removes [file] if it is there. A file that will not go now is left for
/// the next time somebody looks.
Future<void> deleteQuietly(File file) async {
  try {
    if (await file.exists()) await file.delete();
  } on FileSystemException {
    // Next time.
  }
}
