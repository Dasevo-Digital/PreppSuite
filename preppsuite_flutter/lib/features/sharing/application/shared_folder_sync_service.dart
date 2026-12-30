import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:cryptography/cryptography.dart' show Sha256;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../local_db/database.dart';
import '../../inventory/application/inventory_numbers.dart';
import '../../inventory/application/inventory_photo_service.dart';
import '../../inventory/application/photo_content_index.dart';
import 'carried_settings.dart';
import 'device_snapshot.dart';
import 'folder_photos.dart';
import 'health_data.dart';
import 'snapshot_exchange.dart';
import 'settings_sync.dart';
import 'settings_sync_store.dart';
import 'folder_crypto.dart';
import 'household_file.dart';
import 'sync_folder.dart';

/// Why a sync could not be completed. Null means it was.
enum SharedFolderSyncError {
  /// The folder is gone, or the app may no longer write to it — an
  /// external drive that was unplugged, or an Android path the picker
  /// handed over without the permission to use it.
  unwritable,

  /// The folder now names a different household than the one this device
  /// belongs to — someone replaced `household.json`, or restored the
  /// folder from another household's backup. Nothing is merged: the two
  /// sets of rows are unrelated and mixing them cannot be undone.
  differentHousehold,

  /// A newer version of PreppSuite owns this folder. Writing an older
  /// shape over it could drop fields this app does not know about, so it
  /// does nothing at all.
  unsupportedVersion,

  /// The folder is encrypted and this device holds no key for it, or one
  /// that no longer opens it. Nothing is read and nothing is written:
  /// publishing a plaintext file into an encrypted folder would undo the
  /// encryption for every row this device owns.
  locked,

  /// Previously encrypted metadata is missing or has been downgraded.
  encryptionChanged,

  /// A row of this household holds a number that cannot travel -- a
  /// negative amount, a figure past every limit, kept from an older
  /// version and editable on purpose. This device's file is not written
  /// until it is corrected; the others' are still read. Retrying changes
  /// nothing, so it is not [failed] (#397): that said "the next attempt
  /// runs on its own" every two minutes, while nothing of this device
  /// reached the others. [SharedFolderSyncResult.cause] says which rows.
  invalidRows,

  /// The folder could be reached but something failed while reading or
  /// writing. Worth retrying; the next run does.
  failed,
}

class SharedFolderSyncResult {
  const SharedFolderSyncResult({
    this.received = 0,
    this.devicesSeen = 0,
    this.published = false,
    this.photos = const FolderPhotoResult(),
    this.plainDevices = const [],
    this.error,
    this.cause,
  });

  /// The other devices whose file in this sealed folder is still in plain
  /// text (#342): left by a device that no longer takes part or has no
  /// password yet, and readable by anyone who can see the folder. The
  /// card said "only sealed files" all the same. Empty in a plain folder.
  final List<String> plainDevices;

  /// What stopped the run, where it says more than [error] can: the rows
  /// behind [SharedFolderSyncError.invalidRows], for `describeError`.
  final Object? cause;

  /// What happened to the pictures (#376); nothing in a plain folder.
  final FolderPhotoResult photos;

  /// Rows that were actually applied — newer than what was stored here.
  final int received;

  /// How many devices have a snapshot in the folder, this one included.
  final int devicesSeen;

  /// Whether this device wrote its own snapshot during this run.
  final bool published;

  final SharedFolderSyncError? error;

  bool get succeeded => error == null;
}

/// Whether the household [householdId] can be read out of [folder] here:
/// true when no device has written there yet, or when at least one
/// device's file opens and is that household's (#313).
///
/// Asked before "replace" discards this device's own rows for that
/// household. A sealed folder joined without the password used to delete
/// them first and stop at `locked` afterwards, and whoever did not know
/// the password had neither household any more. [key] is the folder's key
/// where [sealed]; a plain file in a sealed folder does not count, for
/// the reason [SharedFolderSyncService.sync] never reads one.
Future<bool> folderHouseholdReadable(
  SyncFolder folder, {
  required String householdId,
  required bool sealed,
  FolderKey? key,
}) async {
  final deviceIds = await folder.listDeviceIds();
  if (deviceIds.isEmpty) return true;
  for (final id in deviceIds) {
    try {
      final raw = await folder.readDeviceFile(id);
      if (raw == null) continue;
      final String? opened;
      if (looksEncrypted(raw)) {
        opened = key == null ? null : await decryptFromFolder(raw, key);
      } else {
        opened = sealed ? null : raw;
      }
      if (opened == null) continue;
      if (DeviceSnapshot.decode(opened)?.householdId == householdId) {
        return true;
      }
    } on Object {
      // That file, not the answer: the next one may open.
    }
  }
  return false;
}

/// Deletes the other devices' files in plain text from [folder], and
/// answers how many went (#342).
///
/// What a device leaves behind from before the folder was sealed, or
/// writes while it has no password: the others no longer read it, and
/// anybody who can see the folder still can -- the household's rows,
/// emergency cards included. Only in a sealed folder, only another
/// device's file and only while it is still plain when it is looked at
/// again: a device that has been given the password in the meantime has
/// written its file sealed under the same name. A device still taking
/// part loses nothing by it; its rows are in its own database and go
/// back into the folder sealed once it has the password.
Future<int> deletePlainDeviceFiles(
  SyncFolder folder, {
  required String ownDeviceId,
}) async {
  final raw = await folder.readHouseholdFile();
  final identity = raw == null ? null : HouseholdFile.decode(raw);
  if (identity == null || !identity.isEncrypted) return 0;
  var deleted = 0;
  for (final id in await folder.listDeviceIds()) {
    if (id == ownDeviceId) continue;
    final contents = await folder.readDeviceFile(id);
    if (contents == null || looksEncrypted(contents)) continue;
    if (await folder.deleteDeviceFile(id)) deleted++;
  }
  return deleted;
}

/// Merges a household's data through a folder that several devices can
/// see.
///
/// The whole protocol is: read every other device's snapshot, keep the
/// newer of each row, then write our own. There is no locking, no
/// handshake and no ordering requirement — two devices syncing at the same
/// instant write different files, and whichever reads last simply sees
/// more. That is deliberate. Anything cleverer would need the devices to
/// be online at the same time, which is the one thing a folder cannot
/// promise.
///
/// Free of Riverpod and of `dart:io` so the merge can be tested against an
/// in-memory folder.
class SharedFolderSyncService {
  SharedFolderSyncService({
    required AppDatabase database,
    required this._folder,
    required this.deviceId,
    required this.identity,
    this.key,
    this.republish = false,
    this.requireEncryption = false,
    this.onEncryptedFolder,
    this.checkWritable = true,
    PhotoContentIndex? photoIndex,
    this._photosDirectory,
  }) : _db = database,
       _photoIndex = photoIndex ?? PhotoContentIndex.instance;

  /// Which picture each photo file here holds (#376).
  final PhotoContentIndex _photoIndex;

  /// Where pictures that arrive are put; null for the app's own folder.
  /// A test hands in a temporary one.
  final Directory? _photosDirectory;

  final AppDatabase _db;
  final SyncFolder _folder;

  /// This device's file name in the folder — the one file it writes.
  final String deviceId;

  /// Who this device thinks the folder belongs to. Checked against what
  /// is actually there on every run, and written back if it has gone
  /// missing.
  final HouseholdFile identity;

  /// The folder's key, if this device has unlocked it.
  ///
  /// Null for a plain folder, and null for an encrypted one this device
  /// has not been given the passphrase for — the second case is the
  /// [SharedFolderSyncError.locked] one.
  final FolderKey? key;

  /// Writes this device's file even when nothing changed.
  ///
  /// For the run straight after encryption is switched on: this device's
  /// existing file is still in the clear, and nothing about the rows in it
  /// is dirty, so the ordinary rule would leave the plaintext lying there
  /// beside the sealed ones.
  final bool republish;

  /// Whether the run first asks the folder if it can be written to.
  ///
  /// For a folder on disk that means writing a file into it and deleting
  /// it again, and every run did, every two minutes (#317): the cloud
  /// engine took it for a change and woke on every device, which is what
  /// the quiet run is there to avoid. The controller asks for it on the
  /// first run with a folder and after a run that failed.
  final bool checkWritable;
  final bool requireEncryption;
  final Future<void> Function()? onEncryptedFolder;

  bool get _mustRemainEncrypted =>
      requireEncryption ||
      key != null ||
      identity.isEncrypted ||
      (_folderIdentity?.isEncrypted ?? false);

  String get householdId => identity.householdId;

  /// What the folder itself says, which outranks [identity].
  ///
  /// A second device can turn encryption on while this one is running;
  /// the file in the folder is the truth about that, not the copy this
  /// device started with.
  HouseholdFile? _folderIdentity;

  /// Named so the "last synced" line in settings has something to read.
  static const syncStateEntity = 'sharedFolder';

  /// Each other device's file as it was when its rows last went in here,
  /// beside how many rows the household had then -- per database, so a
  /// database opened afresh reads everything again.
  ///
  /// The folder is read every two minutes, and every file in it used to
  /// be decrypted, decoded and merged row by row each time, unchanged or
  /// not: in pure Dart and on the interface's isolate, some 80 ms a
  /// megabyte for the decryption alone (#254). A file exactly as it was,
  /// into a household that has lost no rows since, has nothing new to
  /// give. Kept in memory only, so every start of the app reads it all
  /// once.
  ///
  /// Beside it, whether the device that wrote the file can read a packed
  /// one (#500), which is asked of every file on every run.
  static final _applied =
      Expando<
        Map<String, ({int length, int hash, int rows, bool readsPacked})>
      >();

  /// This device's own files in the clear, by length and hash, that were
  /// read once and hold nothing that belongs in a sealed folder only --
  /// per database, like [_applied], so that the check below decodes a file
  /// once and not every run.
  static final _nothingHeldBack = Expando<Set<(int, int)>>();

  /// Whether [raw], this device's own file in a folder in the clear, has to
  /// be written again as it is: because it still holds what goes into a
  /// sealed folder only, health data (#428) or an exact place (#498), or
  /// because it does not read.
  ///
  /// What a version before those wrote there: every card, every medicine
  /// and the address of the heavy rain check, in plain text. Nothing else
  /// would make this device write its file again -- the rows are clean,
  /// and what it holds back does not count -- so the file stayed as it
  /// was, in iCloud Drive as often as not, until somebody changed
  /// something.
  ///
  /// The other reason is half a file (#551): a phone that died while
  /// writing, after taking in nothing but other devices' changes, has
  /// nothing to say afterwards, and left the others with that half until
  /// somebody changed something. Everything
  /// that was in it is in this database, or the file would have been read
  /// at the start of the run.
  bool _mustNotStay(String raw) {
    final known = _nothingHeldBack[_db] ??= {};
    final print = (raw.length, raw.hashCode);
    if (known.contains(print)) return false;
    final snapshot = DeviceSnapshot.decode(raw);
    if (snapshot == null) return true;
    final holds =
        snapshot.householdMembers.isNotEmpty ||
        snapshot.inventoryItems.any(inventoryJsonIsHealthData) ||
        snapshot.settings.keys.any(exactPlaceSettings.contains);
    if (!holds) known.add(print);
    return holds;
  }

  /// This device's own sealed files, by length and hash, known to say that
  /// this device reads packed files (#500) -- per database, like
  /// [_nothingHeldBack], and filled as a file is written, so that only the
  /// first run of the app has to open its own file to see.
  static final _saysItReadsPacked = Expando<Set<(int, int)>>();

  /// Whether [raw], this device's own sealed and unpacked file, does not
  /// say yet that this device reads packed ones (#500).
  ///
  /// What a version up to 3.1.0 wrote. Without a reason of its own this
  /// device would not write the file again until something changed, and the
  /// others would go on writing theirs unpacked for it. A file that cannot
  /// be opened is left to the rules for that.
  Future<bool> _hidesThatItReadsPacked(String raw) async {
    final known = _saysItReadsPacked[_db] ??= {};
    final print = (raw.length, raw.hashCode);
    if (known.contains(print)) return false;
    final opened = await _open(raw);
    final snapshot = opened == null ? null : DeviceSnapshot.decode(opened);
    if (snapshot == null) return false;
    if (!snapshot.reads.contains(folderGzip)) return true;
    known.add(print);
    return false;
  }

  Future<SharedFolderSyncResult> sync() async {
    try {
      if (checkWritable && !await _folder.isWritable()) {
        return const SharedFolderSyncResult(
          error: SharedFolderSyncError.unwritable,
        );
      }

      final identityError = await _checkIdentity();
      if (identityError != null) {
        return SharedFolderSyncResult(error: identityError);
      }

      // What this device holds of the pictures, before anybody else's list
      // is read (#376): a list that knows nothing of a picture here must
      // meet this device's own, not take its place.
      final listsFilled = await _fillPhotoLists();

      final deviceIds = await _folder.listDeviceIds();
      var received = 0;
      var foreignFiles = 0;
      var skippedFiles = 0;
      final plainDevices = <String>[];
      final readers = _PackedReaders();

      // Our own file can only contain what we already have, once this
      // database has written it. Until then it may be all that is left: a
      // key lost and "start over", the folder as the household's only copy.
      // The id survives that, and the file used to be skipped here and
      // replaced at the end of the run by an empty one (#311).
      final ownFileKnown = await _db.lastPulledAt(_publishedEntity) != null;
      var ownFileUnread = false;

      for (final id in deviceIds) {
        final own = id == deviceId;
        if (own && ownFileKnown) continue;

        final raw = await _folder.readDeviceFile(id);
        final applied = _applied[_db] ??= {};
        final memo = '$householdId/$id';
        final before = applied[memo];
        // A plain file in a sealed folder is never read. Anybody who can
        // write to the folder — the cloud provider, a Syncthing peer —
        // could otherwise put rows and tombstones into every device
        // without knowing the passphrase, and this device would publish
        // them onwards under the seal. A device not switched over yet
        // loses nothing by it: its rows wait in its own database, and
        // its first run after unlocking replaces the plain file (see
        // [_publishIfNeeded]). Not counted as skipped, either: a folder
        // whose other devices have not caught up yet is not one this
        // version cannot read.
        if (raw != null && _sealing && !looksEncrypted(raw)) {
          ownFileUnread = ownFileUnread || own;
          if (!own) {
            plainDevices.add(id);
            // Not read, so not believed either. Known only from before:
            // a sealed file cut short on its way looks like a plain one.
            readers.add(before?.readsPacked);
          }
          continue;
        }

        if (!own) foreignFiles++;

        if (raw != null &&
            before != null &&
            before.length == raw.length &&
            before.hash == raw.hashCode &&
            before.rows == await _db.householdRowCount(householdId)) {
          if (!own) readers.add(before.readsPacked);
          continue;
        }

        final opened = raw == null ? null : await _open(raw);
        final snapshot = opened == null ? null : DeviceSnapshot.decode(opened);
        if (snapshot == null) {
          // Damaged, half-downloaded, written by a newer version, or
          // sealed under a key this device does not hold. All of them
          // mean the same thing here: leave it alone and try again.
          if (own) {
            ownFileUnread = true;
          } else {
            skippedFiles++;
            // As it was when it could last be read, if ever: a download
            // under way is no reason to write the next file unpacked.
            readers.add(before?.readsPacked);
          }
          continue;
        }
        final readsPacked = snapshot.reads.contains(folderGzip);
        if (!own) readers.add(readsPacked);
        if (snapshot.householdId != householdId) continue;

        // Health data (#428) and exact places (#498) only out of a sealed
        // file: one in the clear may still carry them from an older
        // version, which wrote them there.
        received += await _apply(
          snapshot,
          sealed: raw != null && looksEncrypted(raw),
        );
        applied[memo] = (
          length: raw!.length,
          hash: raw.hashCode,
          rows: await _db.householdRowCount(householdId),
          readsPacked: readsPacked,
        );
      }

      // The pictures (#376), before this device writes its own file: a
      // picture is in the folder before the file that names it.
      final pictures = await _photoSync();
      final photos = await _exchangePhotos(pictures);

      final beforePublishError = await _checkIdentity();
      if (beforePublishError != null) {
        return SharedFolderSyncResult(
          received: received,
          photos: photos,
          error: beforePublishError,
        );
      }
      final ourFile = deviceIds.contains(deviceId)
          ? await _folder.readDeviceFile(deviceId)
          : null;
      // A database with nothing in it has nothing to say, and a file of
      // ours it could not read may be a download still under way. Writing
      // would turn that into an empty file for good; waiting costs nothing,
      // because the first row here lifts this.
      final holdsBack =
          ownFileUnread && await _db.householdRowCount(householdId) == 0;
      final ourSealed = _sealing && ourFile != null ? ourFile : null;
      final ourEnvelope = ourSealed == null ? null : readEnvelope(ourSealed);
      final published =
          !holdsBack &&
          await _publishIfNeeded(
            ownFileWasKnown: ownFileKnown,
            learnedSomething: received > 0 || listsFilled > 0,
            ourFileExists: ourFile != null,
            ourFileIsPlain: ourSealed != null && ourEnvelope == null,
            ourFileMustNotStay:
                !_sealing &&
                ourFile != null &&
                !looksEncrypted(ourFile) &&
                _mustNotStay(ourFile),
            // Packed, and a device of an older version is there, or has
            // come back: it reads nothing of this until it is unpacked.
            ourFileShutsOut: ourEnvelope?.zip != null && readers.someCannot,
            ourFileHidesReading:
                ourEnvelope != null &&
                ourEnvelope.zip == null &&
                await _hidesThatItReadsPacked(ourSealed!),
            packed: _sealing && readers.allCan,
          );

      // Only after a run that read every file in the folder. A file still
      // downloading may hold the rows that name a picture, and this device
      // would take it out from under them.
      if (pictures != null && skippedFiles == 0 && !ownFileUnread) {
        await _cleanUpPhotos(pictures);
      }

      await _db.setLastPulledAt(syncStateEntity, DateTime.now().toUtc());

      return SharedFolderSyncResult(
        received: received,
        devicesSeen: {...deviceIds, if (published) deviceId}.length,
        published: published,
        photos: photos,
        plainDevices: plainDevices,
        // Only when *every* other device's file was unreadable. One
        // skipped file among several is a download in progress; all of
        // them is a folder this version cannot read.
        error: foreignFiles > 0 && skippedFiles == foreignFiles
            ? SharedFolderSyncError.unsupportedVersion
            : null,
      );
    } on InvalidInventoryNumbers catch (error) {
      // Publishing reads the household first, and a row that cannot
      // travel stops it -- with its name, which is what the card shows.
      return SharedFolderSyncResult(
        error: SharedFolderSyncError.invalidRows,
        cause: error,
      );
    } catch (error, stack) {
      // A folder mid-download, a file the sync engine is holding open, a
      // disk that filled up. None of it is worth losing the app over: the
      // local database is untouched and the next run tries again.
      //
      // Logged, though: a programming error lands here too, and from the
      // outside it is indistinguishable from a busy disk.
      developer.log(
        'shared folder sync failed',
        name: 'preppsuite.sharing',
        error: error,
        stackTrace: stack,
      );
      return const SharedFolderSyncResult(
        error: SharedFolderSyncError.failed,
      );
    }
  }

  /// Writes down the pictures this device holds; see [fillSeenPhotoLists].
  /// A failure costs the lists, never the rows.
  Future<int> _fillPhotoLists() async {
    try {
      return await fillSeenPhotoLists(
        _db,
        householdId: householdId,
        index: _photoIndex,
      );
    } on Object catch (error, stack) {
      _logPhotos('picture lists could not be filled', error, stack);
      return 0;
    }
  }

  /// The pictures' half of this run, or null where there is none: a plain
  /// folder, or one that cannot hold pictures.
  Future<FolderPhotoSync?> _photoSync() async {
    final folder = _folder;
    final folderKey = key;
    if (!_sealing || folderKey == null || folder is! SyncPhotoFolder) {
      return null;
    }
    return FolderPhotoSync(
      database: _db,
      folder: folder as SyncPhotoFolder,
      key: folderKey,
      deviceId: deviceId,
      householdId: householdId,
      index: _photoIndex,
      photosDirectory: _photosDirectory,
    );
  }

  Future<FolderPhotoResult> _exchangePhotos(FolderPhotoSync? pictures) async {
    if (pictures == null) return const FolderPhotoResult();
    try {
      return await PhotoFileWork.share(pictures.exchange);
    } on Object catch (error, stack) {
      _logPhotos('pictures could not be exchanged', error, stack);
      return const FolderPhotoResult();
    }
  }

  Future<void> _cleanUpPhotos(FolderPhotoSync pictures) async {
    try {
      await PhotoFileWork.share(pictures.cleanUp);
    } on Object catch (error, stack) {
      _logPhotos('pictures could not be cleaned up', error, stack);
    }
  }

  static void _logPhotos(String message, Object error, StackTrace stack) =>
      developer.log(
        message,
        name: 'preppsuite.sharing',
        error: error,
        stackTrace: stack,
      );

  /// Confirms the folder still belongs to this household, restoring the
  /// identity file if it has been lost.
  ///
  /// Restoring matters more than it looks: without `household.json` the
  /// next device to pick this folder would treat it as empty and start a
  /// second household in it, and the two would sit side by side forever
  /// without ever merging.
  Future<SharedFolderSyncError?> _checkIdentity() async {
    final raw = await _folder.readHouseholdFile();
    if (raw == null) {
      if (_mustRemainEncrypted) return SharedFolderSyncError.encryptionChanged;
      await _folder.writeHouseholdFile(identity.encode());
      return null;
    }

    final stored = HouseholdFile.decode(raw);
    if (stored == null) return SharedFolderSyncError.unsupportedVersion;
    if (stored.householdId != householdId) {
      return SharedFolderSyncError.differentHousehold;
    }

    if (!stored.isEncrypted && _mustRemainEncrypted) {
      return SharedFolderSyncError.encryptionChanged;
    }
    _folderIdentity = stored;
    if (stored.isEncrypted) {
      await onEncryptedFolder?.call();
      final folderKey = key;
      if (folderKey == null ||
          !await checkFolderKey(folderKey, stored.check!)) {
        return SharedFolderSyncError.locked;
      }
      if (!stored.nameIsSealed) await _sealName(raw, stored, folderKey);
    }
    return null;
  }

  /// Seals the household's name in a sealed folder that still has it in
  /// plain text (#342), as a version before this wrote it. The same file
  /// with the same salt and check, so every device keeps its key; any of
  /// them that holds the key may do it, and the result is the same.
  /// Only over the file exactly as [raw] read it: whatever has been
  /// written there since -- by a device, or by somebody turning the
  /// folder back to plain -- is not written over, and the run's own check
  /// deals with it. A write that fails is tried again on the next run.
  Future<void> _sealName(
    String raw,
    HouseholdFile stored,
    FolderKey key,
  ) async {
    try {
      final sealed = await stored.withNameSealed(key);
      if (await _folder.readHouseholdFile() != raw) return;
      await _folder.writeHouseholdFile(sealed.encode());
      _folderIdentity = sealed;
    } on Object catch (error, stack) {
      developer.log(
        'the household name could not be sealed',
        name: 'preppsuite.sharing',
        error: error,
        stackTrace: stack,
      );
    }
  }

  /// Set once this database has published to the folder as this device.
  String get _publishedEntity => 'sharedFolderVersion2:$householdId:$deviceId';

  /// Whether this run has to seal what it writes.
  bool get _sealing => (_folderIdentity ?? identity).isEncrypted;

  /// Opens a file from the folder.
  ///
  /// A plain file only reaches here in a plain folder; [sync] drops the
  /// plain ones from a sealed folder before they get this far.
  Future<String?> _open(String raw) async {
    if (!looksEncrypted(raw)) return raw;
    final folderKey = key;
    if (folderKey == null) return null;
    return decryptFromFolder(raw, folderKey);
  }

  /// Rows first, settings after. The rows are the payload; a setting
  /// that could not be stored must never cost them.
  ///
  /// The health data of a file that was not [sealed] stays out, and so
  /// does any row that is health data here (#428): see
  /// [applyHouseholdSnapshot]. So do the exact places of such a file
  /// (#498): this device's own hold, whatever the stamps say.
  Future<int> _apply(DeviceSnapshot snapshot, {required bool sealed}) async {
    final rows = await applyHouseholdSnapshot(
      _db,
      snapshot,
      passOn: false,
      healthData: sealed,
    );
    await applySyncedSettings(
      sealed ? snapshot.settings : withoutExactPlaces(snapshot.settings),
    );
    return rows;
  }

  /// Writes this device's snapshot, unless there is demonstrably nothing
  /// to say.
  ///
  /// Rewriting an identical file would be harmless locally but not
  /// remotely: every write wakes the sync engine, which uploads the file
  /// and wakes every other device. Staying quiet when nothing changed is
  /// what keeps a household of four from generating constant traffic.
  ///
  /// Republishing rows we only just learned about is on purpose. It means
  /// every device carries the whole household, so losing one device — or
  /// simply never turning it on again — costs nothing.
  ///
  /// A plain file of our own in a sealed folder is always replaced. It is
  /// what a device leaves behind from before encryption was switched on,
  /// and since the others no longer read plain files, the rows in it
  /// reach nobody until it is.
  ///
  /// So is a file of our own in a folder in the clear that still holds
  /// health data (#428) or an exact place (#498), written by a version
  /// before that left it out: it lies in plain text where the folder lies
  /// until it is rewritten.
  ///
  /// In a sealed folder the file is written [packed] once every other
  /// device there reads that (#500), and only from the next write on. The
  /// other way round does not wait: a packed file that a device of an older
  /// version cannot open is written unpacked at once.
  Future<bool> _publishIfNeeded({
    required bool ownFileWasKnown,
    required bool learnedSomething,
    required bool ourFileExists,
    required bool ourFileIsPlain,
    required bool ourFileMustNotStay,
    required bool ourFileShutsOut,
    required bool ourFileHidesReading,
    required bool packed,
  }) async {
    // Re-offer clean rows once after upgrading the conflict rule. The old
    // second-granularity acknowledgement could mark an unpublished edit
    // clean, so dirty alone cannot recover every existing installation.
    final needsRepair = await _db.lastPulledAt(_publishedEntity) == null;

    // The mark was there when this run began, which is why our own file
    // was not read, and it has gone since: the household was deleted under
    // a run already under way (#336). Writing now would put the empty
    // database over what may be the only copy. The next run reads the file
    // first, because the mark is gone.
    if (needsRepair && ownFileWasKnown) return false;

    // The settings, stamped, read before deciding: a station changed here
    // is something to say even when no row moved. Until #253 they were
    // read only once a row had already decided it, and a changed setting
    // on its own reached no other device -- not even on "sync now".
    //
    // In a folder in the clear without the exact places (#498), and left
    // out before the fingerprint: a new heavy rain check is nothing to
    // say there.
    final sealing = _sealing;
    final stamped = await readSyncedSettings();
    final settings = sealing ? stamped : withoutExactPlaces(stamped);
    final settingsPrint = await _settingsFingerprint(settings);
    final settingsKey = '$_settingsPublishedPrefix$householdId.$deviceId';
    final settingsChanged =
        await _publishedSettings(settingsKey, orElse: settingsPrint) !=
        settingsPrint;

    if (!republish &&
        !ourFileIsPlain &&
        !ourFileMustNotStay &&
        !ourFileShutsOut &&
        !ourFileHidesReading &&
        !needsRepair &&
        !learnedSomething &&
        ourFileExists &&
        !settingsChanged &&
        !await _hasUnpublishedRows(healthData: sealing)) {
      return false;
    }

    // The snapshot stamps itself; that stamp is informational only, since
    // acknowledgement below uses each included row's own version rather
    // than any wall-clock instant.
    final snapshot = await readHouseholdSnapshot(
      _db,
      deviceId: deviceId,
      householdId: householdId,
      // What turns "the settings came over once at setup" into "the
      // settings stay in step": a station changed on the telephone is
      // published on the next round and reaches the desktop on its own.
      settings: settings,
      // Said by every sealed file, packed or not (#500).
      reads: sealing ? const {folderGzip} : const {},
    );

    final folderKey = key;
    // Belt and braces against publishing in the clear: the run is already
    // stopped with `locked` when the folder is sealed and no key is held,
    // and this refuses to write rather than fall back if that ever fails.
    if (sealing && folderKey == null) return false;
    final written = sealing
        ? snapshot
        // No pictures go into a plain folder, and so no hashes of them
        // either (#376): with a copy of a picture, anybody who can read
        // the folder could confirm it is in this household. No health
        // data either (#428): the emergency cards and the medicines
        // somebody takes wait here until the folder is sealed, and the
        // first sealed run writes them, as it writes everything.
        : snapshot.withoutPhotoLists().withoutHealthData();
    final contents = sealing
        ? await encryptForFolder(written.encode(), folderKey!, packed: packed)
        : written.encode();
    await _folder.writeDeviceFile(deviceId, contents);
    if (sealing) {
      (_saysItReadsPacked[_db] ??= {}).add((
        contents.length,
        contents.hashCode,
      ));
    }
    // What went into the file, and nothing else: a row left out stays
    // dirty, as the rule for acknowledging says.
    List<PublishedRow> versions(List<Map<String, Object?>> rows) => [
      for (final row in rows)
        (
          clientId: row['clientId'] as String,
          updatedAt: asUtcDate(row['updatedAt'])!,
        ),
    ];
    await _db.markHouseholdPublished(
      householdId,
      inventory: versions(written.inventoryItems),
      templates: versions(written.checklistTemplates),
      items: versions(written.checklistItems),
      budget: versions(written.budgetEntries),
      plans: versions(written.householdPlans),
      members: versions(written.householdMembers),
      owned: versions(written.possessions),
      offers: versions(written.neighbourOffers),
      reviews: versions(written.reviewConfirmations),
    );
    await _db.setLastPulledAt(_publishedEntity, DateTime.now().toUtc());
    await _rememberPublishedSettings(settingsKey, settingsPrint);
    return true;
  }

  /// A digest of [settings] as they travel, never the values: some of them
  /// are kept encrypted on this device, and this lands in plain
  /// preferences.
  static Future<String> _settingsFingerprint(
    Map<String, StampedSetting> settings,
  ) async {
    final encoded = encodeStampedSettings(settings);
    final canonical = jsonEncode({
      for (final key in encoded.keys.toList()..sort()) key: encoded[key],
    });
    final digest = await Sha256().hash(utf8.encode(canonical));
    return base64Encode(digest.bytes);
  }

  /// What went out last time; null where nothing is known, which reads as
  /// changed. A preferences store that cannot be reached reads as
  /// unchanged instead: the rows decide then, as they always did.
  static Future<String?> _publishedSettings(
    String key, {
    required String orElse,
  }) async {
    try {
      return (await SharedPreferences.getInstance()).getString(key);
    } on Object {
      return orElse;
    }
  }

  static const _settingsPublishedPrefix = 'sharedFolderSettingsPublished.v1.';

  /// Forgets what went out of the settings last time, for every household
  /// this device was in (#535).
  static Future<void> forgetPublishedSettings() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().toList()) {
      if (key.startsWith(_settingsPublishedPrefix)) await prefs.remove(key);
    }
  }

  static Future<void> _rememberPublishedSettings(
    String key,
    String print,
  ) async {
    try {
      await (await SharedPreferences.getInstance()).setString(key, print);
    } on Object {
      // Published all the same; the next round publishes once more.
    }
  }

  /// Whether a row waits to be written that this folder would hold.
  ///
  /// Without [healthData], a folder in the clear (#428), health data is
  /// not counted: it stays dirty, because it was never written, and
  /// counted it would make every run write the same file again -- every
  /// two minutes, waking every device.
  Future<bool> _hasUnpublishedRows({required bool healthData}) async {
    bool travels(InventoryItem row) =>
        healthData || !inventoryItemIsHealthData(row);
    return (await _db.dirtyInventoryItems(householdId)).any(travels) ||
        (await _db.dirtyChecklistTemplates(householdId)).isNotEmpty ||
        (await _db.dirtyChecklistItems(householdId)).isNotEmpty ||
        (await _db.dirtyBudgetEntries(householdId)).isNotEmpty ||
        (await _db.dirtyHouseholdPlans(householdId)).isNotEmpty ||
        (healthData &&
            ((await _db.dirtyHouseholdMembers(householdId)).isNotEmpty ||
                (await _db.dirtyReviewConfirmations(
                  householdId,
                )).isNotEmpty)) ||
        (await _db.dirtyPossessions(householdId)).isNotEmpty ||
        (await _db.dirtyNeighbourOffers(householdId)).isNotEmpty;
  }
}

/// Whether the other devices of a sealed folder can read a packed file
/// (#500), gathered as a run reads theirs.
///
/// Three answers per device: it can, it cannot, or it is not known --
/// a file that did not open, or one in plain text. Not known is reason
/// enough not to pack, and no reason to write a packed file again.
class _PackedReaders {
  var _others = 0;
  var _can = 0;

  /// Whether a device is there that certainly cannot.
  bool someCannot = false;

  void add(bool? reads) {
    _others++;
    if (reads == true) _can++;
    if (reads == false) someCannot = true;
  }

  /// Whether every other device can. Not for a device alone in its folder:
  /// nobody downloads its file yet, and the next device to join may run an
  /// older version, which has to find something it can read.
  bool get allCan => _others > 0 && _can == _others;
}
