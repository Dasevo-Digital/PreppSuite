import 'dart:async' show TimeoutException;
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// The channel the native side answers on — `MainActivity.kt` on Android,
/// `StorageBridge.swift` on iOS and on macOS.
///
/// One channel for two features — the shared folder and the offline
/// archives — because they need the same thing: a folder or a file the
/// user picked, reachable after a restart. One channel for three
/// platforms for the same reason: what they hand back differs, but what
/// has to be done with it does not.
const nativeStorageChannel = MethodChannel('preppsuite/storage');

/// Whether picking has to go through the native side rather than
/// `file_picker`.
///
/// On Android scoped storage means `dart:io` can open neither a picked
/// folder nor a picked file. On iOS and macOS a picked URL works only
/// while the process lives, and only inside a security scope. All three
/// therefore hand back a handle instead of a path — and on all three, the
/// point of doing it ourselves is the permission taken afterwards, not the
/// dialog.
///
/// macOS was the exception here for as long as the app turned its sandbox
/// off. It no longer does, which is also what stopped the system asking
/// for folder access again after every update; see
/// `macos/Runner/Release.entitlements`.
bool get usesNativeStoragePicker {
  if (kIsWeb) return false;
  return Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
}

/// Keeps [path] out of the device's own cloud backup. Works on a directory
/// as well as a file, and then covers what is put there later.
///
/// iOS backs up both Documents and Library/Application Support to iCloud —
/// everything but `Library/Caches` and what is marked here. Two kinds of
/// thing in this app land in those folders and neither belongs in somebody
/// else's cloud:
///
/// The archives, because a fifty-gigabyte encyclopedia would be uploaded
/// over the user's connection and against their storage to no end. Apple
/// asks for exactly this flag on anything that can be downloaded again,
/// and an offline archive is the clearest case of it there is.
///
/// The databases, because of what is in them — emergency cards hold blood
/// type, allergies, medication and conditions, and the personal-document
/// index holds the text of whatever papers were added. The household has
/// its own way to keep a copy, encrypted and under its own passphrase;
/// see `BackupService` and `appDatabaseDirectory`.
///
/// A quiet no-op everywhere else. Android's own backup is switched off in
/// the manifest, and on the desktops the file sits in a folder the user
/// chose, where what happens to it is theirs to decide.
///
/// Failure is not reported: the download it belongs to has already
/// succeeded, and the file being in a backup is not a reason to tell
/// somebody their archive did not arrive.
Future<void> excludeFromBackup(String path) async {
  if (kIsWeb || !Platform.isIOS) return;
  try {
    await nativeStorageChannel.invokeMethod<bool>('excludeFromBackup', {
      'path': path,
    });
  } on PlatformException {
    return;
  } on MissingPluginException {
    return;
  }
}

/// Something the user picked, in a form that survives a restart.
///
/// [value] is a filesystem path on Linux and Windows. On Android it is a
/// `content://` URI and on iOS and macOS a `bookmark://` handle standing
/// for a stored security-scoped bookmark — hence [label], because neither
/// is something to show anyone.
bool isNativeStorageHandle(String value) =>
    value.startsWith('content://') || value.startsWith('bookmark://');

/// Gives back the lasting permission Android keeps for a picked file
/// (#410), and answers whether there was one. On iOS drops the bookmark of
/// a file another app handed over (#533).
///
/// Only for a handle, read from the value as everywhere else; macOS
/// answers no. The native side never gives back a folder's grant. Whether
/// the file is still in use is the caller's to decide; see
/// `releaseUnkeptFiles`.
Future<bool> releaseStorageGrant(String location) async {
  if (!isNativeStorageHandle(location)) return false;
  try {
    return await nativeStorageChannel.invokeMethod<bool>('release', {
          'uri': location,
        }) ??
        false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

class PickedStorage {
  const PickedStorage({required this.value, required this.label});

  final String value;
  final String label;

  /// Whether this has to be read through the native side rather than
  /// `dart:io`. Read from the value itself, so a device that switched
  /// platforms — a restored backup, a synced preference — cannot be
  /// handed the wrong reader.
  bool get isNativeHandle => isNativeStorageHandle(value);
}

/// Whether a stored handle has to be resolved before ordinary file I/O
/// can touch what it points at.
///
/// Only macOS. Android hands out `content://` URIs that `dart:io` can
/// never open, and iOS keeps its archives inside the app's own storage —
/// on both, everything goes through the channel and there is no path to
/// resolve to. On macOS the sandbox is a gate rather than a wall: once
/// the security scope is held, the path behind it behaves like any other.
bool get usesStorageBookmarks {
  if (kIsWeb) return false;
  return Platform.isMacOS;
}

/// Turns a stored handle back into a path the app may use with `dart:io`,
/// opening the security scope that makes it usable.
///
/// Returns null when the handle no longer resolves — the folder deleted,
/// the volume not mounted — and on the platforms that have no such thing.
/// The scope stays open for the life of the process, which is what makes
/// the returned path keep working after this call.
///
/// Never connects a drive by itself (#523). [connect] does, first; see
/// [connectStorage] for when that is allowed.
Future<String?> resolveStoragePath(
  String handle, {
  bool connect = false,
}) async {
  if (!usesStorageBookmarks || !isNativeStorageHandle(handle)) return null;
  if (connect) await connectStorage(handle);
  try {
    return await nativeStorageChannel.invokeMethod<String>('resolvePath', {
      'uri': handle,
    });
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}

/// A remembered file is on a drive that is not connected right now (#523).
///
/// Not the same as a file that is gone or a permission that did not
/// survive: a share comes back with the power, and what was remembered is
/// still right. Nothing may be forgotten or replaced over it.
class StorageAwayException implements Exception {
  const StorageAwayException();

  /// What `StorageBridge.swift` on macOS answers.
  static const code = 'volume-away';

  @override
  String toString() => 'StorageAwayException';
}

/// How long somebody who asked for a drive waits for it.
const connectStoragePatience = Duration(seconds: 30);

/// Connects the drive [location] is on, where it is not connected, and
/// answers whether the file can be reached afterwards.
///
/// **Only for what somebody has just asked for**, never at start and never
/// in the background: macOS may open a login for the share, and with a
/// server that is switched off it takes minutes to give up. Until #523
/// that happened by itself, on the main thread, whenever a map or an
/// archive on a share was opened -- at every start, with a frozen window
/// until the server answered. Now a file on such a drive is away
/// ([StorageAwayException]) until it is asked for here. The waiting ends
/// after [patience]; macOS goes on trying in the background, which holds
/// nothing up.
///
/// True without asking anywhere but on macOS, and for a plain path.
Future<bool> connectStorage(
  String location, {
  Duration patience = connectStoragePatience,
}) async {
  if (!usesStorageBookmarks || !isNativeStorageHandle(location)) return true;
  try {
    return await nativeStorageChannel
            .invokeMethod<bool>('mount', {'uri': location})
            .timeout(patience) ??
        false;
  } on TimeoutException {
    return false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

/// Turns a path the app can currently reach into a handle that survives
/// a restart.
///
/// For the files the app writes itself: a download lands in a folder the
/// user picked, and the app can reach it at that moment — but a bare path
/// into that folder is unusable on the next launch, when no security
/// scope is open. Making the bookmark while the door is still open is
/// what turns a finished download into one that is still there tomorrow.
///
/// Returns null where there is nothing to do, which is every platform but
/// macOS, and on failure. Callers fall back to the plain path: it still
/// works for the rest of this run.
Future<PickedStorage?> rememberStoragePath(
  String path, {
  required String label,
}) async {
  if (!usesStorageBookmarks) return null;
  try {
    final result = await nativeStorageChannel.invokeMapMethod<String, String>(
      'remember',
      {'path': path},
    );
    final uri = result?['uri'];
    if (uri == null) return null;
    return PickedStorage(value: uri, label: label);
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}
