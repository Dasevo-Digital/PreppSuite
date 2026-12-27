import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/generated/app_localizations.dart';
import 'warning_poll_status_store.dart';

/// How old the warnings on this device are, said wherever their absence
/// could be read as good news (#138).
///
/// An empty list said "no warnings for your region" whether the feeds had
/// been asked a minute ago or not for two days. On the day the network
/// goes down -- the day there is most likely to be something to warn
/// about -- that sentence is the opposite of the truth: nothing has
/// arrived because nothing could. The app knew when it last heard from
/// the feeds and said it only in the settings.
enum WarningFreshness {
  /// The household's feed answered within [warningStaleAfter].
  current,

  /// It did, but longer ago than that, or the clock cannot say how long.
  stale,

  /// It never has on this device.
  never,
}

/// Four missed rounds of the fifteen-minute poll. One missed round is a
/// tunnel or a lift; an hour is no longer a hiccup.
const warningStaleAfter = Duration(hours: 1);

/// How far the last poll may lie ahead of the clock. Clocks are put right
/// by minutes now and then; a poll further ahead than this means that the
/// clock is wrong, as on a computer that starts in 2020 after a power cut
/// because its battery is empty (#494). In UTC, so the night the clocks go
/// back is no such case.
const warningClockTolerance = Duration(minutes: 5);

/// How old the warnings are: [freshness], the time it is measured from,
/// and whether that time lies ahead of the clock.
typedef WarningAge = ({
  WarningFreshness freshness,
  DateTime? at,
  bool clockBehind,
});

/// The freshness of [status] for [countryCode] at [now].
///
/// A poll that lies ahead of the clock is out of date: how long ago it was
/// is anybody's guess. It counted as current, for years if need be.
WarningAge warningFreshness(
  WarningPollStatus status, {
  required String countryCode,
  required DateTime now,
}) {
  final at = status.currentAt(countryCode);
  if (at == null) {
    return (freshness: WarningFreshness.never, at: null, clockBehind: false);
  }
  final age = now.toUtc().difference(at.toUtc());
  final clockBehind = age < -warningClockTolerance;
  return (
    freshness: clockBehind || age > warningStaleAfter
        ? WarningFreshness.stale
        : WarningFreshness.current,
    at: at,
    clockBehind: clockBehind,
  );
}

/// The moment to measure by whether a warning has begun: [now], or the
/// last poll where that lies ahead of the clock (#494). To a clock in the
/// past every warning is still to come, and the one in force was missing
/// from the banner.
DateTime warningClock(
  WarningPollStatus? status, {
  required String countryCode,
  required DateTime now,
}) {
  if (status == null) return now;
  final fresh = warningFreshness(status, countryCode: countryCode, now: now);
  return fresh.clockBehind ? fresh.at! : now;
}

/// The poll bookkeeping, read again after every poll this app runs.
final warningPollStatusProvider = FutureProvider<WarningPollStatus>(
  (ref) => const WarningPollStatusStore().load(),
);

/// "heute 14:32", or a date with the time for anything older.
String formatWarningTime(AppLocalizations l10n, DateTime at, DateTime now) {
  final local = at.toLocal();
  final today = now.toLocal();
  final time = DateFormat.Hm(l10n.localeName).format(local);
  final sameDay =
      local.year == today.year &&
      local.month == today.month &&
      local.day == today.day;
  return sameDay
      ? l10n.warningsTimeToday(time)
      : '${DateFormat.yMMMd(l10n.localeName).format(local)} $time';
}

/// The line under "out of date": when the last poll was, and to look at
/// the clock where that is what is wrong.
String staleWarningsHint(AppLocalizations l10n, WarningAge age, DateTime now) {
  final at = age.at;
  if (at == null) return l10n.statusSituationNever;
  final time = formatWarningTime(l10n, at, now);
  return age.clockBehind
      ? l10n.statusSituationClockHint(time)
      : l10n.statusSituationStaleHint(time);
}

/// One sentence for each feed that did not answer in the latest run and is
/// not what the state as a whole is measured by
/// ([WarningPollStatus.lagging]).
///
/// The German one says that the BBK's warnings are not affected, which is
/// what matters there and nothing to say anywhere else (#531).
List<String> laggingFeedTexts(
  AppLocalizations l10n,
  WarningPollStatus status, {
  required String countryCode,
}) => [
  for (final source in status.lagging(countryCode))
    if (source == 'krisinformation')
      l10n.warningSourceLaggingKrisinformation
    else if (countryCode == 'DE')
      l10n.warningSourceLaggingMeteoAlarm
    else
      l10n.warningSourceLaggingWeather,
];
