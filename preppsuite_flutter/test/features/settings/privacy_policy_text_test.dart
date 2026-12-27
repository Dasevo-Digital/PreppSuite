import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/portable_location.dart';
import 'package:preppsuite_flutter/features/knowledge/application/article_document.dart';
import 'package:preppsuite_flutter/features/settings/application/privacy_policy.dart';

/// The privacy notes against the code (#425).
///
/// The notes are only worth anything while they name every service the
/// app asks. Until 3.0.3 they said "Stand 2.3.4" over a code base that had
/// since started asking Mozilla, GitHub, the BKG, the BfG and three Länder
/// -- nothing noticed. Now a host in `lib/` that the notes do not name
/// fails here, in all three languages, and so does a host the notes name
/// that the code no longer has.

/// Hosts the code names but never asks, each with the reason.
const notAsked = {
  '127.0.0.1': 'the loopback server in front of an open archive',
  'www.topografix.com': 'the GPX namespace of an exported list of places',
  'www.opengis.net': "the KML namespace and QLever's GeoSPARQL prefixes",
  'opds-spec.org': 'link relations in the Kiwix catalogue',
  'github.com':
      'only the address in the user agents Open Food Facts and the tile '
      'servers of a map download get (#427)',
  'ko-fi.com': 'opened in the browser on a tap, and not in store builds (#197)',
  'www.dwd.de':
      'the DWD\'s own report page, opened in the browser on a tap (#484); '
      'the text the app fetches comes from opendata.dwd.de',
  'commons.wikimedia.org':
      'only written on the licence page as where a first aid picture comes '
      'from; the app never opens it (#172)',
  'creativecommons.org':
      'only written on the licence page as the address of a picture\'s '
      'licence; the app never opens it (#172)',
};

/// Hosts the notes name that are not written in `lib/`, each with where
/// the address comes from.
const askedElsewhere = {
  'world.openfoodfacts.org': 'inside the openfoodfacts package',
  'download.kiwix.org': 'the download links of the Kiwix catalogue',
};

/// What a hostname has in common with how the notes write it: lower case,
/// without a leading `www.` or `www1.`.
String normalHost(String host) =>
    host.toLowerCase().replaceFirst(RegExp(r'^www\d*\.'), '');

final _hostShape = RegExp(r'^[a-z0-9-]+(\.[a-z0-9-]+)*\.[a-z]{2,}$');

/// Every host written in the Dart code under `lib/`, left out comments and
/// the generated translations.
///
/// Four ways a host is written there: inside a URL, as the first argument
/// of `Uri.https`, as the value of something called host, and as a string
/// that is nothing but a hostname.
Set<String> hostsInLib() {
  final patterns = [
    RegExp(r'https?://([A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+)'),
    RegExp(r"Uri\.https?\(\s*'([^'$]+)'"),
    RegExp(r"[hH]ost\s*[:=]\s*'([^'$]+)'"),
    RegExp(
      r"'([a-z0-9-]+(?:\.[a-z0-9-]+)*\."
      r"(?:de|org|com|net|eu|io|dev|info|edu|gov|int|systems|coffee|app))'",
    ),
  ];
  final generated =
      '${Platform.pathSeparator}generated${Platform.pathSeparator}';
  final hosts = <String>{};
  for (final file in Directory('lib').listSync(recursive: true)) {
    if (file is! File || !file.path.endsWith('.dart')) continue;
    if (file.path.contains(generated)) continue;
    final code = file
        .readAsLinesSync()
        .where((line) => !line.trimLeft().startsWith('//'))
        .join('\n');
    for (final pattern in patterns) {
      for (final match in pattern.allMatches(code)) {
        final host = match.group(1)!.toLowerCase();
        if (host == '127.0.0.1' || _hostShape.hasMatch(host)) hosts.add(host);
      }
    }
  }
  return hosts;
}

/// The asset for [language].
String policyText(String language) =>
    File(privacyPolicyAsset(language)).readAsStringSync();

/// Every host the notes write in backticks, the way they name a service.
Set<String> hostsInPolicy(String text) => {
  for (final match in RegExp(r'`([^`]+)`').allMatches(text))
    if (_hostShape.hasMatch(match.group(1)!)) normalHost(match.group(1)!),
};

void main() {
  final inLib = hostsInLib();

  test('the code is read: the services every part of the app asks', () {
    // A reader that found nothing would pass everything below.
    expect(
      inLib,
      containsAll([
        'warnung.bund.de',
        'feeds.meteoalarm.org',
        'nominatim.openstreetmap.org',
        'raw.githubusercontent.com',
        'www.imis.bfs.de',
        'firefox.settings.services.mozilla.com',
        'tiles.openfreemap.org',
        '127.0.0.1',
      ]),
    );
  });

  for (final language in privacyPolicyLanguages) {
    group('the $language notes', () {
      final text = policyText(language);
      final named = hostsInPolicy(text);

      test('name every host the code asks', () {
        final missing = [
          for (final host in inLib)
            if (!notAsked.containsKey(host) &&
                !named.contains(normalHost(host)))
              host,
        ]..sort();
        expect(
          missing,
          isEmpty,
          reason:
              'Say in assets/privacy/*.md (and docs/datenschutz.md) what '
              'these services receive and when, as `host`; or, if the app '
              'never asks them, add them to notAsked with the reason.',
        );
      });

      test('name no host the app no longer has', () {
        final known = {for (final host in inLib) normalHost(host)};
        final stale = [
          for (final host in named)
            if (!known.contains(host) && !askedElsewhere.containsKey(host))
              host,
        ]..sort();
        expect(stale, isEmpty);
      });

      test('come apart into blocks with nothing of the markup left', () {
        final blocks = parsePrivacyPolicy(text);
        final first = blocks.first;
        expect(first, isA<ArticleHeading>());
        expect((first as ArticleHeading).level, 1);
        for (final block in blocks) {
          final plain = switch (block) {
            ArticleHeading(:final text) ||
            ArticleParagraph(:final text) ||
            ArticleListEntry(:final text) => text.plain,
            _ => fail('unexpected block $block'),
          };
          expect(plain, isNot(contains('**')));
          expect(plain, isNot(contains('`')));
          expect(plain, isNot(contains('](')));
        }
      });

      test('name nobody', () {
        // The controller is filled in where the notes are published, never
        // here: the repository is public (tool/repo_privacy_check.sh).
        expect(text, isNot(contains('@')));
      });
    });
  }

  test('the exceptions are still in the code, and the outside hosts named', () {
    // An exception left behind would quietly cover the next service of the
    // same name.
    expect(
      notAsked.keys.where((host) => !inLib.contains(host)),
      isEmpty,
      reason: 'No longer in lib/: remove from notAsked.',
    );
    for (final language in privacyPolicyLanguages) {
      expect(
        hostsInPolicy(policyText(language)),
        containsAll(askedElsewhere.keys),
        reason: language,
      );
    }
  });

  test(
    'the three languages name the same services under the same headings',
    () {
      List<int> levels(String text) => [
        for (final block in parsePrivacyPolicy(text))
          if (block is ArticleHeading) block.level,
      ];
      final german = policyText('de');
      for (final language in ['en', 'es']) {
        final other = policyText(language);
        expect(hostsInPolicy(other), hostsInPolicy(german), reason: language);
        expect(levels(other), levels(german), reason: language);
      }
    },
  );

  // Health data goes into a sealed shared folder only (#428), and the notes
  // are where somebody asks where the emergency cards went.
  test('the shared folder paragraph says the cards go only sealed', () {
    const said = {
      'de': (
        '**Gemeinsamer Ordner.**',
        'die Notfallkarten und Medikamente, die jemand nimmt',
      ),
      'en': (
        '**Shared folder.**',
        'the emergency cards and the medicines somebody takes',
      ),
      'es': (
        '**Carpeta compartida.**',
        'las tarjetas de emergencia y los medicamentos que alguien toma',
      ),
    };
    for (final MapEntry(key: language, value: (lead, health)) in said.entries) {
      final paragraph = policyText(
        language,
      ).split('\n\n').singleWhere((text) => text.startsWith(lead));
      expect(paragraph, contains(health), reason: language);
    }
  });

  // The heavy rain paragraph said "the result stays on the device" while it
  // went into every shared folder with coordinates and address (#498).
  test('the heavy rain check is said to go only into a sealed folder', () {
    const said = {
      'de': (
        '**Gemeinsamer Ordner.**',
        'das Ergebnis der Prüfung auf Starkregen und Hochwasser',
        '**Starkregen und Hochwasser.**',
        'nur über einen verschlüsselten gemeinsamen Ordner',
      ),
      'en': (
        '**Shared folder.**',
        'the result of the heavy rain and flood check',
        '**Heavy rain and floods.**',
        'through an encrypted shared folder',
      ),
      'es': (
        '**Carpeta compartida.**',
        'el resultado de la comprobación de lluvias torrenciales',
        '**Lluvias torrenciales e inundaciones.**',
        'mediante una carpeta compartida cifrada',
      ),
    };
    for (final MapEntry(key: language, value: (folder, result, check, where))
        in said.entries) {
      final paragraphs = policyText(language).split('\n\n');
      String paragraph(String lead) =>
          paragraphs.singleWhere((text) => text.startsWith(lead));
      expect(paragraph(folder), contains(result), reason: language);
      expect(paragraph(check), contains(where), reason: language);
    }
  });

  test('the controller is whoever publishes, named where it is published', () {
    // The placeholder the published copy replaces; it has to read as a
    // sentence in the app, where it is shown as it stands.
    expect(
      policyText('de'),
      contains('Verantwortlich ist, wer diese Fassung der App veröffentlicht.'),
    );
    final docs = File('../docs/datenschutz.md').readAsStringSync();
    expect(
      docs,
      contains('Der Abschnitt „Verantwortlicher“ ist ein Platzhalter.'),
    );
  });

  test('what stays after removing the app is named where it lies (#537)', () {
    // The three places a desktop's identifier is written down. If one
    // changes, the data moves, and the notes would send people to a folder
    // that is not there.
    String written(String path, RegExp pattern) =>
        pattern.firstMatch(File(path).readAsStringSync())!.group(1)!;
    final mac = written(
      'macos/Runner/Configs/AppInfo.xcconfig',
      RegExp(r'^PRODUCT_BUNDLE_IDENTIFIER = (\S+)$', multiLine: true),
    );
    final linux = written(
      'linux/CMakeLists.txt',
      RegExp(r'^set\(APPLICATION_ID "([^"]+)"\)', multiLine: true),
    );
    final company = written(
      'windows/runner/Runner.rc',
      RegExp(r'"CompanyName", "([^"]+)"'),
    );
    final product = written(
      'windows/runner/Runner.rc',
      RegExp(r'"ProductName", "([^"]+)"'),
    );
    for (final language in privacyPolicyLanguages) {
      final paragraph = policyText(
        language,
      ).split('\n').singleWhere((line) => line.contains('%APPDATA%'));
      for (final folder in [
        '`~/Library/Containers/$mac`',
        '`%APPDATA%\\$company\\$product`',
        '`~/.local/share/$linux`',
        // Where the map tiles and shared files are, see `throwawayDirectory`.
        '`~/.cache/$linux`',
        portableFolderName,
      ]) {
        expect(paragraph, contains(folder), reason: language);
      }
    }
  });

  test('docs/datenschutz.md is the German text behind a note for '
      'maintainers', () {
    final docs = File('../docs/datenschutz.md').readAsStringSync();
    final german = policyText('de');
    expect(
      docs.endsWith(german),
      isTrue,
      reason:
          'Change assets/privacy/de.md first and copy it into '
          'docs/datenschutz.md below the note.',
    );
    final note = docs.substring(0, docs.length - german.length);
    for (final line in note.split('\n')) {
      expect(
        line.isEmpty || line == '---' || line.startsWith('>'),
        isTrue,
        reason: 'Only the quoted note may stand above the text: $line',
      );
    }
  });

  group('parsePrivacyPolicy', () {
    test('headings, paragraphs and list entries, joined as in Markdown', () {
      final blocks = parsePrivacyPolicy(
        '# Title\n'
        '\n'
        'One line\n'
        'and the next.\n'
        '\n'
        '- first\n'
        '  continued\n'
        '- second\n'
        '\n'
        '### Small\n',
      );
      expect(blocks, hasLength(5));
      expect((blocks[0] as ArticleHeading).text.plain, 'Title');
      expect(
        (blocks[1] as ArticleParagraph).text.plain,
        'One line and the next.',
      );
      expect((blocks[2] as ArticleListEntry).text.plain, 'first continued');
      expect((blocks[3] as ArticleListEntry).text.plain, 'second');
      expect((blocks[4] as ArticleHeading).level, 3);
    });

    test('bold and code become spans of their own', () {
      final spans = privacyPolicyText('**Karte.** Kacheln von `a.example`.')
          .spans;
      expect(spans.map((s) => s.text), [
        'Karte.',
        ' Kacheln von ',
        'a.example',
        '.',
      ]);
      expect(spans[0].bold, isTrue);
      expect(spans[2].code, isTrue);
      expect(spans[1].bold || spans[1].code, isFalse);
    });
  });

  group('the published copy', () {
    test('is offered only at an https address', () {
      expect(
        privacyPolicyOnlineUri('https://example.org/datenschutz'),
        Uri.parse('https://example.org/datenschutz'),
      );
      expect(privacyPolicyOnlineUri(''), isNull);
      expect(privacyPolicyOnlineUri('http://example.org/datenschutz'), isNull);
      expect(privacyPolicyOnlineUri('example.org/datenschutz'), isNull);
      expect(privacyPolicyOnlineUri('javascript:alert(1)'), isNull);
      expect(privacyPolicyOnlineUri('https://'), isNull);
    });

    test('is not known to a build without PREPPSUITE_PRIVACY_URL', () {
      // What was built here. A test run given the define says so.
      expect(
        privacyPolicyOnlineUri(),
        privacyPolicyAddress.isEmpty ? isNull : isNotNull,
      );
    });
  });

  test(
    'every language of the app has its text, and any other gets English',
    () {
      expect(privacyPolicyAsset('de'), 'assets/privacy/de.md');
      expect(privacyPolicyAsset('en'), 'assets/privacy/en.md');
      expect(privacyPolicyAsset('es'), 'assets/privacy/es.md');
      expect(privacyPolicyAsset('fr'), 'assets/privacy/en.md');
      for (final language in privacyPolicyLanguages) {
        expect(File(privacyPolicyAsset(language)).existsSync(), isTrue);
      }
    },
  );
}
