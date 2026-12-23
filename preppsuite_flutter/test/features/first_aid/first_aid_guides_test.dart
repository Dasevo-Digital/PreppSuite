import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/first_aid/application/first_aid_guides.dart';
import 'package:preppsuite_flutter/features/first_aid/application/first_aid_guides_de.dart';
import 'package:preppsuite_flutter/features/first_aid/application/first_aid_guides_en.dart';

/// The guides are prose in two files, and a compiler cannot check prose.
/// What it can be held to is that the two files still describe the same
/// instructions — a translation that quietly loses a step loses a step of
/// a resuscitation.
void main() {
  test('every id is unique', () {
    final ids = firstAidGuidesDe.map((g) => g.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('both languages carry the same guides in the same order', () {
    expect(
      firstAidGuidesEn.map((g) => g.id).toList(),
      firstAidGuidesDe.map((g) => g.id).toList(),
    );
  });

  test('both languages carry the same number of steps', () {
    for (var i = 0; i < firstAidGuidesDe.length; i++) {
      final de = firstAidGuidesDe[i];
      final en = firstAidGuidesEn[i];
      expect(
        en.steps.length,
        de.steps.length,
        reason: 'step count differs for ${de.id}',
      );
      expect(
        en.cautions.length,
        de.cautions.length,
        reason: 'caution count differs for ${de.id}',
      );
      expect(
        en.facts.length,
        de.facts.length,
        reason: 'fact count differs for ${de.id}',
      );
    }
  });

  test('the flags that drive the interface agree between languages', () {
    for (var i = 0; i < firstAidGuidesDe.length; i++) {
      final de = firstAidGuidesDe[i];
      final en = firstAidGuidesEn[i];
      expect(en.group, de.group, reason: de.id);
      expect(en.callFirst, de.callFirst, reason: de.id);
      expect(en.hasPacer, de.hasPacer, reason: de.id);
      expect(en.drawing, de.drawing, reason: de.id);
    }
  });

  // #172: the drawn charts were rejected at acceptance ("grausig") and
  // have left the app, in every language. Nothing may still point at one:
  // not the guides the app compiles in, not the asset list, not a file.
  test('no drawn chart is left', () {
    // `flutter test` runs from the package root, where the assets live.
    for (final language in ['de', 'en']) {
      expect(
        Directory('assets/first_aid/$language').existsSync(),
        isFalse,
        reason: language,
      );
      final compiled = File(
        'lib/features/first_aid/application/first_aid_guides_$language.dart',
      ).readAsStringSync();
      expect(compiled, isNot(contains('chart:')), reason: language);
      expect(
        compiled,
        isNot(contains('assets/first_aid/$language/')),
        reason: language,
      );
    }
    expect(
      File('pubspec.yaml').readAsStringSync(),
      isNot(contains('assets/first_aid/de/')),
    );
  });

  test('nothing is empty and everything names a source', () {
    for (final guides in [firstAidGuidesDe, firstAidGuidesEn]) {
      for (final guide in guides) {
        expect(guide.title.trim(), isNotEmpty, reason: guide.id);
        expect(guide.when.trim(), isNotEmpty, reason: guide.id);
        expect(guide.steps, isNotEmpty, reason: guide.id);
        // The rule the whole app follows: no medical advice of this
        // app's own, and where it repeats somebody else's it says whose.
        expect(guide.source.trim(), isNotEmpty, reason: guide.id);
        for (final step in guide.steps) {
          expect(step.text.trim(), isNotEmpty, reason: guide.id);
        }
      }
    }
  });

  test('the resuscitation guides are the ones that offer the pacer', () {
    final withPacer = [
      for (final guide in firstAidGuidesDe)
        if (guide.hasPacer) guide.id,
    ];
    expect(withPacer, ['cpr-adult', 'cpr-child']);
  });

  test('every group has at least one guide in it', () {
    for (final group in FirstAidGroup.values) {
      expect(firstAidGuidesIn('de', group), isNotEmpty, reason: '$group');
    }
  });

  group('choosing a language', () {
    test('English for an English locale, in any of its spellings', () {
      expect(firstAidGuides('en'), same(firstAidGuidesEn));
      expect(firstAidGuides('en_GB'), same(firstAidGuidesEn));
      expect(firstAidGuides('EN'), same(firstAidGuidesEn));
    });

    test('German for everything else, including a locale nobody has '
        'translated', () {
      expect(firstAidGuides('de'), same(firstAidGuidesDe));
      expect(firstAidGuides('de_AT'), same(firstAidGuidesDe));
      expect(firstAidGuides('fr'), same(firstAidGuidesDe));
    });
  });

  group('looking one up', () {
    test('by id', () {
      expect(firstAidGuide('de', 'cpr-adult')?.hasPacer, isTrue);
    });

    test('an id this version does not have reads as nothing, not as a '
        'crash', () {
      // Ids arrive from downloaded video packs, which are written
      // elsewhere and may name a guide added after this build.
      expect(firstAidGuide('de', 'teleportation-injury'), isNull);
    });
  });

  group('carbon monoxide (#483)', () {
    // The sources put airing, leaving and calling in different orders.
    // The guide takes the fire services' one, and this holds it there:
    // out first, the call from outside, and nobody goes back in.
    for (final (language, out, outside, window) in [
      ('de', 'raus', 'Von draußen 112', 'Fenster'),
      ('en', 'Get out', 'Call 112 from outside', 'windows'),
    ]) {
      test('gets people out before anything else ($language)', () {
        final guide = firstAidGuide(language, 'carbon-monoxide')!;
        expect(guide.group, FirstAidGroup.lifeThreatening);
        expect(guide.steps.first.text, contains(out));
        expect(guide.steps[1].text, startsWith(outside));

        // Opening a window is a condition of the way out, never a step:
        // whoever reads on outside would go back in for it.
        for (final step in guide.steps) {
          expect(step.text, isNot(contains(window)), reason: step.text);
        }
        expect(guide.steps.first.detail, contains(window));

        // "Here you call first" would keep somebody inside, dialling.
        expect(guide.callFirst, isFalse);
      });
    }

    test('is found by the symptom, the cause and the formula', () {
      for (final (language, queries) in [
        ('de', ['Kopfschmerz', 'Grill', 'CO', 'Übelkeit', 'Melder']),
        ('en', ['headache', 'grill', 'CO', 'nausea', 'alarm']),
        // The Spanish interface shows the German guides (#160).
        ('es', ['Kopfschmerz', 'Grill', 'CO']),
      ]) {
        for (final query in queries) {
          expect(
            searchFirstAidGuides(language, query).map((g) => g.id),
            contains('carbon-monoxide'),
            reason: '$language: $query',
          );
        }
      }
    });
  });

  group('searching', () {
    test('an empty query is the whole list', () {
      expect(searchFirstAidGuides('de', '   ').length, firstAidGuidesDe.length);
    });

    test('matches the title', () {
      final found = searchFirstAidGuides('de', 'seitenlage');
      expect(found.map((g) => g.id), contains('recovery-position'));
    });

    test('matches the opening line, which is how a symptom is found', () {
      // Somebody looking up a wasp sting types "Stich"; the guide they
      // need is called "Allergischer Schock" and says "Stich" only in
      // its opening line.
      final found = searchFirstAidGuides('de', 'Stich');
      expect(found.map((g) => g.id), contains('anaphylaxis'));
    });

    test('is case-insensitive', () {
      expect(
        searchFirstAidGuides('de', 'VERGIFTUNG').map((g) => g.id),
        contains('poisoning'),
      );
    });
  });

  test('the voice reads the language the guide is shown in (#175)', () {
    // Spanish shows the German guides, so it has to be read in German --
    // not in English, which is what the app's own language once chose.
    expect(firstAidGuideVoice('de'), 'de-DE');
    expect(firstAidGuideVoice('en'), 'en-GB');
    expect(firstAidGuideVoice('es'), 'de-DE');
    expect(firstAidGuides('es'), same(firstAidGuidesDe));
  });

  test('the ids a video pack is checked against are the German ones', () {
    expect(firstAidGuideIds, firstAidGuidesDe.map((g) => g.id).toSet());
  });
}
