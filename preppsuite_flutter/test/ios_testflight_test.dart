import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What `tool/ios_testflight.sh` builds and how it sends it up (#426), up
/// to the point where it would check out the tag: its dry run.
///
/// Every build is a store build without the Ko-fi link (guideline 3.1.1).
/// `--upload` stays for internal testers; `--upload-store` makes a build
/// that can go to App Store review and needs the address of the privacy
/// notes for it. The script runs in a repository of its own here, with a
/// tag on a made-up pubspec, and with a `security` that answers from this
/// test instead of the login keychain.
void main() {
  final script = File('../tool/ios_testflight.sh').absolute.path;
  final skip = Platform.isWindows ? 'needs bash and git' : null;
  const address = 'https://example.org/datenschutz';

  late Directory root;
  setUp(() {
    root = Directory.systemTemp.createTempSync('testflight');
    Directory('${root.path}/tool').createSync();
    File(script).copySync('${root.path}/tool/ios_testflight.sh');
    Directory('${root.path}/preppsuite_flutter').createSync();
    File(
      '${root.path}/preppsuite_flutter/pubspec.yaml',
    ).writeAsStringSync('name: probe\nversion: 9.9.9+99\n');
    Directory('${root.path}/tmp').createSync();
    final bin = Directory('${root.path}/bin')..createSync();
    // `security find-generic-password -s <item> -w`, from the environment.
    // The key in the form the script also takes, as the .p8 text itself.
    File('${bin.path}/security').writeAsStringSync(r'''#!/bin/sh
item=
while [ $# -gt 0 ]; do
  [ "$1" = -s ] && item="$2"
  shift
done
case "$item" in
  de.dasevo.preppsuite.asc-key-id) echo KEYID00000 ;;
  de.dasevo.preppsuite.asc-issuer) echo issuer-0000 ;;
  de.dasevo.preppsuite.asc-key) printf '%s\n%s\n%s\n' "$PROBE_KEY_HEAD" AAAA "$PROBE_KEY_TAIL" ;;
  de.dasevo.preppsuite.privacy-url)
    [ -n "${PROBE_PRIVACY_URL:-}" ] || exit 44
    echo "$PROBE_PRIVACY_URL" ;;
  *) exit 44 ;;
esac
''');
    Process.runSync('chmod', ['755', '${bin.path}/security']);
    // A tag on a tree is all the script reads before the build: the tag
    // and the pubspec under it. No commit, so no identity is needed.
    for (final args in [
      ['init', '-q'],
      ['add', '-A'],
    ]) {
      final result = Process.runSync('git', args, workingDirectory: root.path);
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

  Future<ProcessResult> run(List<String> args, {String? privacyUrl}) {
    return Process.run(
      'bash',
      ['${root.path}/tool/ios_testflight.sh', '9.9.9', ...args],
      environment: {
        'PATH': '${root.path}/bin:${Platform.environment['PATH']}',
        'TMPDIR': '${root.path}/tmp',
        'TESTFLIGHT_DRY_RUN': '1',
        'TESTFLIGHT_REF': '',
        'PREPPSUITE_TEAM_ID': 'TEAM000000',
        'PROBE_KEY_HEAD':
            '-----BEGIN '
            'PRIVATE KEY-----',
        'PROBE_KEY_TAIL':
            '-----END '
            'PRIVATE KEY-----',
        'PROBE_PRIVACY_URL': privacyUrl ?? '',
      },
    );
  }

  test('every build leaves the Ko-fi link out', () async {
    final result = await run([]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('--dart-define=PREPPSUITE_STORE=true'));
    expect(result.stdout, contains('Version 9.9.9 (99)'));
    expect(result.stdout, isNot(contains('PREPPSUITE_PRIVACY_URL')));
    expect(result.stdout, contains('Hochladen: nein'));
  }, skip: skip);

  test('--upload is for internal testers only', () async {
    final result = await run(['--upload'], privacyUrl: address);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('--dart-define=PREPPSUITE_STORE=true'));
    expect(result.stdout, contains('PREPPSUITE_PRIVACY_URL'));
    expect(
      result.stdout,
      matches(
        RegExp(r'<key>testFlightInternalTestingOnly</key>\s*<true/>'),
      ),
    );
    // Nothing of the account on the screen.
    expect(result.stdout, isNot(contains(address)));
    expect(result.stdout, isNot(contains('TEAM000000')));
  }, skip: skip);

  test('--upload-store makes a build App Store review can take', () async {
    final result = await run(['--upload-store'], privacyUrl: address);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('--dart-define=PREPPSUITE_STORE=true'));
    expect(
      result.stdout,
      contains('--dart-define=PREPPSUITE_PRIVACY_URL=(aus dem Schlüsselbund)'),
    );
    expect(result.stdout, contains('<string>app-store-connect</string>'));
    expect(result.stdout, isNot(contains('testFlightInternalTestingOnly')));
    expect(result.stdout, isNot(contains(address)));
  }, skip: skip);

  test('--upload-store is refused without the privacy notes', () async {
    final result = await run(['--upload-store']);
    expect(result.exitCode, 1);
    expect(result.stderr, contains('de.dasevo.preppsuite.privacy-url'));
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
    expect(result.stderr, contains('--upload-store'));
  }, skip: skip);
}
