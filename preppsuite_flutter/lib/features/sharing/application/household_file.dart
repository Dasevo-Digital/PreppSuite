import 'dart:convert';

import 'folder_crypto.dart';

/// The `household.json` a shared folder is identified by.
///
/// Carries only what every device in the household must agree on: the id
/// their rows are partitioned by, and — once the folder is encrypted —
/// how to derive the key from the household's passphrase. Name and
/// country ride along as the values a joining device is offered, not as
/// values it is bound to, which is what keeps this file single-writer.
///
/// Nothing in it is secret but the name. Not [vault]: a salt and three
/// work factors are public by design, and writing them down is what lets a
/// second device derive the same key from the same passphrase. The
/// passphrase itself never touches the folder. The household's name is
/// sealed with the folder's key once the folder is (#342), see
/// [sealedName].
class HouseholdFile {
  const HouseholdFile({
    required this.householdId,
    required this.name,
    required this.countryCode,
    required this.createdAt,
    this.vault,
    this.check,
    this.sealedName,
  });

  /// Bumped only if the layout stops being readable by an older app. A
  /// higher number than this app knows means "do not touch" rather than
  /// "guess" — the folder belongs to a newer install that would lose data
  /// if this one wrote an older shape over it.
  static const currentVersion = 2;

  /// What a folder without encryption is written as.
  ///
  /// Version 2 is used *only* once a folder is encrypted, and that
  /// asymmetry is the whole point. An app that predates encryption
  /// refuses a version it does not know — which is exactly right for a
  /// folder whose device files it could not read anyway, and exactly
  /// wrong for a plain folder it has been sharing happily for months.
  /// Writing 2 unconditionally would lock every household out of its own
  /// data on the day one member updated.
  static const plainVersion = 1;

  final String householdId;
  final String name;
  final String countryCode;
  final DateTime createdAt;

  /// How to derive the folder key, or null while the folder is plain.
  final VaultParameters? vault;

  /// The encrypted token a passphrase is checked against, or null.
  final String? check;

  /// The household's name, sealed with the folder's key, in a sealed
  /// folder (#342); [name] is empty then. It stood there in plain text
  /// beside the sealed files, and the card said the folder held only
  /// sealed ones. An older version reads the empty [name] as the name
  /// offered, which is all it ever was; a sealed file written before this
  /// still has its name in plain text, and a device holding the key seals
  /// it on its next run.
  final String? sealedName;

  bool get isEncrypted => vault != null && check != null;

  /// Whether the name can only be read with the folder's key.
  bool get nameIsSealed => sealedName != null;

  /// The household's name: [name], or [sealedName] opened with [key].
  /// Null where it is sealed and [key] does not open it.
  Future<String?> nameWith(FolderKey? key) async {
    final sealed = sealedName;
    if (sealed == null) return name;
    if (key == null) return null;
    return decryptFromFolder(sealed, key);
  }

  /// This file with its name sealed under [key]: as it is in a plain
  /// folder, or where the name is sealed already.
  Future<HouseholdFile> withNameSealed(FolderKey key) async {
    if (!isEncrypted || nameIsSealed) return this;
    return HouseholdFile(
      householdId: householdId,
      name: '',
      countryCode: countryCode,
      createdAt: createdAt,
      vault: vault,
      check: check,
      sealedName: await encryptForFolder(name, key),
    );
  }

  String encode() => const JsonEncoder.withIndent('  ').convert({
    'version': isEncrypted ? currentVersion : plainVersion,
    'householdId': householdId,
    'name': name,
    'countryCode': countryCode,
    'createdAt': createdAt.toUtc().toIso8601String(),
    if (isEncrypted) ...{
      'vault': vault!.toJson(),
      'check': check,
      'sealedName': ?sealedName,
    },
  });

  /// Returns null for anything unreadable — a truncated download, a file
  /// another program put there, a version from the future. The caller
  /// treats that as "this folder is not usable", which is the safe answer
  /// for all three.
  static HouseholdFile? decode(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, Object?>) return null;

      final version = json['version'];
      if (version is! int ||
          version < plainVersion ||
          version > currentVersion) {
        return null;
      }

      final id = json['householdId'];
      final name = json['name'];
      final country = json['countryCode'];
      if (id is! String || id.isEmpty) return null;
      if (name is! String || country is! String || country.isEmpty) {
        return null;
      }

      // A folder that says it is encrypted but cannot say how is not a
      // folder to guess at: every device file in it would fail to open
      // and the failure would look like corruption.
      final rawVault = json['vault'];
      final check = json['check'];
      if ((version == currentVersion) != (rawVault != null)) return null;
      VaultParameters? vault;
      if (rawVault != null) {
        if (rawVault is! Map<String, Object?>) return null;
        vault = VaultParameters.fromJson(rawVault);
        if (vault == null) return null;
        if (check is! String || check.isEmpty) return null;
      }

      // Only in a sealed folder, and only as this app writes it: anything
      // else reads as a plain name, as before.
      final sealedName = json['sealedName'];
      final created = json['createdAt'];
      return HouseholdFile(
        householdId: id,
        name: name,
        countryCode: country,
        createdAt:
            (created is String ? DateTime.tryParse(created) : null)?.toUtc() ??
            DateTime.now().toUtc(),
        vault: vault,
        check: vault == null ? null : check as String,
        sealedName:
            vault != null && sealedName is String && sealedName.isNotEmpty
            ? sealedName
            : null,
      );
    } on FormatException {
      return null;
    }
  }
}
