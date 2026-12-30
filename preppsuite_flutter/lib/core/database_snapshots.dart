import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as p;

import 'durable_files.dart';
import 'platform_storage.dart' show excludeFromBackup;

/// The files SQLite keeps beside a database.
const _journalSuffixes = ['-journal', '-wal', '-shm'];

/// What a copy is called while it is put in place of the database.
const _restoringSuffix = '.restoring';

/// `preppsuite.sqlite.damaged-20261010T080000`, and nothing longer: not the
/// journals beside it, and not one that "start over" has set aside.
final _damagedName = RegExp(r'^(.+)\.damaged-(\d{8}T\d{6})$');

/// The name the database [name] had when it was set aside as damaged, or
/// null when [name] is not one of those.
String? damagedDatabaseBaseName(String name) =>
    _damagedName.firstMatch(name)?.group(1);

/// The stamp of the newest file [database] was set aside under, when there
/// is none under its own name: a restore stopped between its renames (#497).
/// The damaged file is then still the household, and nothing may create an
/// empty one in its place.
String? strandedDamagedDatabase(File database) {
  if (database.existsSync()) return null;
  final directory = database.parent;
  if (!directory.existsSync()) return null;
  final name = p.basename(database.path);
  String? newest;
  for (final entry in directory.listSync(followLinks: false)) {
    if (entry is! File) continue;
    final match = _damagedName.firstMatch(p.basename(entry.path));
    if (match == null || match.group(1) != name) continue;
    final stamp = match.group(2)!;
    if (newest == null || stamp.compareTo(newest) > 0) newest = stamp;
  }
  return newest;
}

/// Puts a damaged database back under its name when a restore stopped
/// before the copy had taken it (#497). Does nothing while there is a file
/// under that name. Answers false when it had to and could not.
///
/// Its journals first and the database last, the reverse of how
/// [DatabaseSnapshots.restore] moved them: stopped anywhere, this is the
/// same state again, and the next start carries on.
///
/// Only for the app's start and for the screen that asked for the restore.
/// From a background isolate, a restore that is running looks the same as
/// one that was cut off.
bool putBackDamagedDatabase(File database) {
  try {
    final stamp = strandedDamagedDatabase(database);
    if (stamp == null) return true;
    final aside = '${database.path}.damaged-$stamp';
    for (final suffix in _journalSuffixes) {
      final journal = File('$aside$suffix');
      final target = '${database.path}$suffix';
      if (journal.existsSync() && !File(target).existsSync()) {
        journal.renameSync(target);
      }
    }
    File(aside).renameSync(database.path);
    return true;
  } on FileSystemException {
    return false;
  }
}

/// A copy of the household's database a day, the last [keep] of them,
/// beside the database itself (#140).
///
/// The backup a household writes by hand is the one that survives a lost
/// device. This is for the device that is still there and whose database
/// is not: a write cut off by a flat battery, a disk that went bad under
/// one page, a sync that left the file half in one state and half in
/// another. Until now the only way back from that was the last manual
/// backup -- weeks old, or none -- and in the meantime the app opened on
/// an error.
///
/// Each copy is SQLite's own `VACUUM INTO` (see `AppDatabase.snapshotTo`),
/// so it is consistent and carries the same key: on an encrypted device a
/// copy is no more readable than the database. It lives in the same
/// folder, which on a portable copy is the stick and everywhere else the
/// app's own private storage, kept out of cloud backups like the database.
class DatabaseSnapshots {
  DatabaseSnapshots(
    this.databaseFile, {
    this.keep = 7,
    this.opensCleanly,
    @visibleForTesting this.copyFile = _copy,
    @visibleForTesting this.rename = renameOver,
  });

  /// The live database the copies are of.
  final File databaseFile;
  final int keep;

  /// Whether a file opens under this device's key and is sound. [restore]
  /// asks it of what it copied before the database makes room for it.
  final bool Function(File file)? opensCleanly;

  final Future<void> Function(File from, String to) copyFile;
  final Future<void> Function(File from, String to) rename;

  static Future<void> _copy(File from, String to) async {
    await from.copy(to);
  }

  /// A day apart, give or take: the app opened at 08:00 one day and 07:00
  /// the next should still take one.
  static const interval = Duration(hours: 20);

  Directory get folder =>
      Directory(p.join(p.dirname(databaseFile.path), 'snapshots'));

  String _stem() => p.basenameWithoutExtension(databaseFile.path);

  /// The copies there are, newest first.
  ///
  /// Those stamped in the future ([_isAhead]) come after all others: what
  /// was taken since under the present clock is newer, whatever its name
  /// says (#547).
  Future<List<File>> list({DateTime? now}) async {
    if (!await folder.exists()) return const [];
    final prefix = '${_stem()}-';
    final copies = <File>[
      await for (final entry in folder.list())
        if (entry is File &&
            p.basename(entry.path).startsWith(prefix) &&
            entry.path.endsWith('.sqlite'))
          entry,
    ];
    // The name carries the time, so it sorts as it was taken.
    copies.sort((a, b) => p.basename(b.path).compareTo(p.basename(a.path)));
    final at = (now ?? DateTime.now()).toUtc();
    return [
      ...copies.where((copy) => !_isAhead(copy, at)),
      ...copies.where((copy) => _isAhead(copy, at)),
    ];
  }

  /// Whether [copy] is stamped more than a day after [at]: taken under a
  /// clock set wrong (by hand, or a portable copy on a computer that was),
  /// or the present clock is the wrong one.
  bool _isAhead(File copy, DateTime at) =>
      takenAt(copy)?.isAfter(at.add(const Duration(days: 1))) ?? false;

  /// When [file] was taken, read from its name.
  DateTime? takenAt(File file) {
    final match = RegExp(
      r'-(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})\.sqlite$',
    ).firstMatch(p.basename(file.path));
    if (match == null) return null;
    final parts = [for (var i = 1; i <= 6; i++) int.parse(match.group(i)!)];
    return DateTime.utc(
      parts[0],
      parts[1],
      parts[2],
      parts[3],
      parts[4],
      parts[5],
    );
  }

  /// Takes one through [write] when the newest is older than [interval],
  /// and drops the ones past [keep]. Answers the new copy, or null when
  /// none was due.
  ///
  /// [write] is `AppDatabase.snapshotTo`. The copy is written under a
  /// temporary name and renamed when complete, so a copy cut off half way
  /// is never mistaken for one.
  Future<File?> takeIfDue(
    Future<void> Function(String path) write, {
    DateTime? now,
  }) async {
    final at = (now ?? DateTime.now()).toUtc();
    final existing = await list(now: at);
    // A household that has just been encrypted must not keep a week of
    // readable copies beside its encrypted database: they are replaced at
    // once rather than aging out.
    final readable = await _isPlaintext(databaseFile)
        ? const <File>[]
        : [
            for (final copy in existing)
              if (await _isPlaintext(copy)) copy,
          ];
    // Taken as the newest, a copy from the future kept every later one from
    // being due until real time caught up with it (#474). It says nothing
    // about when the last one was taken.
    final current = [
      for (final copy in existing)
        if (!_isAhead(copy, at)) copy,
    ];
    final newest = current.isEmpty ? null : takenAt(current.first);
    if (readable.isEmpty &&
        newest != null &&
        at.difference(newest) < interval) {
      return null;
    }

    await folder.create(recursive: true);
    await excludeFromBackup(folder.path);
    await _deleteLeftoverParts();
    final name = '${_stem()}-${_stamp(at)}.sqlite';
    final partial = File(p.join(folder.path, '$name.part'));
    if (await partial.exists()) await partial.delete();
    final File copy;
    try {
      await write(partial.path);
      copy = await partial.rename(p.join(folder.path, name));
    } on Object {
      // A copy cut off by a full disk is of use to nobody, and under its
      // own stamp nothing would ever remove it (#406).
      await deleteQuietly(partial);
      rethrow;
    }

    // Those from the future go last in [list] and so first here, one for
    // every copy taken under the present clock. All at once they would be
    // gone after one start of a computer whose clock has fallen back years,
    // and they are the good ones there (#547). Compared by name: every
    // listing makes new [File]s, and none of them equals another.
    final gone = {for (final copy in readable) p.basename(copy.path)};
    final kept = [
      for (final copy in await list(now: at))
        if (!gone.contains(p.basename(copy.path))) copy,
    ];
    for (final old in [...readable, ...kept.skip(keep)]) {
      try {
        await old.delete();
      } on FileSystemException {
        // Next time.
      }
    }
    return copy;
  }

  /// Removes every copy. For a household that is deleted: its copies hold
  /// the same emergency cards and must not outlive it.
  ///
  /// The damaged database [restore] set aside goes too, with its journals
  /// (#406): it is the whole household as it was before the restore, and
  /// on a device without encryption it is readable. So does a copy a
  /// restore was cut off in. What "start over" set aside stays.
  Future<void> clear() async {
    if (await folder.exists()) await folder.delete(recursive: true);
    final directory = databaseFile.parent;
    if (!await directory.exists()) return;
    final damaged = '${p.basename(databaseFile.path)}.damaged-';
    await for (final entry in directory.list(followLinks: false)) {
      if (entry is! File) continue;
      final name = p.basename(entry.path);
      if (name.startsWith(damaged) && !name.contains('.locked-')) {
        await deleteQuietly(entry);
      }
    }
    await _discardIncoming();
  }

  /// Removes what an earlier run left half written and did not get to
  /// remove: the app stopped in the middle of a copy. Only ones an hour
  /// old, so that a copy another window is taking right now stays.
  Future<void> _deleteLeftoverParts() async {
    final now = DateTime.now().toUtc();
    final prefix = '${_stem()}-';
    await for (final entry in folder.list(followLinks: false)) {
      if (entry is! File) continue;
      final name = p.basename(entry.path);
      if (!name.startsWith(prefix) || !name.endsWith('.sqlite.part')) continue;
      try {
        final modified = (await entry.stat()).modified.toUtc();
        if (now.difference(modified) < const Duration(hours: 1)) continue;
      } on FileSystemException {
        continue;
      }
      await deleteQuietly(entry);
    }
    // And a copy a restore was cut off in, which has served its purpose or
    // never will.
    try {
      final modified = (await _incoming.stat()).modified.toUtc();
      if (now.difference(modified) >= const Duration(hours: 1)) {
        await _discardIncoming();
      }
    } on FileSystemException {
      // Next time.
    }
  }

  File get _incoming => File('${databaseFile.path}$_restoringSuffix');

  Future<void> _discardIncoming() async {
    for (final suffix in const ['', ..._journalSuffixes]) {
      await deleteQuietly(File('${_incoming.path}$suffix'));
    }
  }

  /// Puts [snapshot] in place of the database, which must be closed.
  ///
  /// The damaged file is not deleted: it is renamed beside itself with
  /// the time, together with the journal files SQLite keeps next to it.
  /// What is in it may still be wanted, and the one thing this must never
  /// do is turn a damaged household into a missing one.
  ///
  /// It used to make room first and copy afterwards. Where the copy then
  /// failed -- a full disk is enough -- nothing had the database's name any
  /// more, and the next attempt to open it created an empty household
  /// (#497). Now the copy is written beside the database, flushed and
  /// checked while the database is still in its place, and only then do the
  /// two change names. A failure puts everything back and throws. An app
  /// that is stopped between the renames leaves the damaged file without a
  /// database beside it, which [putBackDamagedDatabase] undoes at the next
  /// start.
  Future<void> restore(File snapshot, {DateTime? now}) async {
    final stamp = _stamp((now ?? DateTime.now()).toUtc());
    final path = databaseFile.path;
    final incoming = _incoming;
    await _discardIncoming();
    try {
      await copyFile(snapshot, incoming.path);
      await flushFile(incoming);
      if (await incoming.length() != await snapshot.length() ||
          !(opensCleanly?.call(incoming) ?? true)) {
        throw FileSystemException('The copy is not sound', incoming.path);
      }
      for (final suffix in _journalSuffixes) {
        await deleteQuietly(File('${incoming.path}$suffix'));
      }
    } on Object {
      await _discardIncoming();
      rethrow;
    }

    try {
      // The database before its journals: from its rename on it is missing
      // under its own name, which is how the next start recognises a
      // restore that stopped here. No journal may still be there when the
      // copy takes the name -- SQLite would roll it into the copy.
      for (final suffix in const ['', ..._journalSuffixes]) {
        final file = File('$path$suffix');
        if (await file.exists()) {
          await rename(file, '$path.damaged-$stamp$suffix');
        }
      }
      await rename(incoming, path);
    } on Object {
      // Asked again for a moment, for the reason [renameOver] is. What does
      // not go back now does at the next start.
      for (var attempt = 0; attempt < 5; attempt++) {
        if (putBackDamagedDatabase(databaseFile)) break;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      await _discardIncoming();
      rethrow;
    }
  }

  /// Whether [file] starts with SQLite's own header, which an encrypted
  /// database does not.
  static Future<bool> _isPlaintext(File file) async {
    try {
      final handle = await file.open();
      try {
        final head = await handle.read(16);
        return String.fromCharCodes(head) == 'SQLite format 3\u0000';
      } finally {
        await handle.close();
      }
    } on FileSystemException {
      return false;
    }
  }

  static String _stamp(DateTime at) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${at.year}${two(at.month)}${two(at.day)}'
        'T${two(at.hour)}${two(at.minute)}${two(at.second)}';
  }
}
