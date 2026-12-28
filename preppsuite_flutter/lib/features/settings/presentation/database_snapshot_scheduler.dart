import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/daily_copy.dart';

/// Takes the day's copy of the database a little after the household has
/// opened (#140), and goes on taking one a day for as long as the app is
/// open (#544). Draws nothing.
///
/// Not at once: the first seconds belong to the screen somebody opened
/// the app for. A copy of a household's database is a few hundred
/// kilobytes and takes a moment, but it takes it on the database's own
/// thread, and nothing about it is urgent.
///
/// It used to ask once per start. A computer whose app stays open, and a
/// telephone that keeps it in memory, start it about once a month; and a
/// try that failed was not made again before the next start.
class DatabaseSnapshotScheduler extends ConsumerStatefulWidget {
  const DatabaseSnapshotScheduler({super.key, this.now = DateTime.now});

  static const delay = Duration(seconds: 30);

  /// How often it is asked whether a copy is due, and so how soon after a
  /// failure the next try comes.
  static const every = Duration(hours: 1);

  /// The clock, which a test sets.
  final DateTime Function() now;

  @override
  ConsumerState<DatabaseSnapshotScheduler> createState() =>
      _DatabaseSnapshotSchedulerState();
}

class _DatabaseSnapshotSchedulerState
    extends ConsumerState<DatabaseSnapshotScheduler> {
  Timer? _timer;
  DateTime? _asked;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _timer = Timer(DatabaseSnapshotScheduler.delay, _ask);
    _lifecycle = AppLifecycleListener(onResume: _comeBack);
  }

  /// Timers stand still while a telephone keeps the app suspended, so an
  /// hour on them can be days. The clock on the wall says how long it was.
  void _comeBack() {
    final asked = _asked;
    // The first look is still to come.
    if (asked == null) return;
    final since = widget.now().difference(asked);
    // Negative after the clock was set back, which says nothing.
    if (!since.isNegative && since < DatabaseSnapshotScheduler.every) return;
    _timer?.cancel();
    _timer = Timer(DatabaseSnapshotScheduler.delay, _ask);
  }

  Future<void> _ask() async {
    if (!mounted) return;
    final now = widget.now();
    _asked = now;
    _timer = Timer(DatabaseSnapshotScheduler.every, _ask);
    await ref.read(dailyCopyProvider.notifier).takeIfDue(now: now);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
