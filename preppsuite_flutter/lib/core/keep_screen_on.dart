import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:wakelock_plus/wakelock_plus.dart';

/// What [keepScreenOn] asks the platform for. A test puts a recorder
/// here; there is no display to hold on under `flutter test`.
@visibleForTesting
Future<void> Function(bool on) screenAwakeToggle = _platformToggle;

Future<void> _platformToggle(bool on) => WakelockPlus.toggle(enable: on);

/// Keeps the display on while [on], for a screen somebody watches rather
/// than touches.
///
/// Wrapped the way the distress signal and the Morse lamp wrap it: a
/// platform that cannot hold the screen on -- a desktop session without
/// the portal behind it -- must not cost the screen its job.
void keepScreenOn(bool on) {
  unawaited(screenAwakeToggle(on).catchError((Object _) {}));
}
