import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../../core/bounded_input.dart';
import '../../../core/platform_storage.dart';
import '../../../core/resource_limits.dart';
import '../../downloads/application/download_folder.dart';
import '../../downloads/application/kept_files.dart';
import '../../maps/application/map_archive_access.dart';
import '../../maps/application/pmtiles_archive.dart' show ByteRangeSource;
import 'incoming_file.dart';
import 'incoming_files.dart';

const _chunk = 1024 * 1024;

/// Reads a small [file] whole, for the import of places or supplies, and
/// not past [maxImportBytes].
Future<Uint8List> readIncomingFile(
  IncomingFile file, {
  CancellationToken? cancellation,
}) async {
  final source = await openMapArchive(file.location);
  try {
    return await readBoundedBytes(
      _pieces(source),
      maxBytes: maxImportBytes,
      cancellation: cancellation,
      timeout: const Duration(seconds: 60),
    );
  } finally {
    await source.close();
  }
}

Stream<Uint8List> _pieces(ByteRangeSource source) async* {
  for (var offset = 0; ;) {
    final piece = await source.read(offset, _chunk);
    if (piece.isEmpty) return;
    offset += piece.length;
    yield piece;
  }
}

/// Where a file that was taken in is, and whether the app made that file
/// itself.
typedef KeptIncomingFile = ({String location, bool isOwnFile});

/// Makes [file] one that opens after a restart as well, under [name], and
/// answers where it is from then on.
///
/// Kept where it is wherever that is possible, as with a picked file: an
/// archive is gigabytes. Two are not. A copy the system made for the app
/// moves into the download folder, which costs nothing and is where the
/// relinker looks after an update. And on Android most apps hand a file
/// over for this one run only; that file is copied there, in pieces.
/// [onBytes] says how much has arrived; of how much is not known, because
/// Android does not always say.
Future<KeptIncomingFile> keepIncomingFile(
  IncomingFile file, {
  required String name,
  CancellationToken? cancellation,
  void Function(int bytes)? onBytes,
  @visibleForTesting Directory? folder,
}) async {
  final location = file.location;
  if (location.startsWith('content://')) {
    if (await _keepGrant(location)) {
      return (location: location, isOwnFile: false);
    }
    final target = await _freeTarget(folder, name);
    await _copy(location, target, cancellation, onBytes);
    return (location: target.path, isOwnFile: true);
  }
  // iOS made a bookmark as the file arrived.
  if (isNativeStorageHandle(location)) {
    return (location: location, isOwnFile: false);
  }

  var path = location;
  if (file.isCopy) {
    final target = await _freeTarget(folder, name);
    await _move(File(location), target, cancellation, onBytes);
    path = target.path;
  }
  // On macOS a path is only good for this run.
  final remembered = await rememberStoragePath(path, label: name);
  return (location: remembered?.value ?? path, isOwnFile: file.isCopy);
}

/// Whether Android will let the app open [uri] again after a restart.
Future<bool> _keepGrant(String uri) async {
  try {
    return await IncomingFiles.channel.invokeMethod<bool>('keep', {
          'uri': uri,
        }) ??
        false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

/// Lets go of [file] once its import is over, whatever came of it.
///
/// A copy made for the app is deleted, unless [keepIncomingFile] has moved
/// it; a bookmark nothing remembers is dropped. The original, where there
/// is one, is somebody else's and stays.
Future<void> releaseIncomingFile(IncomingFile file) async {
  final location = file.location;
  try {
    if (file.isCopy) {
      final copy = File(location);
      if (await copy.exists()) await copy.delete();
    } else if (isNativeStorageHandle(location) &&
        !(await keptFileLocations()).contains(location)) {
      await releaseStorageGrant(location);
    }
  } on Object {
    // The sweep at a later start takes what is left.
  }
}

/// Deletes the file [keepIncomingFile] made, when the import refused it.
Future<void> discardKeptFile(KeptIncomingFile kept) async {
  if (!kept.isOwnFile) return;
  try {
    var path = kept.location;
    if (isNativeStorageHandle(path)) {
      path = await resolveStoragePath(path) ?? path;
    }
    await File(path).delete();
  } on FileSystemException {
    // Nobody remembers it, and it is in a folder the person can reach.
  }
}

/// Removes copies the system made for the app that were never looked at:
/// handed over, and the app then closed for good before anybody answered.
///
/// [folder] is where the system puts them: `Documents/Inbox` on iOS, which
/// also shows in the Files app, and `Drops` in the temporary folder on
/// macOS. After a day, so that a file that has just come and waits behind
/// the app lock is left alone.
Future<void> sweepIncomingCopies(Directory folder, {DateTime? now}) async {
  final cutoff = (now ?? DateTime.now()).subtract(const Duration(days: 1));
  try {
    if (!await folder.exists()) return;
    await for (final entry in folder.list(followLinks: false)) {
      try {
        // When it was put there, not when it was written: the copy keeps
        // the date of the original.
        if ((await entry.stat()).changed.isBefore(cutoff)) {
          await entry.delete(recursive: true);
        }
      } on FileSystemException {
        // Next start.
      }
    }
  } on FileSystemException {
    // Next start.
  }
}

Future<File> _freeTarget(Directory? folder, String name) async {
  final directory =
      folder ?? await const DownloadFolder().current(connect: true);
  await directory.create(recursive: true);
  final extension = p.extension(name);
  final stem = p.basenameWithoutExtension(name);
  var target = File(p.join(directory.path, name));
  for (var n = 2; await target.exists(); n++) {
    target = File(p.join(directory.path, '$stem ($n)$extension'));
  }
  return target;
}

Future<void> _move(
  File from,
  File target,
  CancellationToken? cancellation,
  void Function(int bytes)? onBytes,
) async {
  try {
    await from.rename(target.path);
  } on FileSystemException {
    // Another disk: the download folder can be on one.
    await _copy(from.path, target, cancellation, onBytes);
    await from.delete();
    return;
  }
  await excludeFromBackup(target.path);
}

/// Copies piece by piece into a `.part` that becomes [target] at the end,
/// so that nothing half written is ever taken for the file.
Future<void> _copy(
  String from,
  File target,
  CancellationToken? cancellation,
  void Function(int bytes)? onBytes,
) async {
  final part = File('${target.path}.part');
  try {
    final source = await openMapArchive(from);
    try {
      final out = await part.open(mode: FileMode.write);
      try {
        await for (final piece in _pieces(source)) {
          cancellation?.check();
          await out.writeFrom(piece);
          onBytes?.call(piece.length);
        }
        await out.flush();
      } finally {
        await out.close();
      }
    } finally {
      await source.close();
    }
    cancellation?.check();
    await part.rename(target.path);
  } on Object {
    try {
      await part.delete();
    } on FileSystemException {
      // Never begun, or gone.
    }
    rethrow;
  }
  await excludeFromBackup(target.path);
}
