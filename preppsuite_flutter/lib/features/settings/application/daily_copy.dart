import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_database_providers.dart';
import '../../../core/calendar_days.dart';
import '../../../core/database_snapshots.dart';
import '../../../core/error_log.dart';
import '../../../core/local_database_encryption.dart';

/// How the day's copies of the database are doing (#544).
///
/// They were taken once per start and in silence, and both hid when they
/// stopped: an app left open for a week had one copy, and a disk that was
/// full had none, which came out on the day the database broke.
class DailyCopyStatus {
  const DailyCopyStatus({this.newest, this.error, this.looked = false});

  /// When the newest copy was taken, or null while there is none.
  final DateTime? newest;

  /// Why the last try failed. Null once one went through again.
  final Object? error;

  /// Whether the folder has been looked into at all.
  final bool looked;

  /// How old the newest copy may get before a failure is worth a word.
  static const patience = 3;

  /// Whole calendar days since the newest copy, or null without one.
  int? daysSince({DateTime? now}) {
    final last = newest;
    if (last == null) return null;
    return calendarDaysBetween(last.toLocal(), now ?? DateTime.now());
  }

  /// Whether to say that the copies have stopped.
  ///
  /// Only when one was tried and failed. A device that lay in a drawer for
  /// a month has an old copy too, and nothing is wrong with it: the next one
  /// is half a minute away. And not at the first failure, while the copy of
  /// yesterday is still there.
  bool stopped({DateTime? now}) {
    if (error == null) return false;
    final days = daysSince(now: now);
    return days == null || days >= patience;
  }
}

/// The copies of the live database. A provider so that a test can point it
/// at a folder of its own.
final databaseSnapshotsProvider = Provider<DatabaseSnapshots>(
  (ref) => DatabaseSnapshots(
    LocalDatabaseEncryption.instance.databaseFile(localDatabaseFilePrefix),
  ),
);

class DailyCopyController extends Notifier<DailyCopyStatus> {
  var _busy = false;

  /// The time in a copy's name, which differs with every try.
  static final _stamp = RegExp(r'\d{8}T\d{6}');

  /// What the error log was last told, so that a disk that stays full for a
  /// week is one entry and not one an hour.
  String? _logged;

  @override
  DailyCopyStatus build() {
    unawaited(_look());
    return const DailyCopyStatus();
  }

  Future<void> _look() async {
    try {
      final newest = await _newest(DateTime.now());
      if (!ref.mounted || state.looked) return;
      state = DailyCopyStatus(newest: newest, looked: true);
    } on Object {
      // No folder to look into: nothing is known, and nothing is said.
    }
  }

  /// The newest copy that is not from a clock set wrong, by the rule
  /// [DatabaseSnapshots.takeIfDue] has for them (#474).
  Future<DateTime?> _newest(DateTime now) async {
    final snapshots = ref.read(databaseSnapshotsProvider);
    final latest = now.toUtc().add(const Duration(days: 1));
    for (final copy in await snapshots.list()) {
      final at = snapshots.takenAt(copy);
      if (at != null && !at.isAfter(latest)) return at;
    }
    return null;
  }

  /// Takes today's copy if there is none yet. Asked again and again while
  /// the app runs; most of the time the answer is a look into the folder.
  Future<void> takeIfDue({DateTime? now}) async {
    if (_busy) return;
    _busy = true;
    final at = now ?? DateTime.now();
    try {
      final database = ref.read(appDatabaseProvider);
      await ref
          .read(databaseSnapshotsProvider)
          .takeIfDue(database.snapshotTo, now: at);
      final newest = await _newest(at);
      if (!ref.mounted) return;
      _logged = null;
      state = DailyCopyStatus(newest: newest, looked: true);
    } on Object catch (error, stack) {
      // A full disk, a folder that cannot be written, a database that is
      // damaged: tried again within the hour, and said once it lasts.
      final text = '$error'.replaceAll(_stamp, '');
      if (text != _logged) {
        _logged = text;
        ErrorLog.instance.record(error, stack, context: 'daily copy');
      }
      var newest = ref.mounted ? state.newest : null;
      try {
        newest = await _newest(at);
      } on Object {
        // What was known before still stands.
      }
      if (!ref.mounted) return;
      state = DailyCopyStatus(newest: newest, error: error, looked: true);
    } finally {
      _busy = false;
    }
  }
}

final dailyCopyProvider =
    NotifierProvider<DailyCopyController, DailyCopyStatus>(
      DailyCopyController.new,
    );
