import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:preppsuite_flutter/features/sharing/application/device_snapshot.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart'
    show FolderKey;
import 'package:preppsuite_flutter/features/sharing/application/snapshot_exchange.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

import 'in_memory_sync_folder.dart';

/// How version 3.1.0 reads and writes a device file in a sealed folder,
/// copied from the tag `v3.1.0` (`folder_crypto.dart`,
/// `device_snapshot.dart`, `shared_folder_sync_service.dart`) and not to be
/// kept in step: this is what lies on devices that have not been updated.
({Uint8List nonce, Uint8List cipherText, Uint8List mac})? readEnvelope310(
  String raw,
) {
  final Object? json;
  try {
    json = jsonDecode(raw);
  } on FormatException {
    return null;
  }
  if (json is! Map<String, Object?>) return null;
  if (json['preppsuite'] != 'enc') return null;
  if (json['v'] != 1 || json['alg'] != 'aes-gcm-256') return null;

  final nonce = _base64OrNull(json['nonce']);
  final data = _base64OrNull(json['data']);
  final mac = _base64OrNull(json['mac']);
  if (nonce == null || data == null || mac == null) return null;
  if (nonce.length != 12) return null;

  return (nonce: nonce, cipherText: data, mac: mac);
}

bool looksEncrypted310(String raw) => readEnvelope310(raw) != null;

Future<String?> decryptFromFolder310(String raw, FolderKey key) async {
  final envelope = readEnvelope310(raw);
  if (envelope == null) return null;
  try {
    final clear = await AesGcm.with256bits().decrypt(
      SecretBox(
        envelope.cipherText,
        nonce: envelope.nonce,
        mac: Mac(envelope.mac),
      ),
      secretKey: SecretKey(key.bytes),
    );
    return utf8.decode(clear);
  } on Object {
    return null;
  }
}

Future<String> encryptForFolder310(String plaintext, FolderKey key) async {
  final algorithm = AesGcm.with256bits();
  final box = await algorithm.encrypt(
    utf8.encode(plaintext),
    secretKey: SecretKey(key.bytes),
    nonce: algorithm.newNonce(),
  );
  return jsonEncode({
    'preppsuite': 'enc',
    'v': 1,
    'alg': 'aes-gcm-256',
    'nonce': base64Encode(box.nonce),
    'data': base64Encode(box.cipherText),
    'mac': base64Encode(box.mac.bytes),
  });
}

/// The files "remove plain text files" would delete.
List<String> plainDeviceFiles310(
  InMemorySyncFolder folder, {
  required String ownDeviceId,
}) => [
  for (final MapEntry(key: id, value: contents) in folder.deviceFiles.entries)
    if (id != ownDeviceId && !looksEncrypted310(contents)) id,
];

/// One run of 3.1.0 in a sealed folder: reads the others' files, then
/// writes its own where it has something to say. The merge is the current
/// one; it has not changed. Answers the devices whose file it skipped.
Future<List<String>> sync310(
  InMemorySyncFolder folder, {
  required AppDatabase db,
  required String deviceId,
  required String householdId,
  required FolderKey key,
}) async {
  final skipped = <String>[];
  var received = 0;
  for (final id in await folder.listDeviceIds()) {
    if (id == deviceId) continue;
    final raw = (await folder.readDeviceFile(id))!;
    if (!looksEncrypted310(raw)) continue;
    final opened = await decryptFromFolder310(raw, key);
    // Its own `DeviceSnapshot.decode` asked no more of a file than this one
    // does, and ignored a key it did not know.
    final snapshot = opened == null ? null : DeviceSnapshot.decode(opened);
    if (snapshot == null) {
      skipped.add(id);
      continue;
    }
    received += await applyHouseholdSnapshot(db, snapshot, passOn: false);
  }
  final dirty = await db.dirtyInventoryItems(householdId);
  if (received == 0 &&
      dirty.isEmpty &&
      folder.deviceFiles.containsKey(deviceId)) {
    return skipped;
  }
  final snapshot = await readHouseholdSnapshot(
    db,
    deviceId: deviceId,
    householdId: householdId,
  );
  await folder.writeDeviceFile(
    deviceId,
    await encryptForFolder310(
      const JsonEncoder.withIndent('  ').convert(snapshot.toJson()),
      key,
    ),
  );
  await db.markHouseholdPublished(
    householdId,
    inventory: [
      for (final row in dirty)
        (clientId: row.clientId, updatedAt: row.updatedAt),
    ],
  );
  return skipped;
}

Uint8List? _base64OrNull(Object? value) {
  if (value is! String || value.isEmpty) return null;
  try {
    return base64Decode(value);
  } on FormatException {
    return null;
  }
}
