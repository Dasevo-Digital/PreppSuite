import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../model/categories.dart';

import '../../../local_db/database.dart';
import 'bbk_client.dart';
import 'cap_text.dart';
import '../../household/application/german_states.dart';
import '../../household/application/swedish_counties.dart';
import 'dwd_areas.dart';
import 'krisinformation_client.dart';
import 'meteoalarm_client.dart';
import 'warning_region_key.dart';
import 'warning_translations.dart';
import 'warning_severity_l10n.dart';

/// A warning worth telling the user about, with the reason it qualified.
typedef NotifiableWarning = ({String source, String externalId});

/// One row ready to write, and whether it is worth announcing.
typedef _Prepared = ({
  bool newsworthy,
  WarningsCompanion row,
  NotifiableWarning key,
});

/// Maps both feeds' structurally different payloads onto the local
/// `warnings` table, deduplicating by `(source, externalId)`.
///
/// Ported from the server's `WarningNormalizer` when the app took over
/// fetching. The rule it exists to enforce is unchanged and is the reason
/// this is not just an insert: an existing row is only rewritten when the
/// source's `sent` timestamp actually moved, so re-polling an unchanged
/// warning is a no-op instead of churn that would look like news.
class WarningIngest {
  const WarningIngest(this._db);

  final AppDatabase _db;

  /// Upserts [warnings] and returns the ones worth notifying about.
  Future<List<NotifiableWarning>> ingestBbk(
    List<BbkRawWarning> warnings, {
    required String countryCode,

    /// Set when these came from a precise per-Kreis fetch, in which case
    /// the Kreisschlüssel is a better `regionKey` than the state code
    /// guessed from the warning id.
    String? regionKeyOverride,

    /// The household's own district, and every district this poll asks a
    /// dashboard for (#461). With them a district may take a warning over
    /// from another district; see [_movesToDistrict]. Null leaves a stored
    /// district as it is.
    String? ownDistrict,
    Set<String>? polledDistricts,

    /// Districts whose dashboard was asked in this poll and did not answer.
    /// A new version of a warning that was for one of them still is, for all
    /// anybody knows (#550): these [warnings] name the Land alone, and the
    /// dashboard that would say more is the one that is silent.
    Set<String> silentDistricts = const {},

    /// Last resort for the warnings whose id names no state — KATWARN's
    /// do not. See [_bbkRegionKey].
    DwdAreas? areas,
  }) async {
    // One query for the whole source, instead of one per warning inside the
    // loop below. See [AppDatabase.warningsBySource].
    final existing = await _db.warningsBySource(WarningSource.bbk.name);
    final notifiable = <NotifiableWarning>[];
    final rows = <WarningsCompanion>[];

    // The DWD's rows by their CAP identifier, whatever the feed put before
    // it: the nationwide map writes `dwdmap.`, and a reference is matched
    // even where another feed of the BBK writes it otherwise.
    Map<String, Warning>? dwdByCapId;
    Warning? referenced(String id) =>
        existing[id] ??
        (dwdByCapId ??= {
          for (final row in existing.values)
            if (bbkIsDwd(row.externalId)) _capIdentifier(row.externalId): row,
        })[_capIdentifier(id)];

    for (final warning in warnings) {
      final stored = existing[warning.id];
      final result = _prepare(
        existing: stored,
        movesDistrict:
            regionKeyOverride != null &&
            _movesToDistrict(
              stored?.regionKey,
              regionKeyOverride,
              ownDistrict: ownDistrict,
              polledDistricts: polledDistricts,
            ),
        keepsDistrict:
            regionKeyOverride == null &&
            silentDistricts.contains(stored?.regionKey),
        // The version a DWD update replaces, which its detail names (#395).
        // Each update has a new id, and each was announced again. Only
        // the DWD's: an update of a civil-protection warning can carry
        // new instructions, and is announced as before.
        predecessors: [
          if (bbkIsDwd(warning.id) && warning.messageType != allClearType)
            for (final id in warning.references) ?referenced(id),
        ],
        source: WarningSource.bbk,
        externalId: warning.id,
        countryCode: countryCode,
        regionKey: _bbkRegionKey(
          warning,
          override: regionKeyOverride,
          areas: areas,
        ),
        severity: capSeverity(warning.severity),
        eventType: warning.eventTitleDe,
        headline: warning.eventTitleDe,
        description: warning.description,
        instruction: warning.instruction,
        areaDescription: warning.areaDescription,
        senderContact: warning.senderContact,
        polygonsJson: warning.polygons.isEmpty
            ? null
            : jsonEncode(warning.polygons),
        translationsJson: switch (warning.translations) {
          final translations? => encodeWarningTranslations(translations),
          null => null,
        },
        messageType: warning.messageType,
        eventCode: warning.eventCode,
        references: warning.references,
        effective: _parseDateTime(warning.startDate) ?? DateTime.now().toUtc(),
        expires: null,
        sent: _parseDateTime(warning.startDate) ?? DateTime.now().toUtc(),
      );
      if (result == null) continue;
      rows.add(result.row);
      if (result.newsworthy) notifiable.add(result.key);
    }

    // One transaction for the whole feed rather than one per warning.
    await _db.upsertWarnings(rows);
    return notifiable;
  }

  /// [areas] turns MeteoAlarm's area names into keys the region filter
  /// can match. Only Germany has one; elsewhere the names stay unplaced
  /// and the warnings count for the whole country, which is what they did
  /// before and is the safe reading.
  Future<List<NotifiableWarning>> ingestMeteoAlarm(
    List<MeteoAlarmRawWarning> warnings, {
    required String countryCode,
    DwdAreas? areas,
  }) async {
    final existing = await _db.warningsBySource(
      WarningSource.meteoalarm.name,
    );
    final notifiable = <NotifiableWarning>[];
    final rows = <WarningsCompanion>[];

    // Where a new version finds the one it replaces (#395). The DWD gives
    // every new version a new identifier -- the moment it was sent and a
    // new UUID -- and this feed does not say which one it replaces.
    final byEventAndArea = <(String, String, String), List<Warning>>{};
    for (final row in existing.values) {
      final area = row.areaDescription;
      if (area == null) continue;
      (byEventAndArea[(row.countryCode, row.eventType, area)] ??= []).add(row);
    }

    for (final warning in warnings) {
      if (warning.identifier.isEmpty) continue;

      final sent = _parseDateTime(warning.sent);
      if (sent == null) continue;
      final effective = _parseDateTime(warning.onset) ?? sent;
      final expires = _parseDateTime(warning.expires);

      final externalId = meteoAlarmExternalId(warning);
      final stored = existing[externalId];
      final result = _prepare(
        existing: stored,
        predecessors: stored != null
            ? const []
            : [
                // A row an older version stored under the message alone,
                // before its areas were told apart. Its announcement
                // covers every area of the message.
                if (externalId != warning.identifier)
                  ?existing[warning.identifier],
                // The same event for the same area, in force while this
                // one is: the version it updates, or one it continues.
                // Every update the DWD issues used to be announced as a
                // warning of its own. A higher level is still news, and
                // the DWD names a higher level differently ("significant
                // icy surfaces"), so that is new anyway. Not for a
                // cancellation, which says something new.
                if (warning.messageType != allClearType)
                  for (final earlier
                      in byEventAndArea[(
                            countryCode,
                            warning.event,
                            warning.areaDesc,
                          )] ??
                          const <Warning>[])
                    if (_overlaps(earlier, effective, expires)) earlier,
              ],
        source: WarningSource.meteoalarm,
        externalId: externalId,
        countryCode: countryCode,
        // Never the area description itself. It is words, and the
        // region filter compares keys — a key it cannot match does not
        // read as "somewhere else", it reads as nowhere, and the warning
        // is dropped. Measured against a live feed: 121 severe-weather
        // warnings, not one of which reached a household that had set a
        // region. Null instead means "concerns everyone", which is the
        // safe reading for a warning that cannot be placed.
        regionKey: warning.areaDesc.isEmpty
            ? null
            : areas?.regionKeyFor(warning.areaDesc),
        severity: capSeverity(warning.severity),
        eventType: warning.event,
        headline: warning.title,
        description: warning.areaDesc.isEmpty ? null : warning.areaDesc,
        instruction: null,
        areaDescription: warning.areaDesc.isEmpty ? null : warning.areaDesc,
        senderContact: null,
        polygonsJson: null,
        effective: effective,
        expires: expires,
        sent: sent,
      );
      if (result == null) continue;
      rows.add(result.row);
      if (result.newsworthy) notifiable.add(result.key);
    }

    // One transaction for the whole feed rather than one per warning.
    await _db.upsertWarnings(rows);
    return notifiable;
  }

  /// Sweden's messages to the public (#531).
  ///
  /// Every update of one has a new identifier, and it is announced: like
  /// one of the BBK's civil-protection warnings it can carry new
  /// instructions. The one it replaces is ended by the poll, because the
  /// list has it no longer.
  Future<List<NotifiableWarning>> ingestKrisinformation(
    List<KrisinformationMessage> messages, {
    required String countryCode,
  }) async {
    final existing = await _db.warningsBySource(
      WarningSource.krisinformation.name,
    );
    final notifiable = <NotifiableWarning>[];
    final rows = <WarningsCompanion>[];
    for (final message in messages) {
      final kind = switch (message.event?.toLowerCase()) {
        'alert' => 'Alert',
        'update' => 'Update',
        'cancel' => allClearType,
        _ => null,
      };
      final result = _prepare(
        existing: existing[message.identifier],
        source: WarningSource.krisinformation,
        externalId: message.identifier,
        countryCode: countryCode,
        regionKey: swedishRegionKey(message.areas),
        // The list names no level. It is the one Sveriges Radio, which
        // sends these messages, gives every one of them in its own
        // interface: they go out for a danger to life, health or property.
        severity: WarningSeverity.severe,
        // What happened is in the text alone.
        eventType: kind == null ? message.event ?? _vma : _vma,
        headline: message.headline,
        description: message.text.isEmpty ? null : message.text,
        instruction: null,
        areaDescription: _areaNames(message.areas),
        senderContact: message.sender,
        polygonsJson: null,
        messageType: kind,
        effective: message.published,
        expires: null,
        sent: message.sent,
      );
      if (result == null) continue;
      rows.add(result.row);
      if (result.newsworthy) notifiable.add(result.key);
    }
    await _db.upsertWarnings(rows);
    return notifiable;
  }

  static const _vma = 'VMA';

  static String? _areaNames(List<String> areas) {
    final names = areas.where((name) => name.isNotEmpty).toSet();
    return names.isEmpty ? null : names.join(', ');
  }

  /// Prepares one warning's row and reports whether it is newsworthy.
  ///
  /// Newsworthy means new, or escalated to a higher severity. The sources
  /// reissue warnings constantly with corrected wording or a shifted end
  /// time; announcing every one of those is how a warning channel gets
  /// muted, which is the one thing it cannot survive.
  ///
  /// [existing] is passed in rather than looked up: the caller has already
  /// loaded every row of this source in one query, and this used to repeat
  /// that lookup per warning. Returns null when there is nothing to write.
  ///
  /// [predecessors] are stored rows this one continues under another id.
  /// One of them announced at this level or higher has told the household
  /// already, so this one is not news, and it counts as announced (#395).
  ///
  /// [movesDistrict] says that [regionKey], a district, replaces the other
  /// district the row is stored under (#461), and [keepsDistrict] that the
  /// district it is stored under stands, whatever [regionKey] says (#550).
  _Prepared? _prepare({
    required Warning? existing,
    bool movesDistrict = false,
    bool keepsDistrict = false,
    Iterable<Warning> predecessors = const [],
    required WarningSource source,
    required String externalId,
    required String countryCode,
    required String? regionKey,
    required WarningSeverity severity,
    required String eventType,
    required String headline,
    required String? description,
    required String? instruction,
    required String? areaDescription,
    required String? senderContact,
    required String? polygonsJson,
    String? translationsJson,
    String? messageType,
    String? eventCode,
    List<String> references = const [],
    required DateTime effective,
    required DateTime? expires,
    required DateTime sent,
  }) {
    // A warning for the whole country concerns everyone, whatever Land its
    // id names and whichever district's dashboard listed it (#307). Read
    // from what is stored as well, because the dashboard's pass is compact
    // and a warning stored before this was understood gets no detail again.
    final everywhere =
        source == WarningSource.bbk &&
        bbkAreaIsWholeCountry(areaDescription ?? existing?.areaDescription);
    final region = everywhere ? null : regionKey;
    final unchanged = existing != null && !isNewerVersion(sent, existing.sent);
    // A warning in the feed again after it was ended here: it dropped out
    // of one poll -- a source that flickered, a district that did not
    // answer -- and came back as it was. BBK rows carry no end of their
    // own, so being in the feed means being in force. Until #250 the
    // unchanged row was left as it was, ended, and the warning stayed out
    // of sight until its source issued a new version. A MeteoAlarm row
    // ended because its feed did not have it (#395) gets the end the feed
    // gives it back.
    final revives = existing != null && !_sameMoment(existing.expires, expires);
    final moves =
        existing != null &&
        (_narrows(existing.regionKey, region) ||
            (movesDistrict && region != null));
    if (unchanged) {
      // One exception to "unchanged is a no-op": a row that could not be
      // placed when it arrived and can be placed now. That happens when
      // this app learns a new way to read a region out of a warning --
      // and without it, the warnings already on screen keep the reading
      // that put them there, which for an unplaced warning is "concerns
      // everyone". Narrowing only, never a change to a key we already
      // have, and it is not newsworthy: nobody is notified twice because
      // the app got better at geography.
      //
      // The same holds for a Land narrowed to one of its districts (#11).
      // The nationwide feed knows most warnings only by the Land in their
      // id; the household's own district dashboard, polled after it, says
      // the same warning is for this district. Without this the district
      // never arrived, and a warning here could not be told from one at
      // the other end of the Land.
      //
      // And a row that never got its detail, getting it now: the first
      // detail request can fail, and the next poll asks again for exactly
      // these rows (#177). Or one stored before its text was made plain,
      // which is rewritten once, cleaned -- MoWaS warnings run for weeks,
      // and theirs would otherwise keep their `<br/>` until they end.
      //
      // And one way out of a Land altogether: a warning for the whole
      // country that its id filed under the Land of its sender (#307). A
      // row that was not announced stays unannounced here, so the poll
      // announces it now that it concerns this household.
      final fillsIn =
          lacksBbkDetail(existing) &&
          _hasDetail(description, instruction, areaDescription, polygonsJson);
      final widens = everywhere && existing.regionKey != null;
      // A warning stored before translations were kept, now read with
      // them (#357). Not newsworthy: the words are the same warning.
      final translates =
          existing.translationsJson == null && translationsJson != null;
      // And one stored before the type of its message was kept, so that a
      // translated title can say it ends the warning.
      final typed = existing.messageType == null && messageType != null;
      // And one stored before the code of its event was kept, so that the
      // steps for it are found (#526).
      final coded = existing.eventCode == null && eventCode != null;
      // And one whose detail was read before it was kept what it ends.
      final linked = existing.predecessors == null && references.isNotEmpty;
      // And one whose level was not given, which this app read as minor
      // until #308. Counted as moderate it may be announced now, as it
      // would have been had it come today.
      final rereads =
          severity == WarningSeverity.unknown &&
          existing.severity == WarningSeverity.minor.name;
      if (!widens &&
          !rereads &&
          !translates &&
          !typed &&
          !coded &&
          !linked &&
          !moves &&
          !fillsIn &&
          !revives &&
          // BBK only: its new text arrives plain from the detail fetch.
          // MeteoAlarm's is written as the feed has it, and a row that
          // never matched its cleaned self would be rewritten every poll.
          !(source == WarningSource.bbk && _storedAsHtml(existing))) {
        return null;
      }
    }

    // An unchanged warning keeps what it already had wherever this pass
    // brings nothing. The per-Kreis dashboard is compact -- it carries no
    // text, no area and no polygon -- and its pass rewrites the row to
    // narrow the key. Written as it came, that replaced the description,
    // the instructions and the area with nothing, for good: the warning
    // was unchanged from then on, so nothing asked again. A bomb disposal
    // in Braunschweig showed its headline and "no instructions" while
    // NINA showed the evacuation radius (#177). Nor may a pass that only
    // fills in the text widen a district back to its Land.
    String? kept(String? incoming, String? stored) =>
        incoming ?? (unchanged ? capPlainText(stored) : null);
    final placed =
        existing != null &&
            !everywhere &&
            (keepsDistrict || (unchanged && !moves))
        ? existing.regionKey
        : region;

    final escalated =
        existing != null &&
        warningSeverityRank(severity) >
            warningSeverityRank(warningSeverityFromName(existing.severity));
    final told = predecessors.any(
      (earlier) =>
          earlier.notified &&
          warningSeverityRank(warningSeverityFromName(earlier.severity)) >=
              warningSeverityRank(severity),
    );

    // The end of a warning that was announced, under the id it was
    // announced with (#555): the flood centres end theirs like that. It is
    // to be announced again although nothing rose, and carries its own id
    // among what it ends, because the row that was announced is this one.
    final endsItself =
        !unchanged &&
        existing != null &&
        existing.notified &&
        !existing.isAllClear &&
        messageType == allClearType;
    final ends = {
      ...references,
      if (endsItself) externalId,
      if (unchanged) ...predecessorsOf(existing),
    };

    final newsworthy = existing == null ? !told : escalated || endsItself;
    final wasAnnounced = (existing?.notified ?? false) || told;

    return (
      newsworthy: newsworthy,
      row: WarningsCompanion.insert(
        source: source.name,
        externalId: externalId,
        countryCode: countryCode,
        regionKey: Value(placed),
        severity: severity.name,
        eventType: eventType,
        headline: headline,
        description: Value(kept(description, existing?.description)),
        instruction: Value(kept(instruction, existing?.instruction)),
        areaDescription: Value(
          kept(areaDescription, existing?.areaDescription),
        ),
        senderContact: Value(kept(senderContact, existing?.senderContact)),
        polygonsJson: Value(kept(polygonsJson, existing?.polygonsJson)),
        // Not through [kept]: that cleans text, and this is JSON.
        translationsJson: Value(
          translationsJson ?? (unchanged ? existing.translationsJson : null),
        ),
        messageType: Value(
          messageType ?? (unchanged ? existing.messageType : null),
        ),
        eventCode: Value(eventCode ?? (unchanged ? existing.eventCode : null)),
        predecessors: Value(ends.isEmpty ? null : ends.join(' ')),
        effective: effective,
        expires: Value(expires),
        sent: sent,
        updatedAt: DateTime.now().toUtc(),
        // Re-arms the announcement only when there is something new to
        // announce; an unchanged row keeps whatever it had.
        notified: Value(!newsworthy && wasAnnounced),
      ),
      key: (source: source.name, externalId: externalId),
    );
  }

  DateTime? _parseDateTime(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value)?.toUtc();
  }
}

/// The ids of the messages [warning] updates or ends.
List<String> predecessorsOf(Warning warning) =>
    warning.predecessors?.split(' ') ?? const [];

/// Whether [allClear] ends a warning this device was told of (#555), out of
/// [stored], every row of the BBK by its id.
///
/// Through every message in between: an extreme warning that was announced,
/// lowered to a minor one that was not, and then ended is over for whoever
/// it woke.
bool endsWhatWasAnnounced(Warning allClear, Map<String, Warning> stored) {
  final byCapId = {
    for (final row in stored.values) _capIdentifier(row.externalId): row,
  };
  final seen = <String>{};
  final next = [...predecessorsOf(allClear)];
  while (next.isNotEmpty) {
    final id = _capIdentifier(next.removeLast());
    if (!seen.add(id)) continue;
    if (id == _capIdentifier(allClear.externalId)) return true;
    final row = byCapId[id];
    if (row == null) continue;
    if (row.notified) return true;
    next.addAll(predecessorsOf(row));
  }
  return false;
}

/// Whether a warning sent at [sent] is a newer version of one [stored].
///
/// To the second, as the database keeps it: with a fraction of a second in
/// the feed the same version read as a newer one of itself, each time.
bool isNewerVersion(DateTime sent, DateTime stored) =>
    sent.millisecondsSinceEpoch ~/ 1000 > stored.millisecondsSinceEpoch ~/ 1000;

/// CAP's level. `Unknown`, and anything else that is no level, reads as
/// [WarningSeverity.unknown], which counts as moderate (#308). It read as
/// minor, and a flood pre-warning without a level was never announced.
WarningSeverity capSeverity(String value) =>
    WarningSeverity.values.asNameMap()[value.trim().toLowerCase()] ??
    WarningSeverity.unknown;

/// Where a BBK warning applies, best effort, in order of trust.
///
/// 1. A precise per-Kreis fetch, where the district is known outright.
/// 2. The state in the warning's own id, which is most sources, though it
///    says who sent the warning rather than where it applies. A warning
///    for the whole country is no state at all, see [bbkAreaIsWholeCountry].
/// 3. The states its area description names.
/// 4. The state the authority that issued it sits in.
///
/// Steps three and four exist because of KATWARN: its ids carry no state
/// at all (`kat.6aa2cd02995efd5eae120ffb_public_topics`), so an
/// earthquake near Worms came out unplaced — and unplaced means
/// "concerns everyone", which put it in front of a household in
/// Braunschweig. Both only ever yield states, never a district: see
/// [DwdAreas.statesForAreaNames] for why narrowing further would be
/// dangerous.
///
/// The fourth step was added after a drinking-water alert for Lauterbach
/// in Hesse reached the same household in Lower Saxony. Its area
/// description is "Teile von Lauterbach", and that genuinely cannot be
/// placed: the warncell table holds a Lauterbach in Baden-Wurttemberg
/// and one in Thuringia, and the Hessian one is filed under
/// "Stadt Lauterbach (Hessen)", so the bare name matches neither
/// unanimously nor at all. What the warning does say is who sent it —
/// "Vogelsbergkreis meldet: ..." — and that name is in the table exactly
/// once.
///
/// Asking who warned rather than where is a weaker statement, which is
/// why it is tried last: an authority warns about its own area, but the
/// title is the only place that says so.
String? _bbkRegionKey(
  BbkRawWarning warning, {
  required String? override,
  required DwdAreas? areas,
}) {
  if (override != null) return override;

  final fromId = bbkRegionFromId(warning.id);
  if (fromId != null) return fromId;

  if (areas == null) return null;

  final description = warning.areaDescription;
  if (description != null) {
    final fromArea = areas.statesForAreaNames(
      description,
      asListed: bbkIsDwd(warning.id),
    );
    if (fromArea != null) return fromArea;
  }

  final issuer = bbkIssuerFromTitle(warning.eventTitleDe);
  if (issuer == null) return null;
  return areas.statesForAreaNames(issuer);
}

/// The authority a KATWARN title names, or null.
///
/// KATWARN titles reaching the BBK feed are machine-built to one shape:
/// `<Absender> meldet: <Warnung>`. Confirmed on the live feed against
/// both an authority that is a district ("Vogelsbergkreis meldet: Warnung
/// Trinkwasserunfall") and one that is not ("Erdbebendienst Sudwest
/// meldet: Schwaches Erdbeben ... bei Worms"). The second is the reason
/// the name is looked up rather than trusted: a seismic service is not a
/// place, finds nothing in the warncell table, and correctly leaves the
/// warning where it was.
///
/// Titles from every other source do not carry the word at all, so they
/// fall out here rather than needing to be excluded by source.
String? bbkIssuerFromTitle(String title) {
  final match = RegExp(r'^(.{3,80}?)\s+meldet:').firstMatch(title);
  final issuer = match?.group(1)?.trim();
  return issuer == null || issuer.isEmpty ? null : issuer;
}

/// BBK ids embed a state code, but not in one shape — the sources use two,
/// both confirmed against the live feeds:
///
/// - `mowas`/`dwd`: `mow.DE-HE-KS-SE106-...` → `HE` (Hesse)
/// - `lhp`/`police`: `lhp.LHP.NW.nw86768` → `NW` (North Rhine-Westphalia)
///
/// The second shape is only accepted when the two letters are actually a
/// known state code. Without that check any dot-separated pair of capitals
/// would be read as a region, and a wrong `regionKey` is worse than none:
/// none means "show it to everyone", while a wrong one hides the warning
/// from the households it concerns.
String? bbkRegionFromId(String id) {
  final withCountry = RegExp(r'DE-([A-Z]{2})-').firstMatch(id);
  if (withCountry != null) return withCountry.group(1);

  for (final match in RegExp(r'\.([A-Z]{2})\.').allMatches(id)) {
    final code = match.group(1)!;
    if (germanStateByBbkCode(code) != null) return code;
  }
  return null;
}

/// Whether a BBK warning is the DWD's. Its nationwide map writes
/// `dwdmap.2.49.0.0.276.0.DWD.PVW.…` (live on 2026-11-26); older
/// captures have `dwd.…`.
bool bbkIsDwd(String id) => id.startsWith('dwd');

/// A BBK id without the name of the feed in front of it.
String _capIdentifier(String id) => id.replaceFirst(RegExp(r'^[a-z]+\.'), '');

/// Whether [earlier] is in force at some time between [effective] and
/// [expires], an open end being no end.
bool _overlaps(Warning earlier, DateTime effective, DateTime? expires) {
  final endsBefore = earlier.expires?.isBefore(effective) ?? false;
  final startsAfter = expires != null && earlier.effective.isAfter(expires);
  return !endsBefore && !startsAfter;
}

/// Whether [a] and [b] are the same moment, as the database keeps it: to
/// the second, and whatever zone each was read in.
bool _sameMoment(DateTime? a, DateTime? b) {
  if (a == null || b == null) return a == b;
  return a.millisecondsSinceEpoch ~/ 1000 == b.millisecondsSinceEpoch ~/ 1000;
}

/// Whether a warning carries any of what only its CAP detail brings.
bool _hasDetail(
  String? description,
  String? instruction,
  String? areaDescription,
  String? polygonsJson,
) =>
    description != null ||
    instruction != null ||
    areaDescription != null ||
    polygonsJson != null;

/// Whether a stored warning's text is still the HTML the feed sent rather
/// than the plain text [capPlainText] makes of it.
bool _storedAsHtml(Warning warning) => [
  warning.description,
  warning.instruction,
  warning.areaDescription,
  warning.senderContact,
].any((text) => text != null && capPlainText(text) != text);

/// Whether a stored BBK warning still lacks its CAP detail entirely, which
/// is what the poll asks again for.
bool lacksBbkDetail(Warning warning) => !_hasDetail(
  warning.description,
  warning.instruction,
  warning.areaDescription,
  warning.polygonsJson,
);

/// Whether [next] says more precisely where a warning applies than
/// [stored]: a key where there was none, or a district where there was a
/// Land.
///
/// Any Land, not only the district's own (#307). The Land comes from the
/// warning's id, and the id names who sent it, not where it applies: a
/// warning sent in Ulm can cover Neu-Ulm, across the border in Bavaria. A
/// district's dashboard listing a warning is the strongest statement
/// there is about that district, and held to the Land of the id it left
/// the warning with a household it was meant for, filed under "elsewhere".
bool _narrows(String? stored, String? next) {
  if (next == null) return false;
  if (stored == null) return true;
  return regionKeysOf(
        stored,
      ).every((key) => germanStateByBbkCode(key) != null) &&
      _isDistrictKey(next);
}

/// Whether a warning stored under the district [stored] goes to the
/// district [next], whose dashboard lists it too (#461).
///
/// One district never narrows another ([_narrows]), so a warning for the
/// household's own district and a followed one stayed with whichever
/// dashboard listed it first. The own district is asked first, but when
/// its dashboard did not answer once -- a timeout, a 503 -- the followed
/// one had it, and kept it for as long as the source sent no new version,
/// which for a drinking-water warning can be weeks. Once that place was
/// no longer followed, or the own district was corrected, a severe warning
/// here counted as one elsewhere in the Land and left the banner. The own
/// district's dashboard is the strongest statement there is about the
/// household (#307), so it takes the warning back; and a district nobody
/// polls any more gives it up to one that is. Not newsworthy, like any
/// sharper place: the row keeps its `notified`.
bool _movesToDistrict(
  String? stored,
  String next, {
  required String? ownDistrict,
  required Set<String>? polledDistricts,
}) {
  if (stored == null || stored == next) return false;
  if (!_isDistrictKey(stored) || !_isDistrictKey(next)) return false;
  if (next == ownDistrict) return true;
  return polledDistricts != null && !polledDistricts.contains(stored);
}

/// Whether [key] names districts only, no Land.
bool _isDistrictKey(String key) => regionKeysOf(
  key,
).every((place) => place.length >= 5 && germanStateByBbkCode(place) == null);

/// The names a warning for all of Germany goes by in its CAP area.
const _wholeCountryAreas = {
  'deutschland',
  'bundesrepublik deutschland',
  'bundesgebiet',
  'gesamtes bundesgebiet',
};

/// Whether a warning's area description is the whole country (#307).
///
/// The real case is the record of the warning day in 2025: id
/// `mow.DE-NW-BN-SE030-20250911-30-001`, severity Extreme, area
/// "Deutschland". Its id reads as North Rhine-Westphalia, because that is
/// where the federal office sends from, so every household with a
/// district elsewhere had it as somebody else's: no notification, no
/// banner, and a place at the end of the list. Any federal alert would
/// have gone the same way.
///
/// By the name of the area and nothing looser. The record's `AreaId` of 0
/// looks like the same statement, but nothing says it is not simply the
/// first area of the message.
bool bbkAreaIsWholeCountry(String? areaDescription) {
  if (areaDescription == null) return false;
  return areaDescription
      .split('\n')
      .any((area) => _wholeCountryAreas.contains(area.trim().toLowerCase()));
}
