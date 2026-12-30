import 'package:drift/drift.dart'
    show
        ApplyInterceptor,
        BatchedStatements,
        QueryExecutor,
        QueryInterceptor,
        Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/warnings/application/bbk_client.dart';
import 'package:preppsuite_flutter/features/warnings/application/dwd_areas.dart';
import 'package:preppsuite_flutter/features/warnings/application/meteoalarm_client.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_ingest.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_relevance.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

/// Counts what actually reaches SQLite.
///
/// The point of this is the shape of the traffic, not its result: a poll
/// that writes the right rows one statement at a time is still a poll that
/// costs a transaction and an fsync per warning, four times a day, in a
/// background isolate on a phone on battery. Nothing about the stored data
/// would show that, so it is counted here instead.
class _Counting extends QueryInterceptor {
  final selects = <String>[];
  final writes = <String>[];
  var batches = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    if (statement.contains('warnings')) selects.add(statement);
    return super.runSelect(executor, statement, args);
  }

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    if (statement.contains('warnings')) writes.add(statement);
    return super.runInsert(executor, statement, args);
  }

  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    if (statement.contains('warnings')) writes.add(statement);
    return super.runUpdate(executor, statement, args);
  }

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) {
    batches++;
    return super.runBatched(executor, statements);
  }
}

void main() {
  late AppDatabase db;
  late WarningIngest ingest;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    ingest = WarningIngest(db);
  });
  tearDown(() => db.close());

  BbkRawWarning raw({
    String id = 'mow.DE-HE-MKK-W220-20260811-001',
    String severity = 'Moderate',
    String startDate = '2026-08-11T08:30:54+02:00',
    String title = 'Testwarnung',
  }) {
    return BbkRawWarning(
      id: id,
      startDate: startDate,
      severity: severity,
      eventTitleDe: title,
      raw: const {},
    );
  }

  test('a new warning is newsworthy', () async {
    final result = await ingest.ingestBbk([raw()], countryCode: 'DE');

    expect(result, hasLength(1));
  });

  test('the same warning reissued unchanged is not', () async {
    // The feeds republish constantly; announcing every repeat is how a
    // warning channel gets muted.
    await ingest.ingestBbk([raw()], countryCode: 'DE');
    final second = await ingest.ingestBbk([raw()], countryCode: 'DE');

    expect(second, isEmpty);
  });

  test('a rewritten warning at the same severity is not', () async {
    await ingest.ingestBbk([raw()], countryCode: 'DE');
    final second = await ingest.ingestBbk([
      raw(startDate: '2026-08-11T09:30:54+02:00'),
    ], countryCode: 'DE');

    expect(second, isEmpty);
  });

  test(
    'a warning escalating to a higher severity is newsworthy again',
    () async {
      // The one kind of update worth a second notification.
      await ingest.ingestBbk([raw(severity: 'Moderate')], countryCode: 'DE');
      final escalated = await ingest.ingestBbk([
        raw(severity: 'Extreme', startDate: '2026-08-11T09:30:54+02:00'),
      ], countryCode: 'DE');

      expect(escalated, hasLength(1));

      final stored = await db.findWarning('bbk', raw().id);
      expect(stored!.severity, 'extreme');
      expect(
        stored.notified,
        isFalse,
        reason: 'escalation must re-arm the announcement',
      );
    },
  );

  test('a warning dropping in severity is not announced again', () async {
    await ingest.ingestBbk([raw(severity: 'Extreme')], countryCode: 'DE');
    final calmer = await ingest.ingestBbk([
      raw(severity: 'Minor', startDate: '2026-08-11T09:30:54+02:00'),
    ], countryCode: 'DE');

    expect(calmer, isEmpty);
  });

  // CAP's "Unknown": live on 2026-11-07 a flood pre-warning on the Weiße
  // Elster came without a level, read as minor and was never announced
  // (#308).
  group('a level the source did not give', () {
    test('is kept as such, and announced as a moderate one would be', () async {
      final notifiable = await ingest.ingestBbk([
        raw(severity: 'Unknown'),
      ], countryCode: 'DE');

      expect(notifiable, hasLength(1));
      final stored = await db.findWarning('bbk', raw().id);
      expect(stored!.severity, 'unknown');
      expect(stored.notified, isFalse);
    });

    test('a row an older version stored as minor is read again', () async {
      await ingest.ingestBbk([raw(severity: 'Minor')], countryCode: 'DE');

      await ingest.ingestBbk([raw(severity: 'Unknown')], countryCode: 'DE');

      final stored = await db.findWarning('bbk', raw().id);
      expect(stored!.severity, 'unknown');
      expect(stored.notified, isFalse);
    });

    test('so is a level that is none at all', () async {
      await ingest.ingestBbk([raw(severity: '')], countryCode: 'DE');

      expect((await db.findWarning('bbk', raw().id))!.severity, 'unknown');
    });
  });

  group('placing a warning whose id names no state', () {
    // KATWARN's ids carry none, so these came out unplaced — and unplaced
    // means "concerns everyone". An earthquake near Worms was pinned to
    // the top of a household in Braunschweig because of it.
    final areas = DwdAreas.parse("""
# name;district;state
Kreis Alzey-Worms;07331;RP
Kreis Bad Dürkheim;07332;RP
Rhein-Pfalz-Kreis;07338;RP
Kreis Göttingen;03159;NI
Kreis Kassel;06633;HE
""");

    BbkRawWarning katwarn({String? areaDescription, String? title}) =>
        raw(
          id: 'kat.6aa2cd02995efd5eae120ffb_public_topics',
          title: title ?? 'Testwarnung',
        ).withDetails(
          description: null,
          instruction: null,
          areaDescription: areaDescription,
          senderContact: null,
          polygons: const [],
        );

    Future<String?> storedRegionKey() async {
      final rows = await db.select(db.warnings).get();
      return rows.single.regionKey;
    }

    test('the area description places it in its state', () async {
      await ingest.ingestBbk(
        [
          katwarn(
            areaDescription:
                'Teile von LKr. Alzey-Worms, LKr. Bad Dürkheim, '
                'Rhein-Pfalz-Kreis und Umland',
          ),
        ],
        countryCode: 'DE',
        areas: areas,
      );

      expect(await storedRegionKey(), 'RP');
    });

    test('without the table it stays unplaced', () async {
      // A table that will not load must not cost the warning itself.
      await ingest.ingestBbk(
        [katwarn(areaDescription: 'Rhein-Pfalz-Kreis')],
        countryCode: 'DE',
      );

      expect(await storedRegionKey(), isNull);
    });

    test('an area spanning two states is for both, and for no third '
        '(#549)', () async {
      await ingest.ingestBbk(
        [katwarn(areaDescription: 'Kreis Kassel und Kreis Göttingen')],
        countryCode: 'DE',
        areas: areas,
      );

      expect(await storedRegionKey(), 'HE,NI');
      final row = (await db.select(db.warnings).get()).single;
      bool reaches(String own) => isWarningRelevant(
        warning: row,
        filter: WarningRegionFilter(countryCode: 'DE', ownRegionKey: own),
      );
      expect(reaches('06411'), isTrue);
      expect(reaches('03101'), isTrue);
      expect(reaches('01001'), isFalse);

      // The dashboard of one of its districts still says so.
      await ingest.ingestBbk(
        [katwarn()],
        countryCode: 'DE',
        regionKeyOverride: '03159',
      );
      expect(await storedRegionKey(), '03159');
    });

    test('a state in the id is trusted over the prose', () async {
      // Order of trust: the id is structured, the description is a
      // sentence. Only the warnings with nothing in the id fall through.
      await ingest.ingestBbk(
        [
          raw(id: 'mow.DE-HE-MKK-W220-20260811-001').withDetails(
            description: null,
            instruction: null,
            areaDescription: 'Rhein-Pfalz-Kreis',
            senderContact: null,
            polygons: const [],
          ),
        ],
        countryCode: 'DE',
        areas: areas,
      );

      expect(await storedRegionKey(), 'HE');
    });

    test('a precise per-Kreis fetch outranks both', () async {
      await ingest.ingestBbk(
        [katwarn(areaDescription: 'Rhein-Pfalz-Kreis')],
        countryCode: 'DE',
        regionKeyOverride: '03101',
        areas: areas,
      );

      expect(await storedRegionKey(), '03101');
    });

    test(
      'the district dashboard narrows a Land the feed stored (#11)',
      () async {
        // The order the poll runs in: the nationwide feed first, which knows
        // this warning only as "NI" from its id; then the household's own
        // district, which says it is for this district. The second used to
        // be dropped as "unchanged", and a warning here looked like one at
        // the other end of the Land.
        final warning = raw(id: 'mow.DE-NI-BS-W001-20261008-001');
        await ingest.ingestBbk([warning], countryCode: 'DE');
        expect(await storedRegionKey(), 'NI');

        final notifiable = await ingest.ingestBbk(
          [warning],
          countryCode: 'DE',
          regionKeyOverride: '03101',
        );
        expect(await storedRegionKey(), '03101');
        // Nobody is told twice because the place got sharper.
        expect(notifiable, isEmpty);

        // And the next nationwide round does not widen it again.
        await ingest.ingestBbk([warning], countryCode: 'DE');
        expect(await storedRegionKey(), '03101');
      },
    );

    // A warning's id names who sent it. One sent in Ulm can cover Neu-Ulm,
    // and the district's own dashboard listing it is what says so (#307).
    test('a district of another Land replaces the stored Land', () async {
      final warning = raw(id: 'mow.DE-BW-UL-W001-20261008-001');
      await ingest.ingestBbk([warning], countryCode: 'DE');
      await ingest.ingestBbk(
        [warning],
        countryCode: 'DE',
        regionKeyOverride: '09775',
      );
      expect(await storedRegionKey(), '09775');
    });

    test('one district does not replace another', () async {
      final warning = raw(id: 'mow.DE-BW-UL-W002-20261008-001');
      await ingest.ingestBbk([warning], countryCode: 'DE');
      await ingest.ingestBbk(
        [warning],
        countryCode: 'DE',
        regionKeyOverride: '09775',
      );
      await ingest.ingestBbk(
        [warning],
        countryCode: 'DE',
        regionKeyOverride: '08421',
      );
      expect(await storedRegionKey(), '09775');
    });

    // A followed district's dashboard had it in a poll where the own
    // district's did not answer. The own district takes it back, and the
    // household is not told again (#461).
    test('the own district takes a warning back from a followed one', () async {
      final warning = raw(
        id: 'mow.DE-NI-BS-W003-20261008-001',
        severity: 'Severe',
      );
      await ingest.ingestBbk(
        [warning],
        countryCode: 'DE',
        regionKeyOverride: '03103',
        ownDistrict: '03101',
        polledDistricts: const {'03101', '03103'},
      );
      expect(await storedRegionKey(), '03103');
      await db.markWarningsNotified([
        (await db.findWarning('bbk', warning.id))!,
      ]);

      final notifiable = await ingest.ingestBbk(
        [warning],
        countryCode: 'DE',
        regionKeyOverride: '03101',
        ownDistrict: '03101',
        polledDistricts: const {'03101', '03103'},
      );
      expect(await storedRegionKey(), '03101');
      expect(notifiable, isEmpty);
      expect((await db.findWarning('bbk', warning.id))!.notified, isTrue);

      // And the followed district, asked after it, does not take it again.
      await ingest.ingestBbk(
        [warning],
        countryCode: 'DE',
        regionKeyOverride: '03103',
        ownDistrict: '03101',
        polledDistricts: const {'03101', '03103'},
      );
      expect(await storedRegionKey(), '03101');
    });

    test('a district no longer polled gives a warning up', () async {
      final warning = raw(id: 'mow.DE-NI-BS-W004-20261008-001');
      await ingest.ingestBbk(
        [warning],
        countryCode: 'DE',
        regionKeyOverride: '03103',
      );
      await ingest.ingestBbk(
        [warning],
        countryCode: 'DE',
        regionKeyOverride: '03102',
        ownDistrict: '03101',
        polledDistricts: const {'03101', '03102'},
      );
      expect(await storedRegionKey(), '03102');
    });

    test('a followed district does not take one from another that is '
        'still polled', () async {
      final warning = raw(id: 'mow.DE-NI-BS-W005-20261008-001');
      await ingest.ingestBbk(
        [warning],
        countryCode: 'DE',
        regionKeyOverride: '03103',
      );
      await ingest.ingestBbk(
        [warning],
        countryCode: 'DE',
        regionKeyOverride: '03102',
        ownDistrict: '03101',
        polledDistricts: const {'03101', '03102', '03103'},
      );
      expect(await storedRegionKey(), '03103');
    });

    group('and whose area description cannot be placed either', () {
      // The real case, live on 2026-09-14: a severe drinking-water alert
      // for Lauterbach in Hesse reached a household in Braunschweig.
      // "Teile von Lauterbach" is genuinely unplaceable -- there is a
      // Lauterbach in Baden-Wurttemberg and one in Thuringia, and the
      // Hessian one is filed under a name of its own -- but the title
      // says who warned, and that name is in the table exactly once.
      final withLauterbach = DwdAreas.parse("""
# name;district;state
Gemeinde Lauterbach;08325;BW
Gemeinde Lauterbach;16063;TH
Stadt Lauterbach (Hessen);06535;HE
Vogelsbergkreis;06535;HE
""");

      test('the authority that issued it places it', () async {
        await ingest.ingestBbk(
          [
            katwarn(
              areaDescription: 'Teile von Lauterbach',
              title:
                  'Vogelsbergkreis meldet: Warnung Trinkwasserunfall. '
                  'Gultig ab 14.09.2026, 15:29.',
            ),
          ],
          countryCode: 'DE',
          areas: withLauterbach,
        );

        expect(await storedRegionKey(), 'HE');
      });

      test('an issuer that is not a place leaves it unplaced', () async {
        // "Erdbebendienst Sudwest meldet: ..." -- a seismic service is
        // not in the warncell table, and a warning nobody can place
        // concerns everyone, which is the safe error here.
        await ingest.ingestBbk(
          [
            katwarn(
              areaDescription: 'Teile von Lauterbach',
              title:
                  'Erdbebendienst Sudwest meldet: Schwaches Erdbeben bei '
                  'Worms',
            ),
          ],
          countryCode: 'DE',
          areas: withLauterbach,
        );

        expect(await storedRegionKey(), isNull);
      });

      test('the area description still wins over the issuer', () async {
        // Where it applies beats who said it, whenever both answer.
        await ingest.ingestBbk(
          [
            katwarn(
              areaDescription: 'Stadt Lauterbach (Hessen)',
              title: 'Vogelsbergkreis meldet: Warnung',
            ),
          ],
          countryCode: 'DE',
          areas: withLauterbach,
        );

        expect(await storedRegionKey(), 'HE');
      });

      test('a warning stored unplaced is placed on a later pass', () async {
        // Otherwise the fix only helps the next warning, and the one
        // already on somebody's screen keeps the reading that put it
        // there.
        await ingest.ingestBbk(
          [
            katwarn(
              areaDescription: 'Teile von Lauterbach',
              title: 'Vogelsbergkreis meldet: Warnung Trinkwasserunfall.',
            ),
          ],
          countryCode: 'DE',
        );
        expect(await storedRegionKey(), isNull, reason: 'no table yet');

        final again = await ingest.ingestBbk(
          [
            katwarn(
              areaDescription: 'Teile von Lauterbach',
              title: 'Vogelsbergkreis meldet: Warnung Trinkwasserunfall.',
            ),
          ],
          countryCode: 'DE',
          areas: withLauterbach,
        );

        expect(await storedRegionKey(), 'HE');
        expect(
          again,
          isEmpty,
          reason: 'nobody is notified twice because the app learned geography',
        );
      });

      test('a key already known is never overwritten by the issuer', () async {
        await ingest.ingestBbk(
          [katwarn(areaDescription: 'Stadt Lauterbach (Hessen)')],
          countryCode: 'DE',
          areas: withLauterbach,
        );
        expect(await storedRegionKey(), 'HE');

        await ingest.ingestBbk(
          [
            katwarn(
              areaDescription: 'Gemeinde Lauterbach',
              title: 'Vogelsbergkreis meldet: Warnung',
            ),
          ],
          countryCode: 'DE',
          areas: withLauterbach,
        );

        expect(await storedRegionKey(), 'HE');
      });
    });
  });

  group('bbkIssuerFromTitle', () {
    test('reads the authority out of a KATWARN title', () {
      expect(
        bbkIssuerFromTitle(
          'Vogelsbergkreis meldet: Warnung Trinkwasserunfall. '
          'Gultig ab 14.09.2026, 15:29.',
        ),
        'Vogelsbergkreis',
      );
    });

    test('keeps a multi-word authority whole', () {
      expect(
        bbkIssuerFromTitle('Erdbebendienst Sudwest meldet: Schwaches Erdbeben'),
        'Erdbebendienst Sudwest',
      );
    });

    test('a title from any other source names no authority', () {
      // Every other feed writes a plain event title, so they fall out
      // here rather than having to be excluded by source.
      expect(bbkIssuerFromTitle('Abkochgebot Trinkwasser - Ehrenberg'), isNull);
      expect(bbkIssuerFromTitle('Sturmboeen'), isNull);
    });

    test('the word alone is not an authority', () {
      expect(bbkIssuerFromTitle('meldet: etwas'), isNull);
    });
  });

  group('bbkRegionFromId', () {
    test('reads the state code from a mowas id', () {
      expect(bbkRegionFromId('mow.DE-HE-KS-SE106-20260811'), 'HE');
    });

    test('reads the state code from an lhp id', () {
      expect(bbkRegionFromId('lhp.LHP.NW.nw86768'), 'NW');
    });

    test('refuses a pair of capitals that is not a state', () {
      // A wrong region is worse than none: none shows the warning to
      // everyone, a wrong one hides it from the people it concerns.
      expect(bbkRegionFromId('foo.XY.bar'), isNull);
    });
  });

  group('what reaches the database', () {
    late _Counting counter;
    late AppDatabase counted;
    late WarningIngest countedIngest;

    setUp(() {
      counter = _Counting();
      counted = AppDatabase.forTesting(
        NativeDatabase.memory().interceptWith(counter),
      );
      countedIngest = WarningIngest(counted);
    });

    tearDown(() => counted.close());

    test(
      'twenty warnings cost one query and one batch, not twenty of each',
      () async {
        final many = [
          for (var i = 0; i < 20; i++)
            raw(
              id: 'mow.DE-HE-MKK-W220-20260811-${i.toString().padLeft(3, '0')}',
            ),
        ];

        final newsworthy = await countedIngest.ingestBbk(
          many,
          countryCode: 'DE',
        );

        expect(newsworthy, hasLength(20), reason: 'all of them are new');
        // One lookup for the whole source. It used to be one per warning,
        // and the poll service asked the same question a second time.
        expect(counter.selects, hasLength(1));
        // And one transaction for the writes rather than twenty.
        expect(counter.batches, 1);
        expect(counter.writes, isEmpty, reason: 'written inside the batch');
        expect(await counted.watchAllWarnings().first, hasLength(20));
      },
    );

    test('a poll that changes nothing writes nothing at all', () async {
      final many = [
        for (var i = 0; i < 5; i++) raw(id: 'mow.DE-HE-MKK-W220-20260811-00$i'),
      ];
      await countedIngest.ingestBbk(many, countryCode: 'DE');

      counter.batches = 0;
      counter.selects.clear();
      final again = await countedIngest.ingestBbk(many, countryCode: 'DE');

      expect(again, isEmpty);
      expect(counter.selects, hasLength(1));
      // Nothing moved, so there is nothing to write — not even an empty
      // transaction.
      expect(counter.batches, 0);
    });

    test('retiring what dropped out of the feed is one transaction', () async {
      final many = [
        for (var i = 0; i < 6; i++) raw(id: 'mow.DE-HE-MKK-W220-20260811-00$i'),
      ];
      await countedIngest.ingestBbk(many, countryCode: 'DE');

      counter.batches = 0;
      final retired = await counted.expireMissingWarnings(
        source: 'bbk',
        seenExternalIds: {'mow.DE-HE-MKK-W220-20260811-000'},
      );

      expect(retired, 5);
      expect(counter.batches, 1);
    });

    test('a sweep with nothing to retire opens no transaction', () async {
      await countedIngest.ingestBbk([raw()], countryCode: 'DE');

      counter.batches = 0;
      final retired = await counted.expireMissingWarnings(
        source: 'bbk',
        seenExternalIds: {raw().id},
      );

      expect(retired, 0);
      expect(counter.batches, 0);
    });
  });

  group('the detail a warning brought (#177)', () {
    // The real case, 2026-10-16: a bomb disposal in Braunschweig. The
    // nationwide feed brought it with its text; the household's district
    // dashboard came after, compact, and its pass narrowed the key -- and
    // wrote the text, the instructions and the area away with it.
    const id = 'mow.DE-NI-BS-SE129-20261016-157-000';
    final compact = raw(id: id, startDate: '2026-10-16T09:49:32+02:00');
    final detailed = compact.withDetails(
      description: 'Aus Sicherheitsgründen ist das Gebiet zu verlassen.',
      instruction: 'Verlassen Sie sofort das betroffene Gebiet.',
      areaDescription: 'Braunschweig Leiferde/Stöckheim',
    );

    Future<Warning> stored() async => (await db.warningsBySource('bbk'))[id]!;

    test('the district pass keeps what the nationwide pass brought', () async {
      await ingest.ingestBbk([detailed], countryCode: 'DE');
      await ingest.ingestBbk(
        [compact],
        countryCode: 'DE',
        regionKeyOverride: '03101',
      );

      final warning = await stored();
      expect(warning.regionKey, '03101');
      expect(warning.description, detailed.description);
      expect(warning.instruction, detailed.instruction);
      expect(warning.areaDescription, detailed.areaDescription);
    });

    test(
      'a detail arriving later is written, and the district stays',
      () async {
        await ingest.ingestBbk([compact], countryCode: 'DE');
        await ingest.ingestBbk(
          [compact],
          countryCode: 'DE',
          regionKeyOverride: '03101',
        );
        expect((await stored()).description, isNull);

        // The next nationwide pass, whose detail request went through.
        final notifiable = await ingest.ingestBbk([
          detailed,
        ], countryCode: 'DE');

        final warning = await stored();
        expect(warning.description, detailed.description);
        expect(warning.regionKey, '03101', reason: 'widened back to the Land');
        expect(notifiable, isEmpty, reason: 'nothing new to announce');
      },
    );

    test(
      'a newer version without its detail does not keep the old text',
      () async {
        await ingest.ingestBbk([detailed], countryCode: 'DE');
        await ingest.ingestBbk([
          raw(id: id, startDate: '2026-10-16T13:37:37+02:00'),
        ], countryCode: 'DE');

        // Last version's instructions under this version's headline would
        // be worse than none; the next poll asks for the new detail.
        expect((await stored()).instruction, isNull);
      },
    );

    test(
      'an unchanged warning that has its detail is not written again',
      () async {
        await ingest.ingestBbk([detailed], countryCode: 'DE');
        await ingest.ingestBbk([compact], countryCode: 'DE');

        expect((await stored()).description, detailed.description);
      },
    );

    test('text stored as HTML before this is cleaned once', () async {
      // What a device that polled before the fix holds: the detail as the
      // feed sent it, `<br/>` and `&quot;` included.
      await ingest.ingestBbk([
        compact.withDetails(
          description: 'Gebiet &quot;Stöckheim&quot;<br/>verlassen.',
          instruction: 'Meiden Sie das Gebiet.<br/>Radio an.',
        ),
      ], countryCode: 'DE');

      await ingest.ingestBbk([compact], countryCode: 'DE');
      final cleaned = await stored();
      expect(cleaned.description, 'Gebiet "Stöckheim"\nverlassen.');
      expect(cleaned.instruction, 'Meiden Sie das Gebiet.\nRadio an.');

      // And from then on it is left alone.
      final before = cleaned.updatedAt;
      await ingest.ingestBbk([compact], countryCode: 'DE');
      expect((await stored()).updatedAt, before);
    });
  });

  group('a MeteoAlarm message for several districts (#395)', () {
    // The live feed of 2026-11-26: one DWD message for icy surfaces, one
    // entry each for the Bodenseekreis and the Kreis Ravensburg.
    const identifier =
        '2.49.0.0.276.0.DWD.PVW.1795681980000.'
        '6eaf5b45-7fe5-4e2f-aed7-e0686aeaf2ab.MUL';
    final areas = DwdAreas.parse("""
# name;district;state
Bodenseekreis;08435;BW
Kreis Ravensburg;08436;BW
""");

    MeteoAlarmRawWarning entry(String area, String code) =>
        MeteoAlarmRawWarning(
          identifier: identifier,
          title: 'Orange Icy Surfaces Warning issued for Germany - $area',
          areaDesc: area,
          areaCode: code,
          event: 'icy surfaces',
          severity: 'Moderate',
          sent: '2026-11-26T08:33:00+00:00',
          onset: '2026-11-26T08:33:00+00:00',
          expires: '2026-11-26T15:00:00+00:00',
          raw: const {},
        );
    final both = [
      entry('Bodenseekreis', 'DE271'),
      entry('Kreis Ravensburg', 'DE344'),
    ];

    test('is stored once for each of them', () async {
      await ingest.ingestMeteoAlarm(both, countryCode: 'DE', areas: areas);

      final rows = (await db.warningsBySource('meteoalarm')).values;
      expect(rows.map((w) => w.regionKey), unorderedEquals(['08435', '08436']));
      expect(
        rows.map((w) => meteoAlarmMessageId(w.externalId)).toSet(),
        {identifier},
      );
    });

    /// The row a version before this kept for the whole message: the last
    /// entry's area, under the identifier alone.
    Future<void> storedWhole({required bool notified}) => db.upsertWarning(
      WarningsCompanion.insert(
        source: 'meteoalarm',
        externalId: identifier,
        countryCode: 'DE',
        regionKey: const Value('08436'),
        severity: 'moderate',
        eventType: 'icy surfaces',
        headline: 'Orange Icy Surfaces Warning issued for Germany',
        areaDescription: const Value('Kreis Ravensburg'),
        effective: DateTime.utc(2026, 11, 26, 8, 33),
        expires: Value(DateTime.utc(2026, 11, 26, 15)),
        sent: DateTime.utc(2026, 11, 26, 8, 33),
        updatedAt: DateTime.utc(2026, 11, 26, 8, 35),
        notified: Value(notified),
      ),
    );

    test('a message stored whole and announced is not announced again '
        'for its areas', () async {
      await storedWhole(notified: true);

      final news = await ingest.ingestMeteoAlarm(
        both,
        countryCode: 'DE',
        areas: areas,
      );

      expect(news, isEmpty);
      final rows = await db.warningsBySource('meteoalarm');
      expect(
        rows.values.where((w) => w.externalId != identifier),
        everyElement(
          isA<Warning>().having((w) => w.notified, 'notified', true),
        ),
      );
    });

    test('nor does its announcement stand in for one it never had', () async {
      await storedWhole(notified: false);

      await ingest.ingestMeteoAlarm(both, countryCode: 'DE', areas: areas);

      final rows = await db.warningsBySource('meteoalarm');
      expect(
        rows.values.where((w) => w.externalId != identifier),
        everyElement(
          isA<Warning>().having((w) => w.notified, 'notified', false),
        ),
      );
    });
  });
}
