import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'local_database_encryption.dart';
import 'portable_data.dart';

/// The photographs of the inventory and the possessions, encrypted at rest.
///
/// The databases were encrypted and the pictures beside them were not —
/// and the possessions list exists to photograph valuables with their
/// serial numbers, which makes its pictures the more interesting half of
/// a copied data folder.
///
/// The same rules as `PrivatePreferences`, for the same reasons:
///
/// * Reading accepts both forms. A picture taken by an older version is a
///   plain JPEG and is returned as it is.
/// * A plain picture read while a key exists is sealed in place. Together
///   with [sealDirectory] at start-up that is the whole migration; there
///   is no step to run and none to interrupt.
/// * Without a key — a carried copy, a device with no key store, an
///   installation waiting for recovery — pictures are written plainly, as
///   before. A sealed one cannot be read then, which is the same thing the
///   database does in that state.
///
/// A sealed file is `PSPHOTO1`, a 12-byte nonce, the AES-256-GCM
/// ciphertext and its 16-byte tag. The key is derived from the local data
/// key under a label of its own and never stored.
class PhotoVault {
  const PhotoVault([this._encryption]);

  final LocalDatabaseEncryption? _encryption;

  LocalDatabaseEncryption get _source =>
      _encryption ?? LocalDatabaseEncryption.instance;

  static const _label = 'preppsuite.photos.v1';

  static final _magic = Uint8List.fromList('PSPHOTO1'.codeUnits);
  static const _nonceLength = 12;
  static const _macLength = 16;

  /// How much longer a sealed picture is than the picture.
  static final sealedOverhead = _magic.length + _nonceLength + _macLength;

  static Uint8List? _derivedFrom;
  static Uint8List? _derived;

  /// For tests that swap the data key between cases.
  static void forgetDerivedKey() {
    _derivedFrom = null;
    _derived = null;
  }

  /// Whether [bytes] are a sealed picture rather than an image.
  static bool isSealed(List<int> bytes) {
    if (bytes.length < _magic.length + _nonceLength + _macLength) return false;
    for (var i = 0; i < _magic.length; i++) {
      if (bytes[i] != _magic[i]) return false;
    }
    return true;
  }

  /// The key a picture is sealed with, or null where pictures stay plain.
  Future<Uint8List?> _key() async {
    // A carried folder travels to another computer and the key stays in
    // this one's keychain; sealing here would leave the pictures
    // unreadable on the next machine. See `private_preferences.dart`.
    if (portableLocation.isPortable) return null;
    return _openingKey();
  }

  /// The key a sealed picture is opened with, in a carried folder too:
  /// 3.0.3 copied an installation's sealed pictures into one (#392). On the
  /// computer whose key sealed them they open, and are written back plain.
  Future<Uint8List?> _openingKey() async {
    final source = _source.dataKeyBytes;
    if (source == null) return null;
    return _derive(source);
  }

  /// [stored] as image bytes under [dataKey]: opened when it is sealed, as
  /// it is otherwise. Null for a sealed picture that key does not open.
  ///
  /// For taking an installation's pictures into a carried folder, which
  /// keeps them plain.
  static Future<Uint8List?> openWith(
    Uint8List stored,
    Uint8List dataKey,
  ) async {
    if (!isSealed(stored)) return stored;
    return _open(stored, await _derive(dataKey));
  }

  static Future<Uint8List> _derive(Uint8List source) async {
    final cached = _derived;
    final from = _derivedFrom;
    if (cached != null && from != null && _sameBytes(from, source)) {
      return cached;
    }

    final secret = await Hkdf(
      hmac: Hmac.sha256(),
      outputLength: 32,
    ).deriveKey(secretKey: SecretKey(source), info: _label.codeUnits);
    final key = Uint8List.fromList(await secret.extractBytes());
    _derivedFrom = source;
    _derived = key;
    return key;
  }

  static bool _sameBytes(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// The picture in [file] as image bytes, or null when it is missing or
  /// sealed under a key this installation does not hold.
  Future<Uint8List?> read(File file) async {
    final Uint8List stored;
    try {
      stored = await file.readAsBytes();
    } on FileSystemException {
      return null;
    }

    if (!isSealed(stored)) {
      // Taken before this installation had a key, or while it had none.
      // Put it away properly while it is in hand; a failure here costs
      // nothing, the next read tries again.
      final key = await _key();
      if (key != null) {
        try {
          await _replace(file, await _seal(stored, key));
        } on Object {
          // Read-only, or gone in the meantime.
        }
      }
      return stored;
    }

    final key = await _openingKey();
    if (key == null) return null;
    final clear = await _open(stored, key);
    // Only a picture in the carried folder: one an installation keeps is
    // that installation's, sealed as it should be.
    if (clear != null && _inCarriedFolder(file.path)) {
      try {
        await _replace(file, clear);
      } on Object {
        // Opened again on the next read.
      }
    }
    return clear;
  }

  /// Whether [file] holds a picture this installation can open (#315).
  ///
  /// The answer [read] gives, without opening the whole file where that
  /// can be avoided: [read] costs the file's length in AES-GCM, in pure
  /// Dart, and a household's pictures ran to seconds for a list of names
  /// another device is waiting for. Missing is no. A plain picture is yes,
  /// as [read] would hand it out. A sealed one is opened only as far as
  /// its first block, which with this installation's key begins the way
  /// a picture begins; one sealed under another key -- the key lost
  /// before "Neu einrichten" -- begins with noise, and only then is the
  /// whole file tried. What the first block cannot show is damage further
  /// in, which [read] still refuses.
  Future<bool> opens(File file) async {
    final Uint8List head;
    try {
      final open = await file.open();
      try {
        head = await open.read(_magic.length + _nonceLength + 16);
      } finally {
        await open.close();
      }
    } on FileSystemException {
      return false;
    }
    // Plain: [read] hands it out as it is.
    if (!isSealed(head)) return true;
    final key = await _openingKey();
    if (key == null) return false;
    final nonce = Uint8List.sublistView(
      head,
      _magic.length,
      _magic.length + _nonceLength,
    );
    // AES-GCM with a 96-bit nonce encrypts its first block under the
    // counter nonce || 2; one block of AES-CBC from a zero IV is that
    // block's key stream.
    final counter = Uint8List(16)
      ..setAll(0, nonce)
      ..[15] = 2;
    final stream = await AesCbc.with256bits(
      macAlgorithm: MacAlgorithm.empty,
    ).encrypt(counter, secretKey: SecretKey(key), nonce: Uint8List(16));
    final first = Uint8List.fromList([
      for (var i = 0; i < 16; i++)
        head[_magic.length + _nonceLength + i] ^ stream.cipherText[i],
    ]);
    if (_beginsLikeAPicture(first)) return true;
    return await read(file) != null;
  }

  /// The first bytes of JPEG, PNG, GIF, WebP, HEIF, BMP and TIFF.
  static bool _beginsLikeAPicture(Uint8List b) {
    bool at(int offset, List<int> bytes) {
      for (var i = 0; i < bytes.length; i++) {
        if (b[offset + i] != bytes[i]) return false;
      }
      return true;
    }

    return at(0, const [0xff, 0xd8, 0xff]) ||
        at(0, const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]) ||
        at(0, 'GIF8'.codeUnits) ||
        (at(0, 'RIFF'.codeUnits) && at(8, 'WEBP'.codeUnits)) ||
        at(4, 'ftyp'.codeUnits) ||
        at(0, 'BM'.codeUnits) ||
        at(0, const [0x49, 0x49, 0x2a, 0x00]) ||
        at(0, const [0x4d, 0x4d, 0x00, 0x2a]);
  }

  /// Writes [bytes] to [file], sealed where there is a key.
  ///
  /// Through a temporary file and a rename, so a picture is either the old
  /// one or the new one and never half of either.
  Future<void> write(File file, Uint8List bytes) async {
    final key = await _key();
    await _replace(file, key == null ? bytes : await _seal(bytes, key));
  }

  /// Seals every plain picture in [directory] and returns how many.
  ///
  /// Run once at start-up, so pictures nobody opens do not stay in the
  /// clear for ever. Does nothing without a key. A sealed picture costs a
  /// look at its first bytes: 300 of them took 31 ms that way, against
  /// 131 ms and 240 MB read when every file was read whole (#302).
  ///
  /// In a carried folder the other way round: every sealed picture this
  /// computer's key opens is written back plain, so that the folder opens
  /// on the next computer (#392). Returns how many then.
  Future<int> sealDirectory(Directory directory) async {
    if (!await directory.exists()) return 0;
    final seal = await _key();
    final open = seal == null && _inCarriedFolder(directory.path)
        ? await _openingKey()
        : null;
    if (seal == null && open == null) return 0;

    var changed = 0;
    await for (final entry in directory.list(followLinks: false)) {
      if (entry is! File || entry.path.endsWith('.tmp')) continue;
      try {
        final sealed = isSealed(await _head(entry));
        if (seal != null) {
          if (sealed) continue;
          await _replace(entry, await _seal(await entry.readAsBytes(), seal));
        } else {
          if (!sealed) continue;
          final clear = await _open(await entry.readAsBytes(), open!);
          if (clear == null) continue;
          await _replace(entry, clear);
        }
        changed++;
      } on Object {
        // One picture that cannot be changed now is changed on its next
        // read.
      }
    }
    return changed;
  }

  /// Whether [path] is the carried folder or inside it.
  static bool _inCarriedFolder(String path) {
    final root = portableSupportDirectory?.path;
    if (root == null) return false;
    return p.equals(root, path) || p.isWithin(root, path);
  }

  /// As much of [file] as [isSealed] looks at.
  static Future<Uint8List> _head(File file) async {
    final open = await file.open();
    try {
      return await open.read(_magic.length + _nonceLength + _macLength);
    } finally {
      await open.close();
    }
  }

  static Future<void> _replace(File file, Uint8List bytes) async {
    // Named per write: the sweep and a read can seal the same picture at
    // the same moment, and both results are valid.
    final temporary = File('${file.path}.${const Uuid().v4()}.tmp');
    try {
      await temporary.writeAsBytes(bytes, flush: true);
      await temporary.rename(file.path);
    } on Object {
      try {
        await temporary.delete();
      } on Object {
        // Never written.
      }
      rethrow;
    }
  }

  // AES-GCM in pure Dart runs at a few megabytes a second, and a picture is
  // up to one: off the interface's isolate, or every thumbnail in a list
  // would cost a frame.
  static Future<Uint8List> _seal(Uint8List clear, Uint8List key) =>
      Isolate.run(() async {
        final algorithm = AesGcm.with256bits();
        final box = await algorithm.encrypt(
          clear,
          secretKey: SecretKey(key),
          nonce: algorithm.newNonce(),
        );
        return (BytesBuilder(copy: false)
              ..add(_magic)
              ..add(box.nonce)
              ..add(box.cipherText)
              ..add(box.mac.bytes))
            .takeBytes();
      });

  static Future<Uint8List?> _open(Uint8List sealed, Uint8List key) =>
      Isolate.run(() async {
        final body = sealed.length - _macLength;
        final nonceEnd = _magic.length + _nonceLength;
        try {
          final clear = await AesGcm.with256bits().decrypt(
            SecretBox(
              Uint8List.sublistView(sealed, nonceEnd, body),
              nonce: Uint8List.sublistView(sealed, _magic.length, nonceEnd),
              mac: Mac(Uint8List.sublistView(sealed, body)),
            ),
            secretKey: SecretKey(key),
          );
          return Uint8List.fromList(clear);
        } on SecretBoxAuthenticationError {
          // Another installation's key, or a damaged file.
          return null;
        }
      });
}
