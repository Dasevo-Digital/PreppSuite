import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/third_party_licenses.dart';

/// #354: the licence page has to name what the packages carry beyond the
/// Dart and Flutter packages, and THIRD_PARTY_NOTICES.md promises it does.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final notices = File('../THIRD_PARTY_NOTICES.md').readAsStringSync();
  final registered = {
    for (final license in thirdPartyLicenses) ...license.assets,
  };

  /// The texts the notices name: a full path to one of the two asset
  /// folders, or a bare file name, which means `assets/licenses/`.
  Set<String> namedInNotices() {
    final named = <String>{};
    for (final match in RegExp(r'`([^`\s]+\.txt)`').allMatches(notices)) {
      final token = match.group(1)!;
      final full = RegExp(
        r'^(?:preppsuite_flutter/)?(assets/(?:licenses|fonts)/[\w.-]+\.txt)$',
      ).firstMatch(token);
      if (full != null) {
        named.add(full.group(1)!);
      } else if (!token.contains('/')) {
        named.add('assets/licenses/$token');
      }
    }
    return named;
  }

  test('the notices name exactly the texts the app registers', () {
    final named = namedInNotices();
    expect(
      named.difference(registered),
      isEmpty,
      reason: 'named in THIRD_PARTY_NOTICES.md, not registered',
    );
    expect(
      registered.difference(named),
      isEmpty,
      reason: 'registered, not named in THIRD_PARTY_NOTICES.md',
    );
  });

  test('the notices name every component under its name on the page', () {
    final text = notices.replaceAll(RegExp(r'\s+'), ' ');
    for (final license in thirdPartyLicenses) {
      for (final package in license.packages) {
        // "zlib 1.2.11 (Marian)" is "zlib 1.2.11" in the notices.
        final name = package.split(' (').first;
        expect(text, contains(name), reason: package);
      }
    }
  });

  test('every text is there, is not empty and is used', () {
    for (final path in registered) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: path);
      expect(file.readAsStringSync().trim(), isNotEmpty, reason: path);
    }
    final onDisk = Directory('assets/licenses')
        .listSync()
        .whereType<File>()
        .map((file) => 'assets/licenses/${file.uri.pathSegments.last}')
        .toSet();
    expect(onDisk.difference(registered), isEmpty, reason: 'unused text');
  });

  test('the texts are declared as assets', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('    - assets/licenses/\n'));
    expect(pubspec, contains('    - assets/fonts/OFL.txt\n'));
  });

  test('the components named in #354 are in the list', () {
    final packages = {
      for (final license in thirdPartyLicenses) ...license.packages,
    };
    expect(
      packages,
      containsAll([
        'PDFium',
        'PCRE2',
        'zxing-cpp',
        'Tesseract OCR',
        'Marian',
        'SQLite3 Multiple Ciphers',
        'AndroidX',
        'kotlinx.coroutines',
        'Microsoft Visual C++ Runtime',
      ]),
    );
  });

  group('each platform gets its own entries', () {
    Future<Map<String, String>> entriesFor(TargetPlatform platform) async {
      final entries = await thirdPartyLicenseEntries(platform).toList();
      return {
        for (final entry in entries)
          for (final package in entry.packages)
            package: entry.paragraphs.map((p) => p.text).join('\n'),
      };
    }

    for (final platform in everyPlatform) {
      test(platform.name, () async {
        final entries = await entriesFor(platform);
        // In every package.
        for (final package in [
          'SQLite3 Multiple Ciphers',
          'PDFium',
          'Noto Sans',
          'Mozilla Translations',
          'Marian',
          'PCRE2',
          'OpenStreetMap',
          'Abbildungen Erste Hilfe',
        ]) {
          expect(entries[package], isNotNull, reason: package);
        }
        // #172: the first aid pictures, each credited, and the share-alike
        // licences they are under in full.
        final pictures = entries['Abbildungen Erste Hilfe']!;
        expect(pictures, contains('Author: TenarAiuola'));
        expect(pictures, contains('Attribution-ShareAlike 3.0 Unported'));
        expect(pictures, contains('Attribution-ShareAlike 4.0 International'));
        expect(entries['PDFium'], contains('The PDFium Authors'));
        expect(entries['PCRE2'], contains('PCRE2 LICENCE'));
        expect(entries['Noto Sans'], contains('SIL OPEN FONT LICENSE'));
        expect(entries['Mozilla Translations'], contains('Mozilla Public'));
        // A component under the Apache licence carries its full text.
        expect(entries['SentencePiece'], contains('TERMS AND CONDITIONS'));

        final android = platform == TargetPlatform.android;
        final windows = platform == TargetPlatform.windows;
        expect(entries.containsKey('zxing-cpp'), android);
        expect(entries.containsKey('Tesseract OCR'), android);
        expect(entries.containsKey('AndroidX'), android);
        expect(entries.containsKey('Microsoft Visual C++ Runtime'), windows);
        expect(entries.containsKey('WebView2 SDK'), windows);
        if (android) {
          expect(entries['zxing-cpp'], contains('TERMS AND CONDITIONS'));
          expect(
            entries['libjpeg (IJG)'],
            contains('based in part on the work of the Independent JPEG'),
          );
        }
      });
    }
  });

  test('the start registers them with Flutter, once', () async {
    // Flutter's own collector for its NOTICES file is not part of this.
    LicenseRegistry.reset();
    registerThirdPartyLicenses();
    registerThirdPartyLicenses();

    final entries = await LicenseRegistry.licenses.toList();
    final packages = [for (final entry in entries) ...entry.packages];
    // A test runs as Android.
    expect(
      packages,
      containsAll([
        'SQLite3 Multiple Ciphers',
        'PDFium',
        'Marian',
        'PCRE2',
        'zxing-cpp',
        'Tesseract OCR',
        'Leptonica',
      ]),
    );
    expect(packages.where((p) => p == 'PDFium'), hasLength(1));

    // And the start is where that happens.
    expect(
      File('lib/main.dart').readAsStringSync(),
      contains('  registerThirdPartyLicenses();\n'),
    );
  });
}
