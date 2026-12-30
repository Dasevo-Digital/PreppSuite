import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:cryptography/cryptography.dart';

import '../../../core/photo_vault.dart';
import '../../../core/platform_storage.dart';
import '../../../local_db/database.dart';
import '../../knowledge/application/personal_document_store.dart';
import '../../knowledge/application/zim_store.dart';
import '../../maps/application/map_archive_access.dart';
import '../../maps/application/offline_map_store.dart';
import '../../maps/application/map_area_download.dart' show builtMapName;
import '../../maps/application/pmtiles_archive.dart';
import '../../sharing/application/folder_crypto.dart';
import '../../transfer/application/handover_photos.dart';
import 'backup_container.dart';

/// The files of a household that are not rows: what format 3 adds to a
/// backup (#114).
///
/// The rows say a photo, a document, an archive or a map exists. The
/// files are where they are, on this device -- and a backup that restores
/// the household without them restores a library with no books in it.
enum BackupFileKind {
  photo('photo'),
  document('document'),
  archive('archive'),
  map('map');

  const BackupFileKind(this.marker);

  /// Written into the file rather than the enum's name, so renaming the
  /// enum cannot change the format.
  final String marker;

  /// Private files are encrypted in the backup; public ones are not. See
  /// `backup_container.dart` for why. A map is either, and says so in its
  /// entry: see [BackupFileEntry.encrypted].
  bool get encrypted => this == photo || this == document;

  static BackupFileKind? fromMarker(Object? raw) {
    for (final kind in values) {
      if (kind.marker == raw) return kind;
    }
    return null;
  }
}

/// One file in a backup's list.
class BackupFileEntry {
  const BackupFileEntry({
    required this.index,
    required this.kind,
    required this.label,
    this.size,
    this.meta = const {},
    this._encrypted = false,
  });

  /// Its place in the container. Matches the entry that carries the bytes.
  final int index;
  final BackupFileKind kind;

  /// The file's name, which is what a person recognises.
  final String label;

  /// What it measured when the backup was written, where that was known.
  /// Android hands out documents without a size.
  final int? size;

  /// What the kind needs to put it back: the row a photo belongs to, the
  /// title of an archive, when a document was added.
  final Map<String, Object?> meta;

  final bool _encrypted;

  /// Whether its bytes are sealed in the container: always for a photo
  /// and a document, and for a map where the list says so (#342).
  ///
  /// A map the app made itself is the country coarse and the chosen place
  /// at full detail -- it shows where the household lives as plainly as an
  /// address would, and lay readable in every backup until #342. One
  /// that somebody downloaded whole is the same bytes for everybody and
  /// stays plain, like the archives. Said per entry, in the encrypted
  /// list, so a backup written before says nothing and its map is read as
  /// it was written. An older version reading a sealed map finds its hash
  /// wrong and leaves it out.
  bool get encrypted => _encrypted || kind.encrypted;

  BackupFileEntry withIndex(int index) => BackupFileEntry(
    index: index,
    kind: kind,
    label: label,
    size: size,
    meta: meta,
    encrypted: _encrypted,
  );

  Map<String, Object?> toJson() => {
    'index': index,
    'kind': kind.marker,
    'label': label,
    'size': size,
    'meta': meta,
    if (_encrypted) 'encrypted': true,
  };

  static BackupFileEntry? fromJson(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    final index = raw['index'];
    final kind = BackupFileKind.fromMarker(raw['kind']);
    final label = raw['label'];
    final size = raw['size'];
    final meta = raw['meta'];
    if (index is! int || index < 0 || kind == null) return null;
    if (label is! String || label.isEmpty) return null;
    return BackupFileEntry(
      index: index,
      kind: kind,
      label: label,
      size: size is int && size >= 0 ? size : null,
      meta: meta is Map<String, Object?> ? meta : const {},
      encrypted: raw['encrypted'] == true,
    );
  }
}

/// A file this device could put into a backup, and how to read it.
class BackupCandidate {
  const BackupCandidate({required this.entry, required this.open});

  final BackupFileEntry entry;
  final Future<ByteRangeSource> Function() open;
}

/// Everything beside the rows that belongs to [householdId] on this
/// device, in the order it goes into the file: the small private things
/// first, the archives last, so that a backup cut short by a full disk
/// has lost the part that can be downloaded again.
Future<List<BackupCandidate>> collectBackupFiles(
  AppDatabase db, {
  required String householdId,
}) async {
  final candidates = <BackupCandidate>[];
  void add(
    BackupFileKind kind,
    String label,
    int? size,
    Map<String, Object?> meta,
    Future<ByteRangeSource> Function() open, {
    bool encrypted = false,
  }) => candidates.add(
    BackupCandidate(
      entry: BackupFileEntry(
        index: candidates.length,
        kind: kind,
        label: label,
        size: size,
        meta: meta,
        encrypted: encrypted,
      ),
      open: open,
    ),
  );

  for (final photo in await householdPhotoFiles(db, householdId: householdId)) {
    add(
      BackupFileKind.photo,
      p.basename(photo.file.path),
      await _length(photo.file),
      {
        'owner': photo.owner.marker,
        'clientId': photo.clientId,
        if (photo.slot != 0) 'slot': photo.slot,
      },
      () async {
        // Opened here: the vault's key belongs to this installation, and
        // the backup has to open on another one.
        final bytes = await const PhotoVault().read(photo.file);
        if (bytes == null) {
          throw FileSystemException('photo unreadable', photo.file.path);
        }
        return MemoryByteRangeSource(bytes);
      },
    );
  }

  for (final document in await const PersonalDocumentStore().load()) {
    add(
      BackupFileKind.document,
      document.label,
      await locationSize(document.location),
      {
        'addedAt': document.addedAt.toUtc().toIso8601String(),
        'indexed': document.isSearchable,
        if (document.validUntil != null ||
            document.remindOn != null ||
            document.reviewedOn != null ||
            document.originalLocation.isNotEmpty)
          'documentDeadline': {
            'validUntil': document.toJson()['validUntil'],
            'remindOn': document.toJson()['remindOn'],
            'reviewedOn': document.toJson()['reviewedOn'],
            'originalLocation': document.originalLocation,
          },
      },
      () => _openAsked(document.location),
    );
  }

  final map = await const OfflineMapStore().archive();
  if (map != null) {
    add(
      BackupFileKind.map,
      map.label,
      await locationSize(map.location),
      const {},
      () => _openAsked(map.location),
      encrypted: await mapIsPrivate(() => openMapArchive(map.location)),
    );
  }

  final library = await const ZimStore().library();
  for (final archive in library.archives) {
    add(
      BackupFileKind.archive,
      archive.label,
      archive.sizeBytes ?? await locationSize(archive.location),
      {
        'title': ?archive.title,
        'selected': archive.id == library.selectedId,
      },
      () => _openAsked(archive.location),
    );
  }
  return candidates;
}

/// Opens a file for the backup somebody is making, and connects the drive
/// it is on for that (#523): without it the file would be left out.
Future<ByteRangeSource> _openAsked(String location) async {
  await connectStorage(location);
  return openMapArchive(location);
}

/// Whether the map [open] reads is sealed in a backup (#342): unless its
/// own description names somebody else as its maker, it is taken for one
/// the app built around the household's place.
///
/// What the app builds names itself `PreppSuite` (`map_area_download`).
/// A country extract from a tile service names that service, and it is
/// the same bytes anybody can download -- and may be gigabytes that
/// AES-GCM in pure Dart would take most of an hour over. An archive that
/// names nobody, or cannot be read here, is sealed: guessing wrong that
/// way costs time, the other way the household's whereabouts.
Future<bool> mapIsPrivate(Future<ByteRangeSource> Function() open) async {
  try {
    final archive = await PmTilesArchive.open(await open());
    try {
      final maker = (await archive.metadata())['name'];
      return maker is! String || maker.isEmpty || maker == builtMapName;
    } finally {
      await archive.close();
    }
  } on Object {
    return true;
  }
}

/// How large the file at [location] is, or null where that cannot be
/// asked without reading it -- an Android document.
Future<int?> locationSize(String location) async {
  var path = location;
  if (isNativeStorageHandle(location)) {
    final resolved = await resolveStoragePath(location);
    if (resolved == null) return null;
    path = resolved;
  }
  return _length(File(path));
}

Future<int?> _length(File file) async {
  try {
    return await file.length();
  } on FileSystemException {
    return null;
  }
}

/// Where restored files go, and how they are taken into use.
///
/// Callbacks rather than providers: taking an archive into use opens it
/// and tells every screen, and that belongs to the controllers, which
/// this file does not know.
class BackupFileTargets {
  const BackupFileTargets({
    required this.folder,
    required this.addPhotos,
    required this.addDocument,
    required this.useMap,
    required this.addArchive,
  });

  /// Where documents, archives and the map are written. The download
  /// folder in the app: the place the user already knows these files go.
  final Future<Directory> Function() folder;

  /// Returns how many pictures the household gained.
  final Future<int> Function(List<HandoverPhoto> photos) addPhotos;

  final Future<void> Function(
    String location,
    String label,
    BackupFileEntry entry,
  )
  addDocument;
  final Future<void> Function(String location, String label) useMap;
  final Future<void> Function(
    String location,
    String label,
    BackupFileEntry entry,
  )
  addArchive;
}

/// How a file restore went.
class BackupFilesRestored {
  const BackupFilesRestored({
    required this.restored,
    required this.failed,
    this.listUnreadable = false,
  });

  final int restored;

  /// The backup's list of files is damaged, so nothing could be offered.
  final bool listUnreadable;

  /// Labels of the files that did not come back: damaged, missing from
  /// the container, or refused by the disk.
  final List<String> failed;
}

/// What a backup's files were found to be, read to the end without writing
/// any of them (#543).
class BackupFilesCheck {
  const BackupFilesCheck({
    this.readable = 0,
    this.damaged = const [],
    this.missing = const [],
    this.brokenOff = false,
    this.unlisted = false,
  });

  /// How many came through whole, by their length and their SHA-256.
  final int readable;

  /// Those that did not, and those that lie behind the place where the
  /// container cannot be read any further.
  final List<BackupFileEntry> damaged;

  /// Listed, but without contents: this device could not read them when the
  /// backup was written, and said so then. The backup is as whole as it ever
  /// was.
  final List<BackupFileEntry> missing;

  /// The container ends before its end, or stops making sense on the way.
  final bool brokenOff;

  /// There are contents in it that the list does not name, or that carry the
  /// number of others (#552). The backup was not written like that: what
  /// says which file they are has gone bad.
  final bool unlisted;
}

/// Reads every file in [reader] and checks it against its trailer, the way
/// [restoreBackupFiles] does, and keeps none of it.
///
/// Every one, and not a sample: the bytes that go bad on a stick or in a
/// transfer are not at the front. A check that read the list and called the
/// files present passed a backup cut off half way.
///
/// [passedOver] are the numbers of files the list names and this version has
/// no use for: from a later one, and no damage.
Future<BackupFilesCheck> checkBackupFiles({
  required BackupReader reader,
  required FolderKey key,
  required List<BackupFileEntry> manifest,
  Set<int> passedOver = const {},
  BackupCancellation? cancellation,
  void Function(BackupFileEntry entry)? onFile,
  void Function(int bytes)? onBytes,
}) async {
  final byIndex = {for (final entry in manifest) entry.index: entry};
  final whole = <int>{};
  final reached = <int>{};
  var brokenOff = false;
  var unlisted = false;

  // As in a restore, several are under way at once (#501).
  final waiting = ListQueue<(int, Future<bool>)>();
  Future<void> settle({int leaving = 0}) async {
    while (waiting.length > leaving) {
      final (index, matches) = waiting.removeFirst();
      if (await matches) whole.add(index);
    }
  }

  try {
    while (true) {
      cancellation?.check();
      final index = await reader.nextEntry();
      if (index == null) break;
      final entry = byIndex[index];
      if (!passedOver.contains(index) &&
          (entry == null || reached.contains(index))) {
        unlisted = true;
      }
      if (entry == null || !reached.add(index)) {
        await reader.skipEntry();
        continue;
      }
      onFile?.call(entry);
      final read = await reader.readEntry(
        index,
        encrypted: entry.encrypted,
        key: key,
        write: (_) async {},
        cancellation: cancellation,
        onBytes: onBytes,
      );
      waiting.add((index, read.matches));
      await settle(leaving: backupUnitsAhead - 1);
    }
  } on BackupFormatException {
    brokenOff = true;
  }
  await settle();
  cancellation?.check();

  return BackupFilesCheck(
    readable: whole.length,
    damaged: [
      for (final entry in manifest)
        if (!whole.contains(entry.index) &&
            // One that is not there may be the one under a wrong number.
            (brokenOff || unlisted || reached.contains(entry.index)))
          entry,
    ],
    missing: [
      for (final entry in manifest)
        if (!brokenOff && !unlisted && !reached.contains(entry.index)) entry,
    ],
    brokenOff: brokenOff,
    unlisted: unlisted,
  );
}

/// Pictures are gathered and handed over in batches of about this much,
/// so a household with thousands of them is never all in memory at once.
const _photoBatchBytes = 20 * 1024 * 1024;

/// The subfolder documents are written into. They are the household's own
/// papers, and a folder of their own keeps them apart from the archives.
const restoredDocumentsFolder = 'PreppSuite-Dokumente';

/// Reads the files out of [reader] and puts the ones in [selected] back.
///
/// The rows have to be restored first: a picture is attached to its row,
/// and a row that is not there yet has nothing to attach it to.
Future<BackupFilesRestored> restoreBackupFiles({
  required BackupReader reader,
  required FolderKey key,
  required List<BackupFileEntry> manifest,
  required Set<int> selected,
  required BackupFileTargets targets,
  BackupCancellation? cancellation,
  void Function(BackupFileEntry entry, int bytes)? onBytes,
}) async {
  final byIndex = {for (final entry in manifest) entry.index: entry};
  final seen = <int>{};
  final failed = <String>[];
  var restored = 0;

  var photos = <HandoverPhoto>[];
  var photoBytes = 0;
  Future<void> flushPhotos() async {
    if (photos.isEmpty) return;
    restored += await targets.addPhotos(photos);
    photos = [];
    photoBytes = 0;
  }

  try {
    await _restoreEntries(
      reader: reader,
      key: key,
      byIndex: byIndex,
      selected: selected,
      seen: seen,
      failed: failed,
      targets: targets,
      cancellation: cancellation,
      onBytes: onBytes,
      addPhoto: (photo) async {
        photos.add(photo);
        photoBytes += photo.bytes.length;
        if (photoBytes >= _photoBatchBytes) await flushPhotos();
      },
      onRestored: () => restored++,
    );
  } on Object {
    // A file that ends early, or a cancelled restore: the pictures read and
    // checked before it still go in (#405), as the documents before them
    // already did.
    try {
      await flushPhotos();
    } on Object {
      // The error that stopped the restore is the one to report.
    }
    rethrow;
  }
  await flushPhotos();

  // Listed and asked for, but no bytes in the file: the backup could not
  // read it when it was written.
  for (final index in selected) {
    final entry = byIndex[index];
    if (entry != null && !seen.contains(index)) failed.add(entry.label);
  }
  return BackupFilesRestored(restored: restored, failed: failed);
}

Future<void> _restoreEntries({
  required BackupReader reader,
  required FolderKey key,
  required Map<int, BackupFileEntry> byIndex,
  required Set<int> selected,
  required Set<int> seen,
  required List<String> failed,
  required BackupFileTargets targets,
  required Future<void> Function(HandoverPhoto photo) addPhoto,
  required void Function() onRestored,
  BackupCancellation? cancellation,
  void Function(BackupFileEntry entry, int bytes)? onBytes,
}) async {
  // Photos are read back several at a time (#501), and put away in the order
  // they lie in the file.
  final photos = ListQueue<Future<void> Function()>();
  Future<void> putAway({int leaving = 0}) async {
    while (photos.length > leaving) {
      await photos.removeFirst()();
    }
  }

  try {
    await _readEntries(
      reader: reader,
      key: key,
      byIndex: byIndex,
      selected: selected,
      seen: seen,
      failed: failed,
      targets: targets,
      onRestored: onRestored,
      cancellation: cancellation,
      onBytes: onBytes,
      onPhoto: (entry, bytes, matches) async {
        photos.add(() async {
          final photo = await matches ? _photo(entry, bytes()) : null;
          if (photo == null) {
            failed.add(entry.label);
          } else {
            await addPhoto(photo);
          }
        });
        await putAway(leaving: backupUnitsAhead - 1);
      },
      beforeFile: putAway,
    );
  } on Object {
    // The photos read whole before the file ended early (#405).
    try {
      await putAway();
    } on Object {
      // The error that stopped the restore is the one to report.
    }
    rethrow;
  }
  await putAway();
}

/// What [bytes] are a photo of, or null where the list does not say.
HandoverPhoto? _photo(BackupFileEntry entry, Uint8List bytes) {
  final owner = PhotoOwner.fromMarker(entry.meta['owner']);
  final clientId = entry.meta['clientId'];
  final name = HandoverPhoto.safeName(entry.label);
  final slot = HandoverPhoto.safeSlot(owner, entry.meta['slot']);
  if (owner == null || clientId is! String || name == null || slot == null) {
    return null;
  }
  return HandoverPhoto(
    owner: owner,
    clientId: clientId,
    name: name,
    bytes: bytes,
    slot: slot,
  );
}

Future<void> _readEntries({
  required BackupReader reader,
  required FolderKey key,
  required Map<int, BackupFileEntry> byIndex,
  required Set<int> selected,
  required Set<int> seen,
  required List<String> failed,
  required BackupFileTargets targets,
  required void Function() onRestored,
  required Future<void> Function(
    BackupFileEntry entry,
    Uint8List Function() bytes,
    Future<bool> matches,
  )
  onPhoto,
  required Future<void> Function() beforeFile,
  BackupCancellation? cancellation,
  void Function(BackupFileEntry entry, int bytes)? onBytes,
}) async {
  while (true) {
    final index = await reader.nextEntry();
    if (index == null) break;
    final entry = byIndex[index];
    if (entry == null || !selected.contains(index) || !seen.add(index)) {
      await reader.skipEntry();
      continue;
    }

    void progress(int bytes) => onBytes?.call(entry, bytes);

    if (entry.kind == BackupFileKind.photo) {
      final buffer = BytesBuilder(copy: false);
      final photo = await reader.readEntry(
        index,
        encrypted: true,
        key: key,
        write: (bytes) async => buffer.add(bytes),
        cancellation: cancellation,
        onBytes: progress,
      );
      await onPhoto(entry, buffer.takeBytes, photo.matches);
      continue;
    }

    await beforeFile();
    final written = await _restoreToFile(
      reader,
      entry,
      key: key,
      targets: targets,
      cancellation: cancellation,
      onBytes: progress,
    );
    if (written == null) {
      failed.add(entry.label);
      continue;
    }
    try {
      final remembered = await rememberStoragePath(written, label: entry.label);
      final location = remembered?.value ?? written;
      switch (entry.kind) {
        case BackupFileKind.document:
          await targets.addDocument(location, entry.label, entry);
        case BackupFileKind.map:
          await targets.useMap(location, entry.label);
        case BackupFileKind.archive:
          await targets.addArchive(location, entry.label, entry);
        case BackupFileKind.photo:
          break;
      }
      onRestored();
    } on Object {
      failed.add(entry.label);
    }
  }
}

/// Writes one entry into the target folder and returns its path, or null
/// when it did not survive the check.
///
/// Reusing a file requires authenticated matching contents, not just its
/// name and size. Compare as streams so identical large archives do not
/// require a second copy's worth of free disk space.
Future<String?> _restoreToFile(
  BackupReader reader,
  BackupFileEntry entry, {
  required FolderKey key,
  required BackupFileTargets targets,
  BackupCancellation? cancellation,
  void Function(int bytes)? onBytes,
}) async {
  final name = HandoverPhoto.safeName(entry.label);
  // A document the library does not read is not written at all (#342):
  // a backup can come from anybody, and `Notfallplan.bat` in the download
  // folder is a program waiting for a double click.
  if (name == null ||
      (entry.kind == BackupFileKind.document &&
          !isPersonalDocumentName(name))) {
    await reader.skipEntry();
    return null;
  }
  var directory = await targets.folder();
  if (entry.kind == BackupFileKind.document) {
    directory = Directory(p.join(directory.path, restoredDocumentsFolder));
  }
  await directory.create(recursive: true);

  var target = File(p.join(directory.path, name));
  if (await target.exists()) {
    if (entry.size != null && await _length(target) == entry.size) {
      final hash = Sha256().newHashSink();
      final valid = await reader.copyEntry(
        entry.index,
        encrypted: entry.encrypted,
        key: key,
        write: (bytes) async => hash.add(bytes),
        cancellation: cancellation,
        onBytes: onBytes,
        preservePosition: true,
      );
      hash.close();
      if (!valid) {
        await reader.skipEntry();
        return null;
      }
      final existing = Sha256().newHashSink();
      await for (final bytes in target.openRead()) {
        cancellation?.check();
        existing.add(bytes);
      }
      existing.close();
      if (await hash.hash() == await existing.hash()) {
        await reader.skipEntry();
        return target.path;
      }
    }
    target = await _freeName(directory, name);
  }

  final partial = File('${target.path}.part');
  final out = await partial.open(mode: FileMode.write);
  bool ok;
  try {
    ok = await reader.copyEntry(
      entry.index,
      encrypted: entry.encrypted,
      key: key,
      write: out.writeFrom,
      cancellation: cancellation,
      onBytes: onBytes,
    );
    await out.flush();
  } on Object {
    await out.close();
    await _delete(partial);
    rethrow;
  }
  await out.close();
  if (!ok) {
    await _delete(partial);
    return null;
  }
  await partial.rename(target.path);
  await excludeFromBackup(target.path);
  return target.path;
}

/// `name (2).ext`, `name (3).ext` … whichever is free first.
Future<File> _freeName(Directory directory, String name) async {
  final extension = p.extension(name);
  final stem = p.basenameWithoutExtension(name);
  for (var n = 2; ; n++) {
    final candidate = File(p.join(directory.path, '$stem ($n)$extension'));
    if (!await candidate.exists()) return candidate;
  }
}

Future<void> _delete(File file) async {
  try {
    await file.delete();
  } on FileSystemException {
    // Never written, or already gone.
  }
}
