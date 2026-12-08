import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The Mac App Store build (#457): what the project carries for it, and
/// what `tool/macos_appstore.sh` builds and how it sends it up, up to the
/// point where it would check out the tag (its dry run).
///
/// The script runs in a repository of its own here, with a tag on a
/// made-up pubspec, and with a `security` that answers from this test
/// instead of the login keychain -- as `ios_testflight_test.dart` does.
void main() {
  group('the project', () {
    test('the Mac app runs in the sandbox, which the Mac App Store demands '
        '(guideline 2.4.5)', () {
      final entitlements = File(
        'macos/Runner/Release.entitlements',
      ).readAsStringSync();
      expect(
        entitlements,
        matches(
          RegExp(r'<key>com.apple.security.app-sandbox</key>\s*<true/>'),
        ),
      );
      // A temporary exception is what App Review asks about first; the
      // one for the old containers went with #423.
      expect(entitlements, isNot(contains('temporary-exception')));
    });

    test('Info.plist names the category and answers export compliance', () {
      final plist = File('macos/Runner/Info.plist').readAsStringSync();
      // Without a category the Mac App Store refuses the package. The
      // same as the App Store entry's primary category, which iPhone and
      // Mac share.
      expect(
        plist,
        matches(
          RegExp(
            r'<key>LSApplicationCategoryType</key>\s*'
            r'<string>public.app-category.utilities</string>',
          ),
        ),
      );
      // NO for the same reason as on the iPhone, and only while France is
      // left out (docs/app-store.md, section 1).
      final answer = RegExp(
        r'<key>ITSAppUsesNonExemptEncryption</key>\s*<(true|false)/>',
      ).firstMatch(plist)?.group(1);
      expect(answer, 'false');
      expect(
        File('ios/Runner/Info.plist').readAsStringSync(),
        matches(
          RegExp(r'<key>ITSAppUsesNonExemptEncryption</key>\s*<false/>'),
        ),
        reason: 'one answer for both platforms',
      );
    });

    test('the privacy manifest is the iPhone one without the widget, and '
        'goes into the bundle', () {
      final mac = File('macos/Runner/PrivacyInfo.xcprivacy').readAsStringSync();
      final ios = File('ios/Runner/PrivacyInfo.xcprivacy').readAsStringSync();
      Set<String> reasons(String text) => {
        for (final match in RegExp(
          r'<string>([0-9A-F]{4}\.\d)</string>',
        ).allMatches(text))
          match.group(1)!,
      };
      // No widget on the Mac, so no app group defaults.
      expect(reasons(mac), reasons(ios).difference({'1C8F.1'}));
      Set<String> collected(String text) => {
        for (final match in RegExp(
          r'<key>NSPrivacyCollectedDataType</key>\s*<string>([^<]+)</string>',
        ).allMatches(text))
          match.group(1)!,
      };
      // One App Store entry, one privacy label for both platforms.
      expect(collected(mac), collected(ios));
      expect(
        mac,
        matches(RegExp(r'<key>NSPrivacyTracking</key>\s*<false/>')),
      );

      final project = File(
        'macos/Runner.xcodeproj/project.pbxproj',
      ).readAsStringSync();
      final phase = RegExp(
        r'/\* Resources \*/ = \{\s*isa = PBXResourcesBuildPhase;.*?files = \((.*?)\);',
        dotAll: true,
      ).allMatches(project).map((m) => m.group(1)!).join();
      expect(phase, contains('PrivacyInfo.xcprivacy in Resources'));
      expect(project, contains('path = Runner/PrivacyInfo.xcprivacy;'));
    });
  });

  group('tool/macos_appstore.sh', () {
    final script = File('../tool/macos_appstore.sh').absolute.path;
    final skip = Platform.isWindows ? 'needs bash and git' : null;
    const address = 'https://example.org/datenschutz';

    late Directory root;
    setUp(() {
      root = Directory.systemTemp.createTempSync('macstore');
      Directory('${root.path}/tool').createSync();
      File(script).copySync('${root.path}/tool/macos_appstore.sh');
      Directory('${root.path}/preppsuite_flutter').createSync();
      File(
        '${root.path}/preppsuite_flutter/pubspec.yaml',
      ).writeAsStringSync('name: probe\nversion: 9.9.9+99\n');
      Directory('${root.path}/tmp').createSync();
      final bin = Directory('${root.path}/bin')..createSync();
      File('${bin.path}/security').writeAsStringSync(r'''#!/bin/sh
item=
while [ $# -gt 0 ]; do
  [ "$1" = -s ] && item="$2"
  shift
done
case "$item" in
  de.dasevo.preppsuite.privacy-url)
    [ -n "${PROBE_PRIVACY_URL:-}" ] || exit 44
    echo "$PROBE_PRIVACY_URL" ;;
  *) exit 44 ;;
esac
''');
      Process.runSync('chmod', ['755', '${bin.path}/security']);
      for (final args in [
        ['init', '-q'],
        ['add', '-A'],
      ]) {
        final result = Process.runSync(
          'git',
          args,
          workingDirectory: root.path,
        );
        expect(result.exitCode, 0, reason: '${result.stderr}');
      }
      final tree = Process.runSync('git', [
        'write-tree',
      ], workingDirectory: root.path);
      Process.runSync('git', [
        'update-ref',
        'refs/tags/v9.9.9',
        '${tree.stdout}'.trim(),
      ], workingDirectory: root.path);
    });
    tearDown(() => root.deleteSync(recursive: true));

    Future<ProcessResult> run(
      List<String> args, {
      String? privacyUrl,
      String ref = '',
    }) {
      return Process.run(
        'bash',
        ['${root.path}/tool/macos_appstore.sh', '9.9.9', ...args],
        environment: {
          'PATH': '${root.path}/bin:${Platform.environment['PATH']}',
          'TMPDIR': '${root.path}/tmp',
          'MACSTORE_DRY_RUN': '1',
          'MACSTORE_REF': ref,
          'PREPPSUITE_TEAM_ID': 'TEAM000000',
          'PROBE_PRIVACY_URL': privacyUrl ?? '',
        },
      );
    }

    test('every build is a store build, without the Ko-fi link', () async {
      final result = await run([]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(result.stdout, contains('--dart-define=PREPPSUITE_STORE=true'));
      expect(result.stdout, contains('Version 9.9.9 (99), macOS'));
      expect(result.stdout, contains('Hochladen: nein'));
    }, skip: skip);

    test('--upload goes to App Store Connect as a package for the store, '
        'and says nothing of the account', () async {
      final result = await run(['--upload'], privacyUrl: address);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(
        result.stdout,
        contains(
          '--dart-define=PREPPSUITE_PRIVACY_URL=(aus dem Schlüsselbund)',
        ),
      );
      expect(result.stdout, contains('<string>app-store-connect</string>'));
      expect(
        result.stdout,
        matches(RegExp(r'<key>destination</key>\s*<string>upload</string>')),
      );
      expect(result.stdout, contains('nicht eingereicht'));
      expect(result.stdout, isNot(contains('testFlightInternalTestingOnly')));
      expect(result.stdout, isNot(contains(address)));
      expect(result.stdout, isNot(contains('TEAM000000')));
    }, skip: skip);

    test('--upload is refused without the privacy notes', () async {
      final result = await run(['--upload']);
      expect(result.exitCode, 1);
      expect(result.stderr, contains('de.dasevo.preppsuite.privacy-url'));
    }, skip: skip);

    test('only the tag goes up, a trial from another commit never', () async {
      final result = await run(
        [
          '--upload',
        ],
        privacyUrl: address,
        ref: 'HEAD',
      );
      expect(result.exitCode, 1);
      expect(result.stderr, contains('nur der Tag v9.9.9'));
    }, skip: skip);

    test('an address the app would not link to is refused', () async {
      for (final wrong in ['http://example.org/datenschutz', 'example.org']) {
        final result = await run([], privacyUrl: wrong);
        expect(result.exitCode, 1, reason: wrong);
        expect(result.stderr, contains('keine https-Adresse'), reason: wrong);
        expect(result.stderr, isNot(contains(wrong)), reason: wrong);
      }
    }, skip: skip);

    test('an unknown option is refused, not taken for no upload', () async {
      final result = await run(['--uplaod']);
      expect(result.exitCode, 1);
      expect(result.stderr, contains('--upload'));
    }, skip: skip);
  });
}
