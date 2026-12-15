import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../core/temporary_files.dart';
import '../../../core/app_database_directory.dart';
import '../../../core/portable_data.dart';
import '../../../core/portable_paths.dart';
import '../../../local_db/database.dart';
import '../../../core/photo_vault.dart';

/// How many photos one inventory item holds (#211). The possessions list
/// keeps its one.
const maxItemPhotos = 3;

/// The photos of an item, in their order.
extension InventoryItemPhotos on InventoryItem {
  /// Every photo the row names, first to third, without the empty places.
  ///
  /// The first of these is the one the list shows. Usually that is
  /// [InventoryItem.photoPath]; after a handover that did not bring every
  /// picture it can be a later one, and showing that beats a placeholder.
  List<String> get photoPaths => [
    for (final path in [photoPath, secondPhotoPath, thirdPhotoPath])
      if (path != null && path.isNotEmpty) path,
  ];
}

/// Captures or picks a product photo and stores it on local disk, inside
/// the app's own support directory.
///
/// [InventoryItems.photoPath] is a plain local file path, which is why no
/// snapshot carries it: it would name a directory on somebody else's
/// machine. The snapshot carries which picture it is instead
/// ([InventoryItems.photoHashes]). The pictures themselves travel beside
/// the rows on a local handover (`handover_photos.dart`) and as sealed
/// files of their own through an encrypted shared folder
/// (`folder_photos.dart`, #376); the QR chain carries none.
///
/// Every picture is a new file, never an old one written over: the photo
/// index (`photo_content_index.dart`) knows a file's picture by its name.
class InventoryPhotoService {
  const InventoryPhotoService();

  /// The folder photos go in, under whichever support directory this
  /// copy uses. Public because resolving an old absolute path falls back
  /// to looking for the same file name in here.
  static const subdirectory = 'inventory_photos';

  /// Public because a handover writes the pictures it received straight
  /// into it, without going through the picker.
  Future<Directory> photosDirectory() => _photosDirectory();

  Future<Directory> _photosDirectory() async {
    final appDir = await appSupportDirectory();
    final dir = Directory(p.join(appDir.path, subdirectory));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Opens the platform's photo library/file picker. Returns the saved
  /// copy's local path, or `null` if the user cancelled.
  Future<String?> pickFromGallery() => _pick(ImageSource.gallery);

  /// Opens the camera. Works out of the box on iOS/Android; on macOS/
  /// Windows/Linux, `image_picker` throws a [StateError] for
  /// [ImageSource.camera] unless a platform camera delegate is separately
  /// wired up, which this app doesn't do (desktop already has a working
  /// camera capture path for barcodes via `mobile_scanner`, so this isn't
  /// needed there). Gate showing a "take photo" button behind
  /// `!Platform.isMacOS` (and similarly for other desktop platforms) until
  /// then — see [InventoryItemFormScreen].
  Future<String?> pickFromCamera() => _pick(ImageSource.camera);

  Future<String?> _pick(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2000,
      imageQuality: 85,
    );
    if (picked == null) return null;

    final dir = await _photosDirectory();
    final extension = p.extension(picked.path);
    final destination = p.join(
      dir.path,
      '${const Uuid().v4()}${extension.isEmpty ? '.jpg' : extension}',
    );
    // Read and written rather than copied: the copy in the app's folder is
    // the one that is sealed, and the picker's own stays where it was.
    await const PhotoVault().write(
      File(destination),
      await File(picked.path).readAsBytes(),
    );
    // The picker's own copy is in the clear, and on the phones it stayed
    // in the app's temporary folder for good (#325).
    await deletePickerCopy(picked.path);
    // Written down relative to the data folder where there is one, so a
    // photo carried on the same disk is still found when the disk comes
    // up under another letter.
    return storeLocation(destination);
  }

  /// Writes edited bytes as a new photo and returns its path.
  ///
  /// A new file rather than the one it came from: the caller only deletes
  /// the original once this has returned, so a write that fails part-way
  /// cannot leave the item pointing at half a picture.
  Future<String> saveBytes(Uint8List bytes) async {
    final dir = await _photosDirectory();
    final destination = p.join(dir.path, '${const Uuid().v4()}.jpg');
    await const PhotoVault().write(File(destination), bytes);
    return storeLocation(destination);
  }

  /// Best-effort delete of a photo that's no longer referenced (replaced or
  /// removed from an item). Failures are ignored — a stray file on disk is
  /// harmless.
  Future<void> delete(String? path) async {
    if (path == null) return;
    try {
      await File(resolvePhotoPath(path)).delete();
    } catch (_) {
      // Already gone, or some other benign issue — nothing to do.
    }
  }

  /// The stored path as a file on this machine.
  ///
  /// An installed copy uses the path as it stands. A carried copy keeps
  /// its pictures in its own folder: a path written down relative to it
  /// resolves against it, and any other is looked for there by name. That
  /// other path is the one a household taken over onto the carried copy
  /// brought along, and it names the installation's own picture. Used as
  /// it stood, the carried copy read that installation's file whenever it
  /// was on the same computer, and deleted it with its household (#392).
  static String resolvePhotoPath(String stored) {
    final located = readLocation(stored);
    final folder = photoDirectoryPath;
    if (folder == null || p.isWithin(folder, located)) return located;
    return p.join(folder, p.basename(located));
  }

  /// Where this copy keeps photos, once that is known.
  ///
  /// Null for an installed copy, where stored paths are already right and
  /// no fallback is needed.
  static String? get photoDirectoryPath {
    final root = portableSupportDirectory;
    return root == null ? null : p.join(root.path, subdirectory);
  }
}

/// Deletes the pictures of every inventory item and possession in
/// [householdId], and returns how many files went.
///
/// For the two places that delete a household's rows — "reset household"
/// and "replace" on the way into another one. Deleting the rows alone
/// left the pictures behind: no longer shown anywhere, no longer in any
/// backup, and still on the disk. Among them the possessions list, which
/// exists to photograph valuables with their serial numbers.
///
/// Called before the rows go, because the rows are the only record of
/// which files belonged to the household.
Future<int> deleteHouseholdPhotos(
  AppDatabase db, {
  required String householdId,
}) async {
  final paths = [
    for (final row in await db.inventoryItemsForSync(householdId))
      ...row.photoPaths,
    for (final row in await db.possessionsForSync(householdId)) ?row.photoPath,
  ];
  var deleted = 0;
  for (final stored in paths) {
    if (stored.isEmpty) continue;
    try {
      await File(InventoryPhotoService.resolvePhotoPath(stored)).delete();
      deleted++;
    } on FileSystemException {
      // Already gone. The point is that it is not there afterwards.
    }
  }
  return deleted;
}

/// Work on the household's picture files that [deletePhotosOfDeletedRows]
/// must not run beside (#341): a handover or a restore taking pictures in,
/// a shared folder exchanging them.
///
/// Any number of those at once, as before; the clean-up waits until none
/// is under way and holds back any that starts while it runs. Not any
/// that starts while it only waits: a folder run can take minutes on a
/// slow cloud, and a handover must not queue behind it. A clean-up
/// that took a deleted row's file for nobody's, while a handover pointed a
/// row that had just come back to life at that same file, would take the
/// picture from under it.
abstract final class PhotoFileWork {
  static int _active = 0;
  static Completer<void>? _idle;
  static Future<void>? _sweeping;

  /// Runs [work] beside any other, but never beside [alone].
  static Future<T> share<T>(Future<T> Function() work) async {
    for (var sweeping = _sweeping; sweeping != null; sweeping = _sweeping) {
      await sweeping;
    }
    _active++;
    try {
      return await work();
    } finally {
      _active--;
      if (_active == 0) {
        final idle = _idle;
        _idle = null;
        idle?.complete();
      }
    }
  }

  /// Runs [work] once no other picture work is under way, and keeps what
  /// starts meanwhile waiting until it is done.
  static Future<T> alone<T>(Future<T> Function() work) async {
    while (true) {
      final sweeping = _sweeping;
      if (sweeping != null) {
        await sweeping;
      } else if (_active > 0) {
        await (_idle ??= Completer<void>()).future;
      } else {
        break;
      }
    }
    final done = Completer<void>();
    _sweeping = done.future;
    try {
      return await work();
    } finally {
      _sweeping = null;
      done.complete();
    }
  }
}

/// Deletes the picture files that only deleted rows still name, and
/// empties those rows' places. Answers how many files went (#341).
///
/// A deleted row kept its pictures: no screen showed them, but every
/// handover and every backup carried them, inside the handover's budget,
/// and nothing ever removed them. Nothing carries them any more, and this
/// runs once at start, when no undo can still be waiting for them. A file
/// goes only when no live row of any household here names it, and the
/// row's place is emptied in the same transaction, so a row that comes
/// back to life later starts without a picture and gets it again from the
/// next handover or folder run. Beside no other picture work
/// ([PhotoFileWork]).
Future<int> deletePhotosOfDeletedRows(AppDatabase db) =>
    PhotoFileWork.alone(() async {
      final gone = await db.transaction(() async {
        final items = await db.select(db.inventoryItems).get();
        final owned = await db.select(db.possessions).get();
        final live = {
          for (final row in items)
            if (row.deletedAt == null)
              for (final path in row.photoPaths)
                InventoryPhotoService.resolvePhotoPath(path),
          for (final row in owned)
            if (row.deletedAt == null)
              if (row.photoPath case final path? when path.isNotEmpty)
                InventoryPhotoService.resolvePhotoPath(path),
        };
        final files = <String>{};
        for (final row in items) {
          if (row.deletedAt == null) continue;
          for (final (slot, path) in [
            row.photoPath,
            row.secondPhotoPath,
            row.thirdPhotoPath,
          ].indexed) {
            if (path == null || path.isEmpty) continue;
            await db.setInventoryPhotoPath(
              householdId: row.householdId,
              clientId: row.clientId,
              photoPath: null,
              slot: slot,
              onlyIf: Value(path),
            );
            files.add(InventoryPhotoService.resolvePhotoPath(path));
          }
        }
        for (final row in owned) {
          final path = row.photoPath;
          if (row.deletedAt == null || path == null || path.isEmpty) continue;
          await db.setPossessionPhotoPath(
            householdId: row.householdId,
            clientId: row.clientId,
            photoPath: null,
            onlyIf: Value(path),
          );
          files.add(InventoryPhotoService.resolvePhotoPath(path));
        }
        return files.difference(live);
      });

      var deleted = 0;
      for (final file in gone) {
        try {
          await File(file).delete();
          deleted++;
        } on FileSystemException {
          // Already gone.
        }
      }
      return deleted;
    });
