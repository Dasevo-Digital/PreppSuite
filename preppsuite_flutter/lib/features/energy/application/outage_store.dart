import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import 'outage_food_safety.dart';

/// A running blackout: when it started, and how full the freezer is.
class OutageClock {
  const OutageClock({required this.startedAt, required this.freezerFill});

  final DateTime startedAt;
  final FreezerFill freezerFill;
}

/// Remembers the blackout across restarts.
///
/// In preferences and not in the database, for the same reason the energy
/// plan is: a note about right now, not inventory. It does travel with the
/// household's settings (`carried_settings.dart`): the fridge does not care
/// which device is looking at the clock, so a blackout started on one is
/// running on all of them, and ending it on one ends it everywhere.
///
/// It has to survive a restart all the same. A four-hour countdown that
/// resets when the app is reopened would be worse than none: the app
/// would be confidently wrong about food somebody then eats.
class OutageClockStore {
  const OutageClockStore();

  /// Tells that this device started, ended or corrected a blackout, or
  /// answered for the freezer (#444). What another device did arrives as
  /// settings do (`settings_arrival.dart`).
  static Stream<void> get changes => _changes.stream;
  static final _changes = StreamController<void>.broadcast();

  static const _startedAtKey = 'outageStartedAt';
  static const _freezerFullKey = 'outageFreezerFull';

  Future<OutageClock?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_startedAtKey);
    if (raw == null) return null;
    final startedAt = DateTime.tryParse(raw);
    // An unparseable value reads as "no blackout" rather than throwing.
    // The alternative is a screen that will not open, and the household
    // can start the clock again in one tap.
    if (startedAt == null) return null;
    return OutageClock(
      startedAt: startedAt.toUtc(),
      freezerFill: _fill(prefs),
    );
  }

  /// The start alone. The freezer answer is [saveFill]'s (#310): written
  /// here with every start, the safe assumption of a freezer never asked
  /// about became an answer nobody gave.
  Future<void> save(OutageClock clock) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _startedAtKey,
      clock.startedAt.toUtc().toIso8601String(),
    );
    _changes.add(null);
  }

  /// How full the freezer is, whether or not a blackout is running.
  Future<FreezerFill> loadFill() async =>
      _fill(await SharedPreferences.getInstance());

  /// Whether anybody has said how full the freezer is (#310). Until then
  /// the clock counts with [unansweredFill], and the screen says so.
  Future<bool> fillAnswered() async =>
      (await SharedPreferences.getInstance()).containsKey(_freezerFullKey);

  /// What the clock counts with before the question is answered (#310).
  ///
  /// The half-full freezer's 24 hours, not the full one's 48. It was
  /// "full": a half-empty freezer nobody had asked about stood at "22
  /// hours left" after 26 hours, when its food was to be thrown out. An
  /// assumption that errs has to err towards discarding too early.
  static const unansweredFill = FreezerFill.half;

  static FreezerFill _fill(SharedPreferences prefs) =>
      switch (prefs.getBool(_freezerFullKey)) {
        true => FreezerFill.full,
        false => FreezerFill.half,
        null => unansweredFill,
      };

  /// The freezer answer alone. Saving it through [save] would write the
  /// start time as well, and a screen that still showed a blackout
  /// another device had ended started it again that way (#258).
  Future<void> saveFill(FreezerFill fill) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_freezerFullKey, fill == FreezerFill.full);
    _changes.add(null);
  }

  /// The power is back. Keeps the freezer answer — it is a property of
  /// the household's freezer, not of this blackout.
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_startedAtKey);
    _changes.add(null);
  }
}
