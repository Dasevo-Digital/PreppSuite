import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

import 'durable_files.dart';
import 'error_log.dart';

/// Keeps the settings in one JSON file, and survives what happens to files
/// (#480, #496).
///
/// The household's profile with its id is in there, the crisis plan, the
/// check-in contacts and the key of the shared folder. Without the id every
/// row in the database is out of sight. So this file is written and read
/// like the household it is:
///
/// * **Written beside and renamed over**, flushed before the rename. A
///   power cut or a pulled stick leaves the previous settings.
/// * **A last good copy** (`….vorher`), brought up to date once the settings
///   themselves are in place: whatever cuts one write off leaves the other
///   file whole.
/// * **What cannot be read is not empty.** A file that is there and does
///   not answer -- a virus scanner, a loose stick -- is asked again for a
///   moment, and then the read fails. Nothing is written over a file whose
///   contents nobody has seen.
/// * **What is damaged is set aside** (`….defekt-<time>`) before the first
///   write, never written over. Its place takes the write that had not got
///   its name yet, the last good copy, or what can still be read of it.
///
/// Two windows of the app can share the file. Each writes only what it
/// changed over what is there, one at a time, and [getAll] reads again what
/// the other has written since.
///
/// Used by the carried folder on every desktop and by the installed app on
/// Windows and Linux, where the plugin's own store writes straight into the
/// file. An earlier version of the app reads the file as it is.
/// `SharedPreferencesAsync` still goes to the plugin and must not be used.
class SettingsFileStore extends SharedPreferencesStorePlatform {
  SettingsFileStore(
    this._locate, {
    this.createFolder = false,
    @visibleForTesting this.waits = _defaultWaits,
    @visibleForTesting this.readBytes = _read,
    @visibleForTesting this.rename = renameOver,
  });

  /// Where the file is. Asked on first use: an installation learns its
  /// folder from the platform, which takes a moment.
  final Future<File> Function() _locate;

  /// Whether a write may create the folder. Not for a carried one: a folder
  /// that is gone is a stick that was pulled, not one to make anew on the
  /// computer's own disk.
  final bool createFolder;

  /// How long to wait before each further attempt at a file that is there
  /// and cannot be read.
  final List<Duration> waits;
  final Future<List<int>> Function(File file) readBytes;
  final Future<void> Function(File from, String to) rename;

  static const _defaultWaits = [
    Duration(milliseconds: 50),
    Duration(milliseconds: 100),
    Duration(milliseconds: 200),
    Duration(milliseconds: 400),
    Duration(milliseconds: 800),
  ];

  static Future<List<int>> _read(File file) => file.readAsBytes();

  /// The next version while it is being written.
  static const temporarySuffix = '.neu';

  /// The last good copy.
  static const previousSuffix = '.vorher';

  /// A damaged file, followed by when it was set aside.
  static const damagedSuffix = '.defekt-';

  /// How many damaged files are kept.
  static const keepDamaged = 3;

  /// The prefix `shared_preferences` puts on every key it owns.
  static const _prefix = 'flutter.';

  /// What the settings are, changes on their way to the disk included.
  var _values = <String, Object>{};

  /// What this store changed and has not yet written; null for a removal.
  /// Kept when a write fails, and part of the next one.
  final _changes = <String, Object?>{};

  var _loaded = false;

  /// The file's text as this store last read or wrote it.
  String? _seen;

  /// What the last good copy holds, as far as this store wrote it.
  String? _kept;

  /// The file's contents are damaged, and [_values] came from elsewhere.
  var _damaged = false;

  /// They came from the file that had not got its name yet, which must have
  /// it before the next version is written under the same name.
  var _fromTemporary = false;

  /// A file that was there could not be read, waits and all. The next
  /// attempt is a single one: at the start of the app dozens of places ask
  /// for their settings, and each would wait again.
  var _unreadable = false;

  /// One thing at a time with the files.
  Future<void> _turn = Future.value();

  /// The look at the file that everybody asking meanwhile shares.
  Future<void>? _looking;

  /// The write that has not begun yet, which takes every change made until
  /// it does.
  Future<void>? _waiting;

  @override
  bool get isMock => false;

  Future<T> _inTurn<T>(Future<T> Function() work) {
    final result = _turn.then((_) => work());
    _turn = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> _look() => _looking ??= _inTurn(() async {
    _looking = null;
    await _refresh(await _locate());
  });

  /// Takes over what the file holds now, where that is not what this store
  /// last saw. Throws a [FileSystemException] when the file is there and
  /// cannot be read, and the settings have not been read before in this run
  /// or are about to be written: nothing goes over a file nobody has seen.
  Future<void> _refresh(File file, {bool toWrite = false}) async {
    final _Found found;
    try {
      found = await _find(file);
      _unreadable = false;
    } on FileSystemException {
      _unreadable = true;
      if (!_loaded || toWrite) rethrow;
      return;
    }
    final _Found(:origin, :isDamaged) = found;
    if (isDamaged && !_damaged) {
      ErrorLog.instance.record(
        FormatException('The settings file is damaged; used: ${origin.name}'),
        null,
        context: 'settings',
      );
    }
    _damaged = isDamaged;
    _fromTemporary = origin == _Origin.temporary;
    final before = _seen;
    _seen = origin == _Origin.file ? found.text : null;
    if (_loaded) {
      if (origin == _Origin.file && found.text == before) return;
      // Missing or damaged since it was read: what this store holds is newer
      // than the copy.
      if (origin == _Origin.previous || origin == _Origin.rest) return;
    }
    _values = found.values;
    _changes.forEach((key, value) {
      if (value == null) {
        _values.remove(key);
      } else {
        _values[key] = value;
      }
    });
    _loaded = true;
  }

  /// The best there is in the folder, without changing anything there.
  Future<_Found> _find(File file) async {
    final text = await _textOf(file);
    if (text != null) {
      final values = decodeSettings(text);
      if (values != null) return _Found(text, values, _Origin.file);
    }
    for (final (suffix, origin) in const [
      // The newer of the two: written after the copy, and complete.
      (temporarySuffix, _Origin.temporary),
      (previousSuffix, _Origin.previous),
    ]) {
      final beside = await _textOf(File('${file.path}$suffix'));
      final values = beside == null ? null : decodeSettings(beside);
      if (values != null) return _Found(text, values, origin);
    }
    return _Found(text, salvageSettings(text ?? ''), _Origin.rest);
  }

  /// The contents of [file], or null where there is no such file. Bytes that
  /// are no text come back as damaged text rather than as a failed read.
  Future<String?> _textOf(File file) async {
    for (var attempt = 0; ; attempt++) {
      try {
        final bytes = await readBytes(file);
        try {
          return utf8.decode(bytes);
        } on FormatException {
          // Never sound JSON, whatever the damaged characters were in.
          return '${utf8.decode(bytes, allowMalformed: true)}\u0000';
        }
      } on PathNotFoundException {
        return null;
      } on FileSystemException {
        if (_unreadable || attempt >= waits.length) rethrow;
        await Future<void>.delayed(waits[attempt]);
      }
    }
  }

  /// Writes the changes, together with whatever is changed until its turn.
  /// Throws when they did not reach the disk; they stay in memory then and
  /// go with the next write.
  Future<void> _save() => _waiting ??= _inTurn(() {
    _waiting = null;
    return _write();
  });

  Future<void> _write() async {
    final file = await _locate();
    if (createFolder) await file.parent.create(recursive: true);
    final release = await _hold(file);
    try {
      await _refresh(file, toWrite: true);
      final writing = Map.of(_changes);
      final text = jsonEncode(_values);
      if (text != _seen) {
        final next = File('${file.path}$temporarySuffix');
        if (_fromTemporary) {
          await _setDamagedAside(file);
          await rename(next, file.path);
          _fromTemporary = false;
        }
        await next.writeAsString(text, flush: true);
        await _setDamagedAside(file);
        await rename(next, file.path);
        _seen = text;
      }
      writing.forEach((key, value) {
        if (identical(_changes[key], value)) _changes.remove(key);
      });
      await _keepGoodCopy(file, text);
    } finally {
      await release();
    }
  }

  Future<void> _setDamagedAside(File file) async {
    if (!_damaged) return;
    final stamp = DateTime.now().toUtc().toIso8601String().replaceAll(
      RegExp('[-:.Z]'),
      '',
    );
    if (await file.exists()) {
      await rename(file, '${file.path}$damagedSuffix$stamp');
    }
    _damaged = false;
    final damaged = await _damagedFiles(file);
    for (final old in damaged.skip(keepDamaged)) {
      await deleteQuietly(old);
    }
  }

  /// The damaged files kept beside [file], newest first.
  static Future<List<File>> _damagedFiles(File file) async {
    final prefix = '${file.uri.pathSegments.last}$damagedSuffix';
    try {
      return [
        await for (final entry in file.parent.list(followLinks: false))
          if (entry is File && entry.uri.pathSegments.last.startsWith(prefix))
            entry,
      ]..sort((a, b) => b.path.compareTo(a.path));
    } on FileSystemException {
      return const [];
    }
  }

  /// Brings the last good copy up to the settings just written. Skipped
  /// while another write is waiting, which brings its own.
  Future<void> _keepGoodCopy(File file, String text) async {
    if (_waiting != null || text == _kept) return;
    try {
      final next = File('${file.path}$previousSuffix$temporarySuffix');
      await next.writeAsString(text, flush: true);
      await rename(next, '${file.path}$previousSuffix');
      _kept = text;
    } on FileSystemException {
      // The settings are written. The copy before stays, and the next write
      // tries again.
    }
  }

  /// "Try again" and "permission denied", which is how Linux and macOS say
  /// that another process has the lock, and Windows' "locked".
  static const _lockIsHeld = {11, 13, 33, 35};

  /// Keeps another window of the app from writing at the same time.
  ///
  /// Asked for again for two seconds and then done without: one held by a
  /// window that hangs must not keep anybody from saving, nor a file system
  /// that has no locks. The system lets go of it with the process.
  static Future<Future<void> Function()> _hold(File file) async {
    final name = file.uri.pathSegments.last;
    RandomAccessFile? handle;
    try {
      handle = await File(
        '${file.parent.path}${Platform.pathSeparator}.$name.sperre',
      ).open(mode: FileMode.append);
      for (var attempt = 0; attempt < 40; attempt++) {
        try {
          await handle.lock();
          break;
        } on FileSystemException catch (error) {
          if (!_lockIsHeld.contains(error.osError?.errorCode)) break;
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      }
    } on FileSystemException {
      // No folder, or one that cannot be written to: the write says so.
    }
    return () async {
      try {
        // Closing lets go of the lock.
        await handle?.close();
      } on FileSystemException {
        // Gone with the disk.
      }
    };
  }

  /// Adds every value in [values] whose key this store does not hold yet, in
  /// one write, and throws when that write fails.
  Future<void> putAllAbsent(Map<String, Object> values) async {
    await _look();
    var changed = false;
    for (final MapEntry(:key, :value) in values.entries) {
      final storable = _storable(value);
      if (storable == null || _values.containsKey(key)) continue;
      _values[key] = storable;
      _changes[key] = storable;
      changed = true;
    }
    if (changed) await _save();
  }

  /// Deletes the damaged files that were set aside, and the write that did
  /// not get its name. For a household that is deleted: they hold its
  /// profile and its plan.
  Future<void> forgetDamaged() => _inTurn(() async {
    final file = await _locate();
    for (final damaged in await _damagedFiles(file)) {
      await deleteQuietly(damaged);
    }
    if (!_fromTemporary) {
      await deleteQuietly(File('${file.path}$temporarySuffix'));
    }
    await deleteQuietly(File('${file.path}$previousSuffix$temporarySuffix'));
    // The copy follows the settings by itself. One that could not still says
    // what the household was.
    if (_kept != _seen) {
      await deleteQuietly(File('${file.path}$previousSuffix'));
    }
  });

  /// [value] as it is kept, or null for something this store does not keep.
  /// A number JSON has no word for would fail every write after it.
  static Object? _storable(Object? value) => switch (value) {
    final double number when !number.isFinite => null,
    bool() || num() || String() => value,
    // A list comes back from JSON as `List<dynamic>`, and
    // `shared_preferences` hands out `List<String>`.
    List() => [for (final item in value) '$item'],
    _ => null,
  };

  Future<bool> _saved() async {
    try {
      await _save();
      return true;
    } on Object catch (error, stack) {
      // False is what the caller can go by. The value is still in memory,
      // so the session behaves, and the next write takes it along.
      ErrorLog.instance.record(error, stack, context: 'settings');
      return false;
    }
  }

  @override
  Future<bool> clear() => clearWithParameters(
    ClearParameters(filter: PreferencesFilter(prefix: _prefix)),
  );

  @override
  Future<bool> clearWithParameters(ClearParameters parameters) async {
    await _look();
    final gone = [
      for (final key in _values.keys)
        if (_matches(parameters.filter, key)) key,
    ];
    for (final key in gone) {
      _values.remove(key);
      _changes[key] = null;
    }
    return _saved();
  }

  @override
  Future<Map<String, Object>> getAll() => getAllWithParameters(
    GetAllParameters(filter: PreferencesFilter(prefix: _prefix)),
  );

  @override
  Future<Map<String, Object>> getAllWithParameters(
    GetAllParameters parameters,
  ) async {
    await _look();
    return {
      for (final MapEntry(:key, :value) in _values.entries)
        if (_matches(parameters.filter, key)) key: value,
    };
  }

  static bool _matches(PreferencesFilter filter, String key) =>
      key.startsWith(filter.prefix) &&
      (filter.allowList?.contains(key) ?? true);

  @override
  Future<bool> remove(String key) {
    _values.remove(key);
    _changes[key] = null;
    return _saved();
  }

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    final storable = _storable(value);
    if (storable == null) return false;
    _values[key] = storable;
    _changes[key] = storable;
    return _saved();
  }
}

/// Deletes what the settings file left beside itself: after a household was
/// deleted, and after the device began to encrypt, since a damaged file may
/// still hold it all in the clear.
///
/// Nothing to do where the platform keeps the settings. Never throws; it is
/// the last step of something that has succeeded.
Future<void> forgetDamagedSettings() async {
  final store = SharedPreferencesStorePlatform.instance;
  if (store is! SettingsFileStore) return;
  try {
    await store.forgetDamaged();
  } on Object catch (error, stack) {
    ErrorLog.instance.record(error, stack, context: 'settings');
  }
}

/// Where the settings were found.
enum _Origin {
  /// The file itself, whole.
  file,

  /// The write that had not got its name yet.
  temporary,

  /// The last good copy.
  previous,

  /// What could still be read of a damaged file, or nothing.
  rest,
}

class _Found {
  _Found(this.text, this.values, this.origin);

  /// What the file itself holds, damaged or not; null where there is none.
  final String? text;
  final Map<String, Object> values;
  final _Origin origin;

  /// Whether the file has to be set aside before it is written: it is
  /// damaged and there is something in it.
  bool get isDamaged =>
      origin != _Origin.file && (text?.trim().isNotEmpty ?? false);
}

/// The settings in [text], or null when it is not whole.
///
/// Entries of a kind this app does not write are left out rather than
/// counted as damage.
@visibleForTesting
Map<String, Object>? decodeSettings(String text) {
  try {
    final decoded = jsonDecode(text);
    if (decoded is! Map) return null;
    return {
      for (final MapEntry(:key, :value) in decoded.entries)
        if (key is String) key: ?SettingsFileStore._storable(value),
    };
  } on FormatException {
    return null;
  }
}

/// Every entry of a damaged settings file that is still whole.
///
/// For a file with no good copy beside it: one an earlier version wrote,
/// cut off by a power cut, or with a character too many. Each setting stands
/// on its own, so what comes before the damage and what comes after it is as
/// good as it was.
@visibleForTesting
Map<String, Object> salvageSettings(String text) {
  final values = <String, Object>{};
  // Inside a value every quote is escaped, so this is an entry's beginning
  // and nothing else.
  final entry = RegExp(r'[{,]\s*("flutter\.(?:[^"\\]|\\.)*")\s*:\s*');
  var from = 0;
  while (true) {
    final start = entry.allMatches(text, from).firstOrNull;
    if (start == null) return values;
    from = start.end;
    final end = _endOfValue(text, from);
    if (end == null) continue;
    try {
      final key = jsonDecode(start.group(1)!) as String;
      final value = SettingsFileStore._storable(
        jsonDecode(text.substring(from, end)),
      );
      if (value != null) values[key] = value;
      from = end;
    } on FormatException {
      // This one is damaged. The next may not be.
    }
  }
}

/// Where the JSON value at [from] ends, or null when it does not: it was
/// cut off. A value counts only with what has to follow it, or `12` would
/// pass for the beginning of `1234`.
int? _endOfValue(String text, int from) {
  var depth = 0;
  var quoted = false;
  for (var i = from; i < text.length; i++) {
    final character = text[i];
    if (quoted) {
      if (character == r'\') i++;
      if (character == '"') quoted = false;
      continue;
    }
    switch (character) {
      case '"':
        quoted = true;
      case '[' || '{':
        depth++;
      case ']' || '}' when depth > 0:
        depth--;
      case ',' || '}' when depth == 0:
        return i;
    }
  }
  return null;
}
