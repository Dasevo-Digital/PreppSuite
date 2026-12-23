import 'dart:async';

import '../../../core/error_log.dart';
import '../../../model/categories.dart';

import '../../../local_db/database.dart';
import 'bbk_client.dart';
import 'dwd_areas.dart';
import 'meteoalarm_client.dart';
import 'warning_ingest.dart';
import 'warning_poll_status_store.dart';
import 'warning_region_filter.dart';
import 'warning_relevance.dart';
import 'warning_severity_l10n.dart';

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

  /// Warnings that are new or escalated — the ones a notification would be
  /// about.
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
    this.detailBudget = const Duration(seconds: 80),
    this.showTimeout = const Duration(seconds: 10),
    DateTime Function()? now,
  }) : _db = database,
       _bbk = bbkClient ?? BbkClient(),
       _meteoAlarm = meteoAlarmClient ?? MeteoAlarmClient(),
       _now = now ?? DateTime.now;

  final Duration detailBudget;

  /// How long [announce] waits for one notification to be up.
  final Duration showTimeout;

  final DateTime Function() _now;
  final AppDatabase _db;
  final BbkClient _bbk;
  final MeteoAlarmClient _meteoAlarm;

  late final _ingest = WarningIngest(_db);

  /// Warnings below this are never announced. A steady trickle of "minor"
  /// notifications is how people learn to ignore the channel.
  static const notifySeverityFloor = WarningSeverity.moderate;

  /// Polls for [countryCode], optionally fetching [kreisSchluessel]
  /// precisely on top of the nationwide sweep.
  Future<WarningPollResult> poll({
    required String countryCode,
    String? kreisSchluessel,
    Iterable<String> extraKreisSchluessel = const [],

    /// What the household follows. An ended warning it does not concern
    /// is let go of after a day rather than thirty (#301); without it,
    /// every ended warning is kept for thirty days.
    WarningRegionFilter? regions,
  }) async {
    final clock = Stopwatch()..start();
    final newsworthy = <NotifiableWarning>[];
    var fetched = 0;
    var retired = 0;
    var complete = true;
    // Per feed, for the status: whether each one asked answered in full.
    final sourcesOk = <String, bool>{};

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
    }

    if (countryCode == 'DE') {
      // One BBK source that cannot be read must not cost MeteoAlarm, which
      // comes after (#369). The poll used to end here with the error, and
      // the weather warnings of that poll were never asked for.
      try {
        final nationwide = await _bbk.fetchAll();
        final detailedNationwide = await _detailsForChanged(
          nationwide.warnings,
          clock: clock,
        );
        complete = nationwide.complete;
        sourcesOk['bbk'] = nationwide.complete;
        // Whether absence from this poll may end a stored warning. Not the
        // same as [complete]: a district dashboard that did not answer
        // makes the poll incomplete, but its own warnings are kept by
        // [unanswered], and the nationwide ones may still end (#371).
        var mayRetire = nationwide.complete;
        fetched += nationwide.warnings.length;
        newsworthy.addAll(
          await _ingest.ingestBbk(
            detailedNationwide,
            countryCode: 'DE',
            areas: areas,
          ),
        );

        final seen = {for (final w in nationwide.warnings) w.id};
        // Districts whose dashboard did not answer this time, or not in
        // full. What only their dashboard knows is not in [seen], and is
        // not over (#250).
        final unanswered = <String>{};

        final ownDistrict =
            kreisSchluessel != null && kreisSchluessel.length >= 5
            ? kreisSchluessel.substring(0, 5)
            : null;
        // The own district first: its dashboard is the strongest statement
        // about a warning that also concerns a followed place (#461).
        final districts = <String>{
          ?ownDistrict,
          for (final extra in extraKreisSchluessel)
            if (extra.length >= 5) extra.substring(0, 5),
        };
        for (final district in districts) {
          // Reserve time for the independent weather source. Optional
          // details must not keep a refresh occupied for an unbounded
          // number of calls.
          if (clock.elapsed >= detailBudget) {
            // A district-only warning may still be active. Without this
            // requested dashboard, absence from the national feed proves
            // nothing.
            complete = false;
            sourcesOk['bbk'] = false;
            mayRetire = false;
            break;
          }
          // A precise dashboard is an enhancement over the nationwide feed.
          // One offline "Meine Orte" entry must not cancel all current
          // alerts.
          try {
            final dashboard = await _bbk.fetchDashboard(district);
            final precise = await _detailsForChanged(
              dashboard.warnings,
              clock: clock,
            );
            fetched += precise.length;
            newsworthy.addAll(
              await _ingest.ingestBbk(
                precise,
                countryCode: 'DE',
                regionKeyOverride: district,
                ownDistrict: ownDistrict,
                polledDistricts: districts,
              ),
            );
            // Folded in so a warning only the per-Kreis endpoint knows
            // about is not retired by the sweep below.
            seen.addAll(precise.map((w) => w.id));
            if (!dashboard.complete) {
              unanswered.add(district);
              complete = false;
              sourcesOk['bbk'] = false;
            }
          } on Object {
            // The nationwide feed was complete. A failed optional district
            // lookup must not keep unrelated, retired nationwide warnings
            // -- nor end the ones it alone reported (#250). But the poll
            // did not get everything, and the status says so: it counted
            // as complete, and "updated" stood over a district whose
            // warnings had not been asked (#371).
            unanswered.add(district);
            complete = false;
            sourcesOk['bbk'] = false;
          }
        }

        // Only when every source answered. An incomplete picture would end
        // warnings that are still running — see [BbkFetchResult.complete].
        if (mayRetire) {
          retired += await _db.expireMissingWarnings(
            source: WarningSource.bbk.name,
            seenExternalIds: seen,
            keepRegionKeys: unanswered,
          );
        }
      } on Object catch (error, stack) {
        complete = false;
        sourcesOk['bbk'] = false;
        ErrorLog.instance.record(error, stack, context: 'BBK-Abruf');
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
        final feed = await _meteoAlarm.fetchCountry(
          slug,
          knownStamp: await _knownStamp(slug, countryCode),
        );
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
          fetched += warnings.length;
          newsworthy.addAll(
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
            retired += await _db.expireMissingWarnings(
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
        sourcesOk['meteoalarm'] = whole;
        if (!whole) complete = false;
      } on Object {
        complete = false;
        sourcesOk['meteoalarm'] = false;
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
      complete: complete,
      sourcesOk: sourcesOk,
    );

    return WarningPollResult(
      fetched: fetched,
      newsworthy: newsworthy,
      retired: retired,
      complete: complete,
    );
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

  /// How many stored warnings without a detail one pass asks again for:
  /// the nationwide feed and each district dashboard are a pass each.
  ///
  /// Every source has a detail behind every warning (all six checked live
  /// on 2026-10-17), so a row without one is a request that failed, and
  /// asking again repairs it. The cap is for the case that proves this
  /// wrong: a source that stops serving details must cost a few requests
  /// a poll, not three hundred every fifteen minutes.
  static const detailRetriesPerPoll = 12;

  /// How many stored warnings without their translations one pass reads
  /// again, after the missing details (#357); a pass as for
  /// [detailRetriesPerPoll].
  static const translationRetriesPerPoll = 12;

  /// BBK's map feed is deliberately small. Fetch full CAP payloads only for
  /// new or changed warnings, and for stored ones that never got theirs;
  /// the rest already carry their cached text. Four workers keep a weather
  /// event with many notices from serialising a refresh without opening an
  /// unbounded number of sockets.
  Future<List<BbkRawWarning>> _detailsForChanged(
    List<BbkRawWarning> warnings, {
    required Stopwatch clock,
  }) async {
    // Loaded once, before the workers start. Asked inside the loop this was
    // one query per warning, and the ingest below then asked the same
    // question again for every one of them.
    final stored = await _db.warningsBySource(WarningSource.bbk.name);
    final result = List<BbkRawWarning>.from(warnings);

    // In this order, because the time is limited: what is new or changed,
    // then a detail that never arrived, and only then the translations of
    // a warning stored before they were kept (#357). Those run for weeks
    // and would otherwise stay German until they end, but they shared one
    // count with the missing details, and a warning without its text
    // waited behind them.
    final changed = <int>[];
    final missingDetail = <int>[];
    final missingTranslations = <int>[];
    for (var at = 0; at < warnings.length; at++) {
      final warning = warnings[at];
      final existing = stored[warning.id];
      final sent = DateTime.tryParse(warning.startDate)?.toUtc();
      if (existing == null || (sent != null && sent.isAfter(existing.sent))) {
        changed.add(at);
      } else if (lacksBbkDetail(existing)) {
        missingDetail.add(at);
      } else if (existing.translationsJson == null) {
        missingTranslations.add(at);
      }
    }
    final planned = [
      ...changed,
      ...missingDetail.take(detailRetriesPerPoll),
      ...missingTranslations.take(translationRetriesPerPoll),
    ];

    var next = 0;
    Future<void> worker() async {
      while (next < planned.length && clock.elapsed < detailBudget) {
        final at = planned[next++];
        result[at] = await _bbk.fetchDetails(warnings[at]);
      }
    }

    await Future.wait(
      List.generate(planned.length.clamp(0, 4), (_) => worker()),
    );
    return result;
  }

  /// How long a BBK warning that names no place waits for the detail that
  /// says where it is (#395): two rounds of the poll.
  static const unplacedDetailWait = Duration(minutes: 30);

  /// The subset of [candidates] that should actually produce a
  /// notification: severe enough, not already expired, not already
  /// announced nor being announced by another poll, and placed as well as
  /// it can be.
  ///
  /// Reads the stored rows rather than trusting the caller's list, so a
  /// crash between polling and notifying cannot lose an announcement — the
  /// `notified` flag is the record, not the in-memory list.
  Future<List<Warning>> pendingNotifications({
    required bool Function(Warning) isRelevant,
  }) async {
    final now = _now().toUtc();
    final floor = warningSeverityRank(notifySeverityFloor);

    return [
      for (final warning in await _db.unnotifiedWarnings(now: now))
        if (warningSeverityRank(warningSeverityFromName(warning.severity)) >=
                floor &&
            !(warning.expires?.isBefore(now) ?? false) &&
            !waitsForItsDetail(warning, now: now) &&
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
  /// those the plugin is taken to be gone, and the rest stay pending.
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
      final claimed = await _db.claimWarningsForNotification(
        messages[_messageKey(next)]!,
        now: claimedAt,
      );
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
