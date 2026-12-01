/// Turning encryption on for a shared folder, and unlocking one.
///
/// Both are rare, deliberate acts with consequences that cannot be taken
/// back, so neither happens as a side effect of a sync. See
/// `folder_crypto.dart` for what is actually protected and from whom.
library;

import 'folder_crypto.dart';
import '../../../core/bounded_input.dart';
import 'folder_key_store.dart';
import 'household_file.dart';
import 'sync_folder.dart';

/// The shortest passphrase this app will accept.
///
/// Twelve, because the file it guards is one an attacker can copy and
/// grind against offline for as long as they like. Argon2id at 64 MB
/// makes that expensive per guess; a short passphrase makes the number of
/// guesses small enough that it does not matter.
const minimumPassphraseLength = 12;

enum FolderEncryptionError {
  /// No `household.json`, so there is no folder to speak of yet.
  noFolder,

  /// The passphrase does not open this folder.
  wrongPassphrase,

  /// Shorter than [minimumPassphraseLength].
  tooShort,

  /// The folder is already encrypted; turning it on again would strand
  /// every device that holds the current key.
  alreadyEncrypted,

  /// Reading or writing the folder failed.
  failed,
}

class FolderEncryption {
  const FolderEncryption({
    required this._folder,
    this._keyStore = const FolderKeyStore(),
  });

  final SyncFolder _folder;
  final FolderKeyStore _keyStore;

  /// Switches the folder over and remembers the key on this device.
  ///
  /// The order matters. The key is stored before `household.json` is
  /// written, so a crash in between leaves a device that can still open
  /// what it wrote — the other way round would produce a folder marked
  /// encrypted that nobody holds a key for.
  ///
  /// A write that fails is taken back, though, as long as the folder is
  /// demonstrably still plain: a key with nothing sealed under it used to
  /// leave the household stuck, every sync stopping on a downgrade that
  /// never happened and every new attempt refused.
  Future<FolderEncryptionError?> enable({
    required String householdId,
    required String passphrase,
    CancellationToken? cancellation,
  }) async {
    if (passphrase.length < minimumPassphraseLength) {
      return FolderEncryptionError.tooShort;
    }

    try {
      final raw = await _folder.readHouseholdFile();
      if (raw == null) return FolderEncryptionError.noFolder;

      final stored = HouseholdFile.decode(raw);
      if (stored == null || stored.householdId != householdId) {
        return FolderEncryptionError.failed;
      }
      if (await _keyStore.requiresEncryption(householdId) &&
          !stored.isEncrypted) {
        return FolderEncryptionError.failed;
      }
      if (stored.isEncrypted) return FolderEncryptionError.alreadyEncrypted;

      final parameters = VaultParameters(salt: newSalt());
      final key = await deriveFolderKey(
        passphrase,
        parameters,
        cancellation: cancellation,
      );

      // The name sealed as well (#342): it stood in plain text beside
      // the sealed files.
      final sealed = (await HouseholdFile(
        householdId: stored.householdId,
        name: stored.name,
        countryCode: stored.countryCode,
        createdAt: stored.createdAt,
        vault: parameters,
        check: await buildCheckValue(key),
      ).withNameSealed(key)).encode();

      cancellation?.check();
      await _keyStore.write(householdId, key);
      try {
        await _folder.writeHouseholdFile(sealed);
      } on Object {
        await _withdrawIfStillPlain(householdId);
        return FolderEncryptionError.failed;
      }
      return null;
    } on Object {
      return FolderEncryptionError.failed;
    }
  }

  /// Founds an empty folder sealed, for a household that has been shared
  /// encrypted before.
  ///
  /// Such a household may not found a folder in the clear — that is the
  /// downgrade [FolderKeyStore.requiresEncryption] exists to stop — and
  /// it cannot reuse the key it may still hold: the folder needs a salt to
  /// derive it from, and the salt lived in the old folder's
  /// `household.json`. So a new folder takes a password, the way turning
  /// encryption on does, and every other device joins with it (#214).
  ///
  /// The key is stored before the file is written, as in [enable].
  Future<FolderEncryptionError?> found({
    required HouseholdFile identity,
    required String passphrase,
    CancellationToken? cancellation,
  }) async {
    if (passphrase.length < minimumPassphraseLength) {
      return FolderEncryptionError.tooShort;
    }

    try {
      // Somebody else may have founded it in the meantime. Writing over
      // their file would strand whoever holds that one's key.
      if (await _folder.readHouseholdFile() != null) {
        return FolderEncryptionError.failed;
      }

      final parameters = VaultParameters(salt: newSalt());
      final key = await deriveFolderKey(
        passphrase,
        parameters,
        cancellation: cancellation,
      );
      final sealed = (await HouseholdFile(
        householdId: identity.householdId,
        name: identity.name,
        countryCode: identity.countryCode,
        createdAt: identity.createdAt,
        vault: parameters,
        check: await buildCheckValue(key),
      ).withNameSealed(key)).encode();

      cancellation?.check();
      await _keyStore.write(identity.householdId, key);
      await _folder.writeHouseholdFile(sealed);
      return null;
    } on Object {
      return FolderEncryptionError.failed;
    }
  }

  /// Takes the key back after a failed switch, if nothing was sealed.
  ///
  /// Only on proof: a write can fail after the bytes arrived, and a sealed
  /// file whose key this device dropped is the folder nobody can open.
  /// Unreadable counts as "might be sealed", and the key stays.
  Future<void> _withdrawIfStillPlain(String householdId) async {
    try {
      final raw = await _folder.readHouseholdFile();
      final now = raw == null ? null : HouseholdFile.decode(raw);
      if (now != null && now.householdId == householdId && !now.isEncrypted) {
        await _keyStore.withdraw(householdId);
      }
    } on Object {
      // Left as it is: see above.
    }
  }

  /// Checks a passphrase against the folder and, if it opens it, keeps the
  /// derived key on this device.
  ///
  /// Checked against the folder's own token rather than against a device
  /// file, so "wrong passphrase" is never reported for a download that
  /// merely arrived half-written.
  Future<FolderEncryptionError?> unlock({
    required String householdId,
    required String passphrase,
    CancellationToken? cancellation,
  }) async {
    try {
      final raw = await _folder.readHouseholdFile();
      if (raw == null) return FolderEncryptionError.noFolder;

      final stored = HouseholdFile.decode(raw);
      if (stored == null ||
          stored.householdId != householdId ||
          !stored.isEncrypted) {
        return FolderEncryptionError.failed;
      }

      final key = await deriveFolderKey(
        passphrase,
        stored.vault!,
        cancellation: cancellation,
      );
      if (!await checkFolderKey(key, stored.check!)) {
        return FolderEncryptionError.wrongPassphrase;
      }

      cancellation?.check();
      await _keyStore.write(householdId, key);
      return null;
    } on Object {
      return FolderEncryptionError.failed;
    }
  }

  /// Whether the folder is encrypted, or null if it cannot be read.
  Future<bool?> isEncrypted() async {
    try {
      final raw = await _folder.readHouseholdFile();
      if (raw == null) return null;
      return HouseholdFile.decode(raw)?.isEncrypted;
    } on Object {
      return null;
    }
  }
}
