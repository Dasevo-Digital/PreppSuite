import 'dart:async';

import '../../../core/error_log.dart';
import '../../../model/categories.dart';

import '../../../local_db/database.dart';
import 'bbk_client.dart';
import 'dwd_areas.dart';
import 'krisinformation_client.dart';
import 'meteoalarm_client.dart';
import 'warning_ingest.dart';
import 'warning_poll_status_store.dart';
import 'warning_region_filter.dart';
import 'warning_relevance.dart';
import 'warning_severity_l10n.dart';
import 'warning_translations.dart' show WarningLanguages;

/// What one poll did, so the caller can log or display it without having
/// to re-query.
class WarningPollResult {
  const WarningPollResult({
    required this.fetched,
    required this.newsworthy,
    required this.retired,
    required this.complete,
  });

  /// Warnings the feeds returned, before deduplication.
  final int fetched;

  /// Warnings that are new or escalated. What a notification is about is
  /// [WarningPollService.pendingNotifications]: a warning listed here may
  /// have turned out to update one that was announced, once its detail was
  /// read (#491).
  final List<NotifiableWarning> newsworthy;

  /// Warnings ended because they dropped out of the feed that listed them.
  ///
  /// The nationwide list retires only when it was read whole, and a
  /// district's warnings only when its dashboard answered (#369, #371). So
  /// a poll can retire nationwide warnings and still not be [complete],
  /// because a district did not answer. MeteoAlarm retires what a feed
  /// read to its end no longer has (#395).
  final int retired;

  /// False when at least one source could not be read. What that source
  /// listed is not retired.
  final bool complete;
}

/// Fetches both warning feeds and writes them to the local database.
///
/// This is what used to be `WarningPollFutureCall` on the server. Moving it
/// into the app removed a hop, not a capability: both feeds are public and
/// key-less, and the region filtering was already happening on the device
/// (`warning_relevance.dart`).
///
/// Deliberately free of Riverpod and of anything touching a widget tree —
/// the Android background worker runs this in a separate isolate where no
/// providers exist.
class WarningPollService {
  WarningPollService({
    required AppDatabase database,
    BbkClient? bbkClient,
    MeteoAlarmClient? meteoAlarmClient,
    KrisinformationClient? krisinformationClient,
    this.detailBudget = const Duration(seconds: 80),
    this.networkBudget,
    this.showTimeout = const Duration(seconds: 10),
    DateTime Function()? now,
  }) : _db = database,
       _bbk = bbkClient ?? BbkClient(),
       _meteoAlarm = meteoAlarmClient ?? MeteoAlarmClient(),
       _krisinformation = krisinformationClient ?? KrisinformationClient(),
       _now = now ?? DateTime.now;

  /// How long after its start a poll still asks for what the districts
  /// have and for the texts behind the warnings, so that MeteoAlarm gets
  /// its turn.
  final Duration detailBudget;

  /// How long after its start a poll still waits for the network at all;
  /// null for as long as the requests themselves may take. For the run in
  /// the background that the system ends after half a minute (#491).
  final Duration? networkBudget;

  /// How long [announce] waits for one notification to be up.
  final Duration showTimeout;

  final DateTime Function() _now;
  final AppDatabase _db;
  final BbkClient _bbk;
  final MeteoAlarmClient _meteoAlarm;
  final KrisinformationClient _krisinformation;

  late final _ingest = WarningIngest(_db);

  /// Warnings below this are not announced unless the household chose a
  /// lower level for this device (#546). A steady trickle of "minor"
  /// notifications is how people learn to ignore the channel.
  static const notifySeverityFloor = WarningSeverity.moderate;

  /// Polls for [countryCode], optionally fetching [kreisSchluessel]
  /// precisely on top of the nationwide sweep.
  ///
  /// In the order that leaves the most behind if the run is ended half way
  /// (#373, #491): the compact lists are stored first, then the texts are
  /// read, the household's own before everybody else's, and MeteoAlarm
  /// comes last. Sweden's messages to the public come before the weather in
  /// the same way (#531). [onStored] is called after each of these steps
  /// that may have brought something to announce; the caller announces once
  /// more at the end.
  Future<WarningPollResult> poll({
    required String countryCode,
    String? kreisSchluessel,
    Iterable<String> extraKreisSchluessel = const [],

    /// What the household follows: whose texts are read first. And an
    /// ended warning it does not concern is let go of after a day rather
    /// than thirty (#301); without it, every ended warning is kept for
    /// thirty days.
    WarningRegionFilter? regions,
    Future<void> Function()? onStored,
  }) async {
    final run = _PollRun(onStored);
    _answeredDistrict = null;

    // Loaded once for the whole poll and shared by both feeds. Only
    // Germany has a table to place areas with; a table that will not load
    // must not cost the warnings themselves — without it they simply
    // concern the whole country.
    DwdAreas? areas;
    if (countryCode == 'DE') {
      try {
        areas = await DwdAreas.load();
      } on Object {
        areas = null;
      }
      // One BBK source that cannot be read must not cost MeteoAlarm, which
      // comes after (#369). The poll used to end here with the error, and
      // the weather warnings of that poll were never asked for.
      try {
        await _pollBbk(
          run,
          ownDistrict: kreisSchluessel != null && kreisSchluessel.length >= 5
              ? kreisSchluessel.substring(0, 5)
              : null,
          extraDistricts: [
            for (final extra in extraKreisSchluessel)
              if (extra.length >= 5) extra.substring(0, 5),
          ],
          regions: regions,
          areas: areas,
        );
      } on Object catch (error, stack) {
        run.missed('bbk');
        ErrorLog.instance.record(error, stack, context: 'BBK-Abruf');
      } finally {
        _awaitingDetail.clear();
      }
    }

    // Before the weather, for the same reason the BBK comes before it.
    if (countryCode == 'SE') {
      try {
        await _pollKrisinformation(run, countryCode: countryCode);
      } on Object {
        run.missed('krisinformation');
      }
    }

    final slug = meteoAlarmCountrySlugs[countryCode];
    if (slug != null) {
      // Asked last, after BBK is already stored. A feed that times out or
      // arrives cut off used to throw out of the whole poll, which then
      // counted as failed and recorded no status although every German
      // warning had arrived (#46). It makes the picture incomplete, no
      // more.
      try {
        await _pollMeteoAlarm(
          run,
          slug: slug,
          countryCode: countryCode,
          areas: areas,
        );
      } on Object {
        run.missed('meteoalarm');
      }
    }

    // MeteoAlarm carries its own expiry, so those rows age out on their
    // own; this only keeps the table from growing without bound.
    await _db.pruneExpiredWarnings(
      isOwn: regions == null
          ? null
          : (warning) => isWarningRelevant(warning: warning, filter: regions),
    );
    await const WarningPollStatusStore().record(
      complete: run.complete,
      sourcesOk: run.sourcesOk,
      ownDistrict: _answeredDistrict,
    );

    return WarningPollResult(
      fetched: run.fetched,
      newsworthy: run.newsworthy,
      retired: run.retired,
      complete: run.complete,
    );
  }

  Future<void> _pollBbk(
    _PollRun run, {
    required String? ownDistrict,
    required List<String> extraDistricts,
    required WarningRegionFilter? regions,
    required DwdAreas? areas,
  }) async {
    // The own district first: its dashboard is the strongest statement
    // about a warning that also concerns a followed place (#461).
    final districts = <String>{?ownDistrict, ...extraDistricts}.toList();

    // Every list at once, none of them with its texts yet. The dashboards
    // used to wait until the texts of the whole country were read, and on
    // a day with many new warnings the time was up before the household's
    // own district was asked (#373).
    final asked = _dashboards(districts, clock: run.clock);
    final nationwide = await _bbk.fetchAll();
    final dashboards = await asked;

    // Whether a warning of the Land is for here is what the own dashboard
    // alone says, and without its answer every one of them may be (#550).
    // So it is asked once more, unless waiting for it has taken half the
    // time already.
    if (ownDistrict != null &&
        !(dashboards.first?.complete ?? false) &&
        run.clock.elapsed < detailBudget ~/ 2) {
      final again = await _dashboards([ownDistrict], clock: run.clock);
      dashboards[0] = again.single ?? dashboards[0];
    }
    // Districts whose dashboard did not answer this time, or not in full.
    // What only their dashboard knows is not in [seen], and is not over
    // (#250). The nationwide feed was read all the same, and so was every
    // other district; but the poll did not get everything, and the status
    // says so (#371).
    final unanswered = {
      for (final (i, district) in districts.indexed)
        if (!(dashboards[i]?.complete ?? false)) district,
    };
    if (unanswered.isNotEmpty) run.missed('bbk');

    if (!nationwide.complete) {
      run.missed('bbk');
    } else if (unanswered.isEmpty) {
      run.sourcesOk['bbk'] = true;
    }
    run.fetched += nationwide.warnings.length;

    // As it was before this poll, which is what "new" is measured by.
    final stored = await _db.warningsBySource(WarningSource.bbk.name);

    // What can be placed by its id alone is stored at once. The rest --
    // the DWD's map, KATWARN, BIWAPP -- names no Land there, and a row
    // without a place is a warning for everybody: a storm in Passau in the
    // banner of the whole country until its text was read. Those wait for
    // it here, for the seconds that takes.
    final compact = [
      for (final warning in nationwide.warnings)
        if (bbkRegionFromId(warning.id) != null ||
            !_isNews(warning, stored[warning.id]))
          warning,
    ];
    run.newsworthy.addAll(
      await _ingest.ingestBbk(
        compact,
        countryCode: 'DE',
        areas: areas,
        silentDistricts: unanswered,
      ),
    );

    final seen = {for (final w in nationwide.warnings) w.id};
    final placed = {for (final w in compact) w.id};
    final latest = {for (final w in nationwide.warnings) w.id: w};
    for (final (i, district) in districts.indexed) {
      final dashboard = dashboards[i];
      if (dashboard == null) continue;
      run.fetched += dashboard.warnings.length;
      run.newsworthy.addAll(
        await _ingest.ingestBbk(
          dashboard.warnings,
          countryCode: 'DE',
          regionKeyOverride: district,
          ownDistrict: ownDistrict,
          polledDistricts: {...districts},
        ),
      );
      for (final warning in dashboard.warnings) {
        // Folded in so a warning only the per-Kreis endpoint knows about
        // is not retired by the sweep below. The DWD's are all of that
        // kind: the map has them under other ids.
        seen.add(warning.id);
        placed.add(warning.id);
        final known = latest[warning.id];
        if (known == null || _isAfter(warning.startDate, known.startDate)) {
          latest[warning.id] = warning;
        }
      }
    }

    // Everything it lists is stored now, so what is still known only by
    // its Land is not for here (#546).
    if (!unanswered.contains(ownDistrict)) _answeredDistrict = ownDistrict;

    // Then the texts, the household's own first, and stored batch by
    // batch: a run that is ended has lost the one it was at.
    final plan = await _planDetails(
      latest.values,
      stored: stored,
      regions: regions,
    );
    _awaitingDetail.addAll([
      for (final batch in plan) ...batch.map((warning) => warning.id),
    ]);
    await run.announce();
    for (final batch in plan) {
      if (run.clock.elapsed >= detailBudget) break;
      final detailed = await _fetchDetails(batch, clock: run.clock);
      await _ingest.ingestBbk(
        detailed,
        countryCode: 'DE',
        areas: areas,
        silentDistricts: unanswered,
      );
      for (final warning in detailed) {
        placed.add(warning.id);
        _awaitingDetail.remove(warning.id);
      }
      await run.announce();
    }

    // Listed, and nobody has read yet where it is for. The next poll asks
    // for it first; until then this one has not got everything.
    final unread = seen.difference(placed);
    if (unread.isNotEmpty) run.missed('bbk');

    // Whether absence from this poll may end a stored warning. Not the
    // same as complete: a district dashboard that did not answer makes the
    // poll incomplete, but its own warnings are kept by [unanswered], and
    // the nationwide ones may still end (#371). An incomplete picture would
    // end warnings that are still running — see [BbkFetchResult.complete] --
    // and an unread one may be the new version of what is gone.
    if (nationwide.complete && unread.isEmpty) {
      run.retired += await _db.expireMissingWarnings(
        source: WarningSource.bbk.name,
        seenExternalIds: seen,
        keepRegionKeys: unanswered,
      );
    }
  }

  Future<void> _pollMeteoAlarm(
    _PollRun run, {
    required String slug,
    required String countryCode,
    required DwdAreas? areas,
  }) async {
    final knownStamp = await _knownStamp(slug, countryCode);
    // No time left for it is an answer that did not come.
    final left = networkBudget == null
        ? null
        : networkBudget! - run.clock.elapsed;
    if (left != null && left <= Duration.zero) {
      run.missed('meteoalarm');
      return;
    }
    final request = _meteoAlarm.fetchCountry(slug, knownStamp: knownStamp);
    final feed = left == null ? await request : await request.timeout(left);
    final warnings = feed.warnings;
    // Only a feed that is current and was read to the last entry says
    // what is over, and only that one makes the state current (#490).
    // An entry nobody can read may be any of the warnings missed, so
    // for as long as it is there the poll is incomplete and says so,
    // like one from the BBK (#369). A feed left after its head is the
    // build that was read before, and as whole as that was.
    final whole =
        !feed.isStaleAt(_now()) &&
        (warnings == null
            ? await const WarningPollStatusStore().feedWasWhole(slug)
            : feed.unreadable == 0);
    if (warnings != null) {
      run.fetched += warnings.length;
      run.newsworthy.addAll(
        await _ingest.ingestMeteoAlarm(
          warnings,
          countryCode: countryCode,
          areas: areas,
        ),
      );
      // What the feed read to its end no longer has is over (#395).
      // The DWD replaces a warning with a new version under a new
      // identifier, and the old one leaves the feed; it used to stay
      // in force until its own end, beside the new one in the list,
      // the banner, the lamp and the widget -- the higher level of a
      // warning that had been lowered, a warning lifted early. After
      // the ingest, so that a new version still finds the old one it
      // replaces.
      if (whole) {
        run.retired += await _db.expireMissingWarnings(
          source: WarningSource.meteoalarm.name,
          countryCode: countryCode,
          seenExternalIds: {
            for (final w in warnings) meteoAlarmExternalId(w),
          },
        );
      }
      // After storing, so a run that fails in between reads it again.
      await const WarningPollStatusStore().saveFeedStamp(
        slug,
        feed.stamp,
        whole: feed.unreadable == 0,
      );
    }
    // A feed that said it has not changed has answered in full: it is
    // the one last read to its end, and what that one no longer had
    // was ended then.
    if (whole) {
      run.sourcesOk['meteoalarm'] = true;
    } else {
      run.missed('meteoalarm');
    }
  }

  /// Sweden's messages to the public (#531).
  ///
  /// Whatever stops it is the caller's to catch: the weather is asked for
  /// all the same, and the messages already here stay in force.
  Future<void> _pollKrisinformation(
    _PollRun run, {
    required String countryCode,
  }) async {
    // Half of what is left at most, where the system ends the run: a
    // service that does not answer must not cost the weather its turn.
    final left = networkBudget == null
        ? null
        : (networkBudget! - run.clock.elapsed) ~/ 2;
    if (left != null && left <= Duration.zero) {
      run.missed('krisinformation');
      return;
    }
    final request = _krisinformation.fetchAll();
    final answer = left == null ? await request : await request.timeout(left);
    run.fetched += answer.messages.length;
    run.newsworthy.addAll(
      await _ingest.ingestKrisinformation(
        answer.messages,
        countryCode: countryCode,
      ),
    );
    // The messages carry no end of their own. The list is of those in
    // force, so one that is no longer on it is over -- but only a list
    // read to its last entry says that.
    if (answer.unreadable == 0) {
      run.retired += await _db.expireMissingWarnings(
        source: WarningSource.krisinformation.name,
        countryCode: countryCode,
        seenExternalIds: {
          for (final message in answer.messages) message.identifier,
        },
      );
      run.sourcesOk['krisinformation'] = true;
    } else {
      run.missed('krisinformation');
    }
    await run.announce();
  }

  /// The stamp the feed may be compared with, or null to read it in full.
  ///
  /// Null with nothing stored for this country: after the data was deleted
  /// or a backup came back, the stamp still says these warnings are here.
  /// A country that really has none has a feed of a few kilobytes.
  Future<String?> _knownStamp(String slug, String countryCode) async {
    final stored = await _db.hasWarnings(
      source: WarningSource.meteoalarm.name,
      countryCode: countryCode,
    );
    return stored ? const WarningPollStatusStore().feedStamp(slug) : null;
  }

  /// How many stored warnings without a detail one poll asks again for.
  ///
  /// Every source has a detail behind every warning (all six checked live
  /// on 2026-10-17), so a row without one is a request that failed, and
  /// asking again repairs it. The cap is for the case that proves this
  /// wrong: a source that stops serving details must cost a few requests
  /// a poll, not three hundred every fifteen minutes.
  static const detailRetriesPerPoll = 12;

  /// How many stored warnings without their translations one poll reads
  /// again, after the missing details (#357).
  static const translationRetriesPerPoll = 12;

  /// How many texts are read before they are stored and what they brought
  /// is announced: four rounds of [_workers].
  static const _detailBatch = 16;

  /// How many requests to the BBK are out at once. Four keep a weather
  /// event with many notices from serialising a refresh without opening an
  /// unbounded number of sockets.
  static const _workers = 4;

  /// Runs [task] for each of [items], [_workers] at a time.
  static Future<void> _forEach<T>(
    List<T> items,
    Future<void> Function(int index, T item) task,
  ) async {
    var next = 0;
    Future<void> worker() async {
      while (next < items.length) {
        final at = next++;
        await task(at, items[at]);
      }
    }

    await Future.wait(
      List.generate(items.length.clamp(0, _workers), (_) => worker()),
    );
  }

  /// The dashboard of each of [districts], null where it did not answer
  /// within [detailBudget].
  ///
  /// A precise dashboard is an enhancement over the nationwide feed. One
  /// offline "Meine Orte" entry must not cancel all current alerts.
  Future<List<BbkFetchResult?>> _dashboards(
    List<String> districts, {
    required Stopwatch clock,
  }) async {
    final answers = List<BbkFetchResult?>.filled(districts.length, null);
    await _forEach(districts, (i, district) async {
      final left = detailBudget - clock.elapsed;
      if (left <= Duration.zero) return;
      try {
        answers[i] = await _bbk.fetchDashboard(district).timeout(left);
      } on Object {
        answers[i] = null;
      }
    });
    return answers;
  }

  /// Whether [warning] is new, or a new version of what is [stored].
  static bool _isNews(BbkRawWarning warning, Warning? stored) {
    if (stored == null) return true;
    final sent = DateTime.tryParse(warning.startDate);
    return sent != null && isNewerVersion(sent, stored.sent);
  }

  static bool _isAfter(String a, String b) {
    final first = DateTime.tryParse(a);
    final second = DateTime.tryParse(b);
    return first != null && second != null && first.isAfter(second);
  }

  /// Which of [warnings] to read the text of, in batches, the most
  /// important first.
  ///
  /// BBK's map feed is deliberately small. Full CAP payloads are fetched
  /// only for new or changed warnings, and for stored ones that never got
  /// theirs; the rest already carry their cached text.
  ///
  /// In this order, because the time is limited: what concerns the
  /// household, by what its dashboards and the ids say, the most severe
  /// first; then what is new or changed elsewhere, or still names no
  /// place; then a detail that never arrived; and only then the
  /// translations of a warning stored before they were kept (#357). Those
  /// run for weeks and would otherwise stay German until they end, but
  /// they shared one count with the missing details, and a warning without
  /// its text waited behind them. An extreme warning goes with the
  /// household's own: a federal one is filed under the Land it was sent
  /// from until its area has been read (#307). Not the DWD's, which are
  /// many on the day there are any.
  Future<List<List<BbkRawWarning>>> _planDetails(
    Iterable<BbkRawWarning> warnings, {
    required Map<String, Warning> stored,
    required WarningRegionFilter? regions,
  }) async {
    final now = await _db.warningsBySource(WarningSource.bbk.name);
    bool first(BbkRawWarning warning) {
      if (capSeverity(warning.severity) == WarningSeverity.extreme &&
          !bbkIsDwd(warning.id)) {
        return true;
      }
      final row = now[warning.id];
      return row != null &&
          regions != null &&
          isWarningRelevant(warning: row, filter: regions);
    }

    List<BbkRawWarning> bySeverity(Iterable<BbkRawWarning> some) {
      int level(BbkRawWarning w) =>
          warningSeverityRank(capSeverity(w.severity));
      final order = some.indexed.toList()
        ..sort((a, b) {
          final byLevel = level(b.$2).compareTo(level(a.$2));
          return byLevel != 0 ? byLevel : a.$1.compareTo(b.$1);
        });
      return [for (final (_, warning) in order) warning];
    }

    final own = <BbkRawWarning>[];
    final changed = <BbkRawWarning>[];
    final missingDetail = <BbkRawWarning>[];
    final missingTranslations = <BbkRawWarning>[];
    for (final warning in warnings) {
      final before = stored[warning.id];
      if (_isNews(warning, before)) {
        (first(warning) ? own : changed).add(warning);
      } else if (lacksBbkDetail(before!)) {
        missingDetail.add(warning);
      } else if (before.translationsJson == null) {
        missingTranslations.add(warning);
      }
    }
    // Within their number, the household's own first here as well: a run
    // that was ended left them stored without their text.
    final retried = [
      ...bySeverity(missingDetail.where(first)),
      ...bySeverity(missingDetail.where((warning) => !first(warning))),
    ].take(detailRetriesPerPoll).toList();
    own.addAll(retried.where(first));

    final groups = [
      bySeverity(own),
      [
        ...bySeverity(changed),
        ...retried.where((warning) => !first(warning)),
        ...missingTranslations.take(translationRetriesPerPoll),
      ],
    ];
    return [
      for (final group in groups)
        for (var at = 0; at < group.length; at += _detailBatch)
          group.sublist(at, (at + _detailBatch).clamp(0, group.length)),
    ];
  }

  /// [warnings] with their texts, as far as [detailBudget] allows.
  ///
  /// One whose request failed comes back as it was, and is stored without
  /// its text. One the time did not reach is not in the answer at all: it
  /// has not been asked for yet.
  Future<List<BbkRawWarning>> _fetchDetails(
    List<BbkRawWarning> warnings, {
    required Stopwatch clock,
  }) async {
    final result = List<BbkRawWarning?>.filled(warnings.length, null);
    await _forEach(warnings, (i, warning) async {
      final left = detailBudget - clock.elapsed;
      if (left <= Duration.zero) return;
      try {
        result[i] = await _bbk.fetchDetails(warning).timeout(left);
      } on TimeoutException {
        // As above.
      }
    });
    return [...result.nonNulls];
  }

  /// The BBK warnings whose text this poll is about to ask for.
  ///
  /// Not announced until it is there or has failed. The text says whether
  /// a warning of the DWD only updates one that was announced (#395), and
  /// the notification is better with it.
  final _awaitingDetail = <String>{};

  /// The household's own district, once its dashboard has answered in full
  /// in this poll.
  String? _answeredDistrict;

  /// Until when it is known what the dashboard of [district], the
  /// household's own, lists (#546): now, when it answered in this poll, and
  /// otherwise the end of the last poll in which it did. A warning stored
  /// before that and still known only by its Land is not for here.
  ///
  /// The end of a poll and not the moment of the answer, because a poll
  /// writes its rows once more with their texts afterwards.
  Future<DateTime?> ownDistrictReadAt(String? district) async {
    if (district == null) return null;
    return district == _answeredDistrict
        ? DateTime.now().toUtc()
        : await const WarningPollStatusStore().ownDistrictReadAt(district);
  }

  /// How long a BBK warning that names no place waits for the detail that
  /// says where it is (#395): two rounds of the poll.
  static const unplacedDetailWait = Duration(minutes: 30);

  /// The stored warnings that should actually produce a notification: at
  /// [floor] or above, not already expired, not already announced nor
  /// being announced by another poll, and placed as well as it can be.
  ///
  /// Reads the stored rows rather than trusting the caller's list, so a
  /// crash between polling and notifying cannot lose an announcement — the
  /// `notified` flag is the record, not the in-memory list.
  ///
  /// An all-clear goes by neither its level nor its place (#555). The BBK
  /// sends all of them as minor, and who had been woken by "extreme" read
  /// that it was over only by opening the app. It is announced to whoever
  /// was told of what it ends, and to nobody else. One that does not say
  /// what it ends counts like any other message.
  Future<List<Warning>> pendingNotifications({
    required bool Function(Warning) isRelevant,
    WarningSeverity floor = notifySeverityFloor,
  }) async {
    final now = _now().toUtc();
    final lowest = warningSeverityRank(floor);

    final open = [
      for (final warning in await _db.unnotifiedWarnings(now: now))
        if (!(warning.expires?.isBefore(now) ?? false) &&
            !waitsForItsDetail(warning, now: now) &&
            !(warning.source == WarningSource.bbk.name &&
                _awaitingDetail.contains(warning.externalId)))
          warning,
    ];
    bool saysWhatItEnds(Warning warning) =>
        warning.isAllClear && warning.predecessors != null;
    final stored = open.any(saysWhatItEnds)
        ? await _db.warningsBySource(WarningSource.bbk.name)
        : const <String, Warning>{};

    return [
      for (final warning in open)
        if (saysWhatItEnds(warning)
            ? endsWhatWasAnnounced(warning, stored)
            : warningSeverityRank(warningSeverityFromName(warning.severity)) >=
                      lowest &&
                  isRelevant(warning))
          warning,
    ];
  }

  /// Whether [warning] is held back until its detail says where it is.
  ///
  /// A BBK warning whose id names no Land -- the DWD's, KATWARN's, BIWAPP's
  /// -- is placed by the area in its detail. When that request failed or
  /// the poll ran out of time, the row had no area and no key, and no key
  /// reads as "concerns everyone": the warning went out to every household
  /// in Germany in the same run, with an empty text, and the next poll
  /// placed it in the one Land it was for. It now waits for the detail,
  /// which the next poll asks for again, and for [unplacedDetailWait] at
  /// most, counted from when it was stored without one: a source that
  /// serves no detail must not keep its warnings from anybody.
  static bool waitsForItsDetail(Warning warning, {required DateTime now}) {
    if (warning.source != WarningSource.bbk.name) return false;
    if (warning.regionKey != null || !lacksBbkDetail(warning)) return false;
    final waited = now.difference(warning.updatedAt);
    // Stored "in the future" is a clock that was set back: no reason to
    // hold anything for as long as that.
    return !waited.isNegative && waited < unplacedDetailWait;
  }

  /// Announces [pending] through [show], one notification per message
  /// ([announcementsFor]), the most severe first, and returns what was
  /// shown.
  ///
  /// Each message is claimed right before its [show] and booked as told
  /// right after it (#463, #479). The foreground poll and the background
  /// worker read the same pending rows when they overlap, and the claim is
  /// what keeps the second from showing one the first is showing. Whatever
  /// ends this poll in between -- the app swiped away, the system taking
  /// the time back -- costs at most the one message under way, and that
  /// one is pending again once its claim has run out. It may then have
  /// been up already and ring a second time, which is the better of the
  /// two mistakes. All rows of a message are claimed and booked with it,
  /// because the other areas are told with the one shown.
  ///
  /// A notification that fails is given back at once and costs only
  /// itself; the first error goes on to the caller when the others are
  /// through. One that is not up after [showTimeout] keeps its claim, for
  /// it may yet appear, and is booked if it does. After the second of
  /// those the plugin is taken to be gone, and the rest stay pending. The
  /// same goes for a database that is locked for longer than it waits
  /// (#553): once costs the one message, twice the rest of this call.
  Future<List<Warning>> announce(
    List<Warning> pending, {
    required WarningRegionFilter filter,
    required Future<void> Function(Warning warning) show,
  }) async {
    final messages = <String, List<Warning>>{};
    for (final warning in pending) {
      (messages[_messageKey(warning)] ??= []).add(warning);
    }
    final shown = <Warning>[];
    (Object, StackTrace)? failure;
    var unanswered = 0;
    for (final next in announcementsFor(pending, filter: filter)) {
      final claimedAt = _now();
      final List<Warning> claimed;
      try {
        claimed = await _db.claimWarningsForNotification(
          messages[_messageKey(next)]!,
          now: claimedAt,
        );
      } on Object catch (error, stack) {
        failure ??= (error, stack);
        if (++unanswered == 2) break;
        continue;
      }
      if (claimed.isEmpty) continue;
      // From what this run got: another poll may have taken an area.
      final warning = announcementsFor(claimed, filter: filter).single;

      var up = false;
      Future<void> tell() async {
        await show(warning);
        up = true;
        await _db.confirmWarningNotifications(claimed, claimedAt: claimedAt);
      }

      try {
        await tell().timeout(showTimeout);
        shown.add(warning);
      } on TimeoutException catch (error, stack) {
        failure ??= (error, stack);
        if (++unanswered == 2) break;
      } on Object catch (error, stack) {
        failure ??= (error, stack);
        if (!up) {
          await _db.releaseWarningNotifications(claimed, claimedAt: claimedAt);
        }
      }
    }
    if (failure case (final error, final stack)) {
      Error.throwWithStackTrace(error, stack);
    }
    return shown;
  }

  /// Marks [warnings] as told. Pass all of [pendingNotifications], not only
  /// what [announcementsFor] chose: the other areas of an announced
  /// message were told with it.
  Future<void> markNotified(List<Warning> warnings) {
    return _db.markWarningsNotified(warnings);
  }
}

/// What one poll has found so far.
class _PollRun {
  _PollRun(this._onStored);

  final Future<void> Function()? _onStored;
  final clock = Stopwatch()..start();
  final newsworthy = <NotifiableWarning>[];
  var fetched = 0;
  var retired = 0;
  var complete = true;

  /// Per feed, for the status: whether each one asked answered in full.
  final sourcesOk = <String, bool>{};

  /// [source] did not say everything it had to say.
  void missed(String source) {
    complete = false;
    sourcesOk[source] = false;
  }

  var _announcing = true;

  /// Announces what is stored so far. What goes wrong with it must not
  /// cost the rest of the poll, and is not tried again before its end,
  /// when the caller announces what is left.
  Future<void> announce() async {
    if (!_announcing) return;
    try {
      await _onStored?.call();
    } on Object catch (error, stack) {
      _announcing = false;
      ErrorLog.instance.record(error, stack, context: 'Warnung melden');
    }
  }
}

/// What of [pending] goes out as a notification: one per message (#395),
/// the most severe first, because whatever ends the run early ends the
/// rest of the list with it (#479).
///
/// MeteoAlarm keeps a row per message and area, and one message can name
/// dozens of areas. A household that follows a Land, or none, would
/// have had a notification for every one of them, all saying the same.
/// The one shown is the area nearest the household by
/// [warningRelevanceRank], the first of them at a tie; the others are
/// booked as told with it ([WarningPollService.announce]).
List<Warning> announcementsFor(
  List<Warning> pending, {
  required WarningRegionFilter filter,
}) {
  final chosen = <String, Warning>{};
  for (final warning in pending) {
    final message = _messageKey(warning);
    final held = chosen[message];
    if (held == null ||
        warningRelevanceRank(warning: warning, filter: filter) >
            warningRelevanceRank(warning: held, filter: filter)) {
      chosen[message] = warning;
    }
  }
  int level(Warning warning) =>
      warningSeverityRank(warningSeverityFromName(warning.severity));
  // By level and otherwise in the order they came; `sort` alone does not
  // keep that.
  final order = chosen.values.indexed.toList()
    ..sort((a, b) {
      final byLevel = level(b.$2).compareTo(level(a.$2));
      return byLevel != 0 ? byLevel : a.$1.compareTo(b.$1);
    });
  return [for (final (_, warning) in order) warning];
}

/// The message a stored row belongs to: a MeteoAlarm message has a row per
/// area, every other warning is a message of its own.
String _messageKey(Warning warning) =>
    warning.source == WarningSource.meteoalarm.name
    ? '${warning.source}\u0000${meteoAlarmMessageId(warning.externalId)}'
    : '${warning.source}\u0000${warning.externalId}';
