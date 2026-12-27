import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What the systems are told about the files the app takes (#533).
///
/// None of this can fail loudly: a type missing here is an app that is not
/// offered under "Open with", and one entry too many is an app that takes
/// over every PDF of the device.
void main() {
  for (final platform in ['ios', 'macos']) {
    group(platform, () {
      final plist = File('$platform/Runner/Info.plist').readAsStringSync();

      test('every type the app declares has an extension it reads', () {
        for (final extension in [
          'gpx',
          'kml',
          'md',
          'markdown',
          'pmtiles',
          'zim',
          'preppsuite',
        ]) {
          expect(plist, contains('<string>$extension</string>'));
        }
        for (final type in [
          'com.topografix.gpx',
          'com.google.earth.kml',
          'net.daringfireball.markdown',
          'org.protomaps.pmtiles',
          'org.openzim.zim',
          'de.dasevo.preppsuite.backup',
        ]) {
          expect(
            type.allMatches(plist),
            hasLength(2),
            reason: '$type: once declared, once offered',
          );
        }
        for (final type in [
          'com.adobe.pdf',
          'org.idpf.epub-container',
          'public.comma-separated-values-text',
        ]) {
          expect(plist, contains('<string>$type</string>'));
        }
      });

      test('only its own backup opens in the app by itself', () {
        final ranks = [
          for (final match in RegExp(
            r'<key>LSHandlerRank</key>\s*<string>(\w+)</string>\s*'
            r'<key>LSItemContentTypes</key>\s*<array>([\s\S]*?)</array>',
          ).allMatches(plist))
            (match.group(1), match.group(2)!.trim()),
        ];
        expect(ranks, hasLength(5));
        for (final (rank, types) in ranks) {
          expect(
            rank,
            types == '<string>de.dasevo.preppsuite.backup</string>'
                ? 'Owner'
                : 'Alternate',
            reason: types,
          );
        }
      });

      test('a backup has a name in every language', () {
        for (final language in ['de', 'en', 'es']) {
          expect(
            File(
              '$platform/Runner/$language.lproj/InfoPlist.strings',
            ).readAsStringSync(),
            contains('"PreppSuite backup" = '),
            reason: language,
          );
        }
      });

      test('the receiver is built into the app', () {
        expect(
          'IncomingFiles.swift in Sources'.allMatches(
            File('$platform/Runner.xcodeproj/project.pbxproj')
                .readAsStringSync(),
          ),
          hasLength(2),
        );
      });
    });
  }

  test('iOS does not hand a file to Flutter as a route', () {
    expect(
      File('ios/Runner/Info.plist').readAsStringSync(),
      matches(RegExp(r'<key>FlutterDeepLinkingEnabled</key>\s*<false/>')),
    );
  });

  group('android', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();

    /// The `<activity>` named [name], up to its end.
    String activity(String name) {
      final start = manifest.lastIndexOf(
        '<activity',
        manifest.indexOf('android:name="$name"'),
      );
      return manifest.substring(
        start,
        manifest.indexOf('</activity>', start),
      );
    }

    test('files come through their own door, not to MainActivity', () {
      final main = activity('.MainActivity');
      expect(main, isNot(contains('android.intent.action.VIEW')));
      expect(main, isNot(contains('android.intent.action.SEND')));

      final door = activity('.ReceiveFileActivity');
      expect(door, contains('android.intent.action.VIEW'));
      expect(door, contains('android.intent.action.SEND"'));
      expect(door, contains('android.intent.action.SEND_MULTIPLE'));
      expect(door, contains('application/octet-stream'));
      expect(door, contains('android:scheme="content"'));
      expect(door, isNot(contains('android:scheme="file"')));
    });

    test('the share sheet does not offer the app for every text', () {
      final door = activity('.ReceiveFileActivity');
      final send = door.substring(door.indexOf('android.intent.action.SEND"'));
      expect(send, isNot(contains('text/plain')));
      expect(door, isNot(contains('*/*')));
    });

    const sources = 'android/app/src/main/kotlin/de/dasevo/preppsuite';

    test('a file is passed on as clip data, never as the data', () {
      final door = File(
        '$sources/ReceiveFileActivity.kt',
      ).readAsStringSync();
      expect(door, contains('forward.clipData = clip'));
      expect(door, isNot(contains('forward.data')));
      expect(door, isNot(contains('setData')));
    });

    test('the file the app was started with is not dropped', () {
      // onCreate comes before the engine is configured, and with it before
      // every bridge that is only created there.
      final main = File('$sources/MainActivity.kt').readAsStringSync();
      expect(
        main,
        contains('private val incomingFiles = IncomingFiles(this)'),
      );
      expect(
        main,
        contains(
          'if (savedInstanceState == null) incomingFiles.receive(intent)',
        ),
      );
    });

    test('MainActivity believes nobody about the files it is given', () {
      final receiver = File('$sources/IncomingFiles.kt').readAsStringSync();
      expect(
        receiver,
        contains('uri.scheme != ContentResolver.SCHEME_CONTENT || isOwn(uri)'),
      );
      expect(receiver, contains('FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY'));
    });
  });
}
