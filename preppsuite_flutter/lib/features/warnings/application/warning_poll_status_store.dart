import 'package:shared_preferences/shared_preferences.dart';

/// The last time this device could refresh official warning feeds.
class WarningPollStatusStore {
  const WarningPollStatusStore();

  static const _attemptKey = 'warningPollLastAttempt';
  static const _completeKey = 'warningPollLastComplete';
  static const _blockedKey = 'warningPollLastBlocked';

  /// One key per feed, suffixed with its name (`bbk`, `meteoalarm`,
  /// `krisinformation`).
  ///
  /// The single "last complete" above could not tell a dead BBK from a
  /// dead MeteoAlarm. A German household whose BBK refresh was current
  /// was shown an ever older warning state the whole time MeteoAlarm was
  /// down (#92), which is the symptom #46 was about in the first place.
  static const _sourcePrefix = 'warningPollLastComplete.';
  static const sources = ['bbk', 'krisinformation', 'meteoalarm'];

  /// The household's own district and when its dashboard last answered.
  /// None of [sources]: it says nothing about how current the list is.
  static const _ownDistrictKey = 'warningPollOwnDistrict';

  static const _stampPrefix = 'warningFeedStamp.';

  /// How long a feed's stamp may stand in for reading the feed.
  ///
  /// A stamp says what the feed held when this device last stored it, and
  /// the table can have moved since: an update that reads the feed
  /// differently, a table that was replaced. The half-hourly rebuild of
  /// the feed normally settles that first. This is for the day it stops
  /// doing that, and an hour is what the app calls stale anyway
  /// ([warningStaleAfter]).
  static const feedStampValidFor = Duration(hours: 1);

  /// Read afresh, not from this isolate's copy (#396). The background run
  /// writes these keys in an isolate of its own, and the open app kept
  /// what it had read at start: "stale, as of yesterday" over warnings
  /// fetched at six that morning.
  Future<WarningPollStatus> load() async {
    try {
      final prefs = await _fresh();
      return WarningPollStatus(
        lastAttempt: _parse(prefs.getString(_attemptKey)),
        lastComplete: _parse(prefs.getString(_completeKey)),
        lastBlocked: _parse(prefs.getString(_blockedKey)),
        sourceComplete: {
          for (final source in sources)
            source: ?_parse(prefs.getString('$_sourcePrefix$source')),
        },
      );
    } on Object {
      return const WarningPollStatus();
    }
  }

  /// [sourcesOk] names each feed this run asked and whether it answered
  /// in full. All of them share one timestamp with the attempt, which is
  /// how [WarningPollStatus.lagging] can tell that a feed failed in the
  /// latest run rather than in some older one.
  ///
  /// [ownDistrict] is the household's own district where its dashboard
  /// answered in full, see [ownDistrictReadAt].
  ///
  /// Handed over in one go, which a settings file (Windows, Linux, the
  /// carried folder) writes in one go too: this runs every quarter of an
  /// hour, and each of these times used to be a write of the whole file
  /// (#480).
  Future<void> record({
    required bool complete,
    Map<String, bool> sourcesOk = const {},
    String? ownDistrict,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now().toUtc().toIso8601String();
      await Future.wait([
        prefs.setString(_attemptKey, now),
        if (complete) prefs.setString(_completeKey, now),
        for (final MapEntry(key: source, value: ok) in sourcesOk.entries)
          if (ok) prefs.setString('$_sourcePrefix$source', now),
        if (ownDistrict != null)
          prefs.setStringList(_ownDistrictKey, [ownDistrict, now]),
      ]);
    } on Object {
      // A warning refresh must not be reported as failed merely because
      // its diagnostic timestamp cannot be saved.
    }
  }

  /// The end of the last poll in which the dashboard of [district], the
  /// household's own, answered in full, or null (#546).
  ///
  /// Kept with the district it is of: what the dashboard of another one
  /// listed says nothing about this one (#550). Nor does a time that has
  /// not come yet, from before the clock was set back; every warning stored
  /// until then would count as one that dashboard had left out.
  Future<DateTime?> ownDistrictReadAt(String district) async {
    try {
      final saved = (await _fresh()).getStringList(_ownDistrictKey);
      if (saved == null || saved.length != 2 || saved.first != district) {
        return null;
      }
      final at = _parse(saved.last);
      return at == null || at.isAfter(DateTime.now()) ? null : at;
    } on Object {
      return null;
    }
  }

  /// The stamp [feed] carried when it was last read to its end, or null
  /// when that is too long ago to go by.
  ///
  /// Read afresh like [load]: a stamp the background run saved is as good
  /// as one of this isolate's, and without it the open app read the whole
  /// feed again after every background run.
  Future<String?> feedStamp(String feed, {DateTime? now}) async {
    try {
      final prefs = await _fresh();
      final saved = prefs.getStringList('$_stampPrefix$feed');
      if (saved == null || saved.length < 2) return null;
      final read = _parse(saved.first);
      if (read == null) return null;
      final age = (now ?? DateTime.now().toUtc()).difference(read);
      if (age.isNegative || age >= feedStampValidFor) return null;
      return saved[1];
    } on Object {
      // Without one the feed is simply read in full.
      return null;
    }
  }

  /// Whether every entry could be read when [feedStamp]'s build of [feed]
  /// was last read to its end (#490). The same build again says the same.
  Future<bool> feedWasWhole(String feed) async {
    try {
      final saved = (await _fresh()).getStringList('$_stampPrefix$feed');
      return !(saved?.skip(2).contains(_partial) ?? false);
    } on Object {
      return true;
    }
  }

  static const _partial = 'partial';

  /// Notes that [feed] was read to its end and stored, carrying [stamp],
  /// and whether that was all of it ([feedWasWhole]).
  Future<void> saveFeedStamp(
    String feed,
    String? stamp, {
    bool whole = true,
    DateTime? now,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (stamp == null) {
        await prefs.remove('$_stampPrefix$feed');
        return;
      }
      await prefs.setStringList('$_stampPrefix$feed', [
        (now ?? DateTime.now().toUtc()).toIso8601String(),
        stamp,
        if (!whole) _partial,
      ]);
    } on Object {
      // Same reasoning as in [record].
    }
  }

  /// Notes that a scheduled poll could not run at all.
  ///
  /// Not the same as a poll that failed: this one never reached the feeds,
  /// because the local database could not be opened. It is the only trace
  /// such a run leaves, and the settings screen reads it back — a device
  /// that has quietly stopped warning must be able to say so.
  Future<void> recordBlocked() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _blockedKey,
        DateTime.now().toUtc().toIso8601String(),
      );
    } on Object {
      // Same reasoning as above.
    }
  }

  /// Forgets when each feed answered and what it was stamped with.
  ///
  /// For `forgetStoredWarnings` only. Read afresh first, so that what the
  /// background run wrote since goes too.
  Future<void> clear() async {
    final prefs = await _fresh();
    await Future.wait([
      for (final key in prefs.getKeys().toList())
        if (key == _attemptKey ||
            key == _completeKey ||
            key == _blockedKey ||
            key == _ownDistrictKey ||
            key.startsWith(_sourcePrefix) ||
            key.startsWith(_stampPrefix))
          prefs.remove(key),
    ]);
  }

  /// The preferences as stored now, including what another isolate wrote
  /// since this one first read them.
  static Future<SharedPreferences> _fresh() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return prefs;
  }

  DateTime? _parse(String? value) =>
      value == null ? null : DateTime.tryParse(value)?.toUtc();
}

class WarningPollStatus {
  const WarningPollStatus({
    this.lastAttempt,
    this.lastComplete,
    this.lastBlocked,
    this.sourceComplete = const {},
  });

  final DateTime? lastAttempt;

  /// When every feed last answered in one run.
  final DateTime? lastComplete;
  final DateTime? lastBlocked;

  /// When each feed last answered in full, by name. Empty on a device that
  /// has not polled since this was added.
  final Map<String, DateTime> sourceComplete;

  /// The feeds whose freshness decides whether this household's warnings
  /// are current: the BBK in Germany, MeteoAlarm everywhere else, and in
  /// Sweden the messages to the public with it (#531).
  static List<String> decidingSources(String countryCode) =>
      switch (countryCode) {
        'DE' => const ['bbk'],
        'SE' => const ['krisinformation', 'meteoalarm'],
        _ => const ['meteoalarm'],
      };

  /// When the warnings that matter to [countryCode] were last current.
  ///
  /// A German household is current when the BBK is. MeteoAlarm adds the
  /// European weather warnings on top, and its outage is shown on its own
  /// ([lagging]) rather than making the official German state look stale.
  /// Falls back to [lastComplete] until the device has polled once with
  /// per-feed bookkeeping.
  ///
  /// A Swedish household has two feeds that do not stand in for each
  /// other: "no weather warning and no VMA" is as old as the older of
  /// them, and not known at all until both have answered. [lastComplete]
  /// is no substitute there; it may be from before the second was asked.
  DateTime? currentAt(String countryCode) {
    final deciding = decidingSources(countryCode);
    if (deciding.length == 1) {
      return sourceComplete[deciding.single] ?? lastComplete;
    }
    DateTime? oldest;
    for (final source in deciding) {
      final at = sourceComplete[source];
      if (at == null) return null;
      if (oldest == null || at.isBefore(oldest)) oldest = at;
    }
    return oldest;
  }

  /// The feeds that did not answer in the latest run and are worth a
  /// sentence of their own: every one a country has besides the single one
  /// that decides, or each of them where two do. They were all stamped
  /// with the attempt's own timestamp, so a feed whose time differs from
  /// it failed in that run.
  List<String> lagging(String countryCode) {
    final attempt = lastAttempt;
    if (attempt == null || sourceComplete.isEmpty) return const [];
    final deciding = decidingSources(countryCode);
    final asked = {...deciding, 'meteoalarm'};
    return [
      for (final source in WarningPollStatusStore.sources)
        if (asked.contains(source) &&
            (deciding.length > 1 || source != deciding.single) &&
            sourceComplete[source] != attempt)
          source,
    ];
  }

  /// Whether the most recent thing that happened was a run that could not
  /// start. An older block that a later refresh has overtaken is history,
  /// not a state to alarm anybody about.
  bool get isBlocked {
    final blocked = lastBlocked;
    if (blocked == null) return false;
    // The newest sign of life from any feed: a run that brought the BBK
    // back after a block has overtaken it, MeteoAlarm or not.
    final times = [?lastComplete, ...sourceComplete.values];
    if (times.isEmpty) return true;
    final latest = times.reduce((a, b) => a.isAfter(b) ? a : b);
    return blocked.isAfter(latest);
  }
}
