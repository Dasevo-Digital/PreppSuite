import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The Windows half of our copy of `flutter_tts`, read as source (#519).
///
/// Only a Windows machine compiles it, and what these guard shows there
/// alone: a button that never appears, a crash on the first reading, a
/// button that stays on "stop".
void main() {
  final source = File(
    '../third_party/flutter_tts/windows/flutter_tts_plugin.cpp',
  ).readAsStringSync();
  // The file holds two implementations. An ordinary Windows compiles the
  // first; what follows `#endif` is common to both.
  final first = source.indexOf('\n#else');
  final common = source.indexOf('\n#endif');
  final compiled = source.substring(0, first) + source.substring(common);

  test('Windows answers everything the app asks of the voice', () {
    // `isLanguageAvailable` was not among them. The plugin said "not
    // implemented", the app read that as a device without a voice, and
    // nobody on Windows ever saw "read aloud".
    final asked = RegExp(r'_engine\.(\w+)\(')
        .allMatches(
          File(
            'lib/features/first_aid/application/step_speech.dart',
          ).readAsStringSync(),
        )
        .map((match) => match.group(1)!)
        .toSet();
    expect(asked, containsAll(['isLanguageAvailable', 'speak', 'stop']));
    for (final method in asked) {
      expect(compiled, contains('compare("$method") == 0'), reason: method);
    }
  });

  test('whether there is a voice is answered as true or false', () {
    // The app compares with `true`, and the 1 the other answers use is not.
    final answer = _after(compiled, 'compare("isLanguageAvailable") == 0');
    expect(answer, contains('bool available = false;'));
    expect(answer, contains('flutter::EncodableValue(available)'));
  });

  test('the voice that was promised is the one that is set', () {
    expect(
      _after(compiled, 'compare("isLanguageAvailable") == 0'),
      contains('voiceFor('),
    );
    expect(
      _after(compiled, 'void FlutterTtsPlugin::setLanguage('),
      contains('voiceFor('),
    );
  });

  test('stopping before anything was said has nobody to answer', () {
    // `stop` comes before every reading, the first one included, and
    // dereferenced the answer nobody was waiting for.
    expect(compiled, isNot(contains('speakResult->')));
    expect(
      _after(compiled, 'void FlutterTtsPlugin::finishSpeak('),
      contains('if (waiting) waiting->Success('),
    );
  });

  test('the player speaks to the app on the window\'s thread only', () {
    // It calls back on one of its own, where a channel must not be used.
    final player = _after(compiled, 'void FlutterTtsPlugin::addMplayer()');
    expect(player, isNot(contains('methodChannel')));
    expect(player, contains('mPlayer.MediaEnded('));
    // Without a sound device this comes instead, and `speak` waited.
    expect(player, contains('mPlayer.MediaFailed('));
    final done = _after(compiled, 'FlutterTtsPlugin::playerDone(');
    final there = done.indexOf('co_await window;');
    expect(there, isNonNegative);
    expect(done.indexOf('owner.expired()'), greaterThan(there));
    expect(
      done.indexOf('methodChannel'),
      greaterThan(done.indexOf('owner.expired()')),
    );
  });

  test('a synthesis that fails still ends the reading', () {
    final speak = _after(compiled, 'FlutterTtsPlugin::asyncSpeak(');
    expect(
      speak.indexOf('finishSpeak(false);'),
      greaterThan(speak.indexOf('catch (...)')),
    );
    // And one that was stopped meanwhile says nothing.
    expect(
      speak.indexOf('number != playerNumber'),
      allOf(isNonNegative, lessThan(speak.indexOf('mPlayer.Play()'))),
    );
  });
}

/// The first block after [signature].
String _after(String source, String signature) {
  final start = source.indexOf(signature);
  expect(start, isNonNegative, reason: '$signature is not in the source');
  final open = source.indexOf('{', start);
  var depth = 0;
  for (var i = open; i < source.length; i++) {
    if (source[i] == '{') depth++;
    if (source[i] == '}' && --depth == 0) return source.substring(open, i + 1);
  }
  fail('$signature has no end');
}
