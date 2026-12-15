/// The name every request of this app goes out under (#437).
///
/// One name, with the installed version and where the code is, for every
/// service the app asks. Until #437 six places sent a fixed
/// `PreppSuite/1.0` whatever the version, only the map download sent the
/// real one, and everything else -- the BBK, MeteoAlarm, the gauges, the
/// probes and the rest -- went out as `Dart/<version> (dart:io)`, which
/// every Dart program there is sends. Overpass answers that with 406
/// (#119); a warning service that did the same would drop warnings
/// without a word. [TimeoutClient] now sets this name on every request
/// that does not carry its own.
///
/// No address of anybody in it and nothing about the device: only the
/// app, its version and the public mirror of its code. Every install of
/// one version sends the same string.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Where the app can be found, for a server that wants to know who is
/// asking. The public mirror of the code.
const appProjectUrl = 'https://github.com/Dasevo-Digital/PreppSuite';

/// `PreppSuite/<version> (+<project>)`, or with [purpose] in front of the
/// address where a service asks what a request is for.
///
/// Without a [version] the name stands alone: better than a made-up one,
/// which is what the fixed `1.0` was.
String appUserAgent([String? version, String? purpose]) {
  final named = version == null || version.isEmpty
      ? 'PreppSuite'
      : 'PreppSuite/$version';
  return '$named (${[?purpose, '+$appProjectUrl'].join('; ')})';
}

String? _installedVersion;
Future<String?>? _asking;

/// The installed version, asked of the platform once.
///
/// Null where the platform does not say -- a test without the plugin, an
/// isolate started before the plugins are -- and then asked again next
/// time rather than remembered as unknown. `main` waits for it before the
/// first screen, so every request of the app carries it.
Future<String?> installedAppVersion() {
  final known = _installedVersion;
  if (known != null) return Future.value(known);
  final asking = _asking ??= _askPlatform();
  unawaited(
    asking.whenComplete(() {
      if (identical(_asking, asking)) _asking = null;
    }),
  );
  return asking;
}

Future<String?> _askPlatform() async {
  try {
    final version = (await PackageInfo.fromPlatform()).version;
    if (version.isNotEmpty) _installedVersion = version;
    return _installedVersion;
  } on Object {
    return null;
  }
}

/// The version, if it is known yet.
String? knownAppVersion() => _installedVersion;

/// [appUserAgent] as it stands now, without waiting.
///
/// What every request uses: waiting on the platform for each one would
/// put a channel call in front of every warning poll. Before the version
/// is known -- a background isolate's first request -- the name goes out
/// without it, and the platform is asked for next time.
String currentAppUserAgent({String? purpose}) {
  if (_installedVersion == null) unawaited(installedAppVersion());
  return appUserAgent(_installedVersion, purpose);
}

/// [appUserAgent] with the installed version, waiting for it.
Future<String> installedAppUserAgent({String? purpose}) async =>
    appUserAgent(await installedAppVersion(), purpose);

/// Forgets the version asked for, so a test can set another.
@visibleForTesting
void resetInstalledAppVersion() {
  _installedVersion = null;
  _asking = null;
}
