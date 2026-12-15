import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/notification_service.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

/// Android's notification channels, as a household sees them in the
/// system settings (#344).
void main() {
  final source = File('lib/core/notification_service.dart').readAsStringSync();

  /// Every channel a notification is posted to, with the importance it
  /// asks for: the first notification makes the channel with it.
  final posted = {
    for (final match in RegExp(
      r"AndroidNotificationDetails\(\s*'([\w-]+)',[^;]*?importance: Importance\.(\w+)",
      dotAll: true,
    ).allMatches(source))
      match.group(1)!: match.group(2)!,
  };

  test('the source posts to the channels this test expects', () {
    expect(posted, isNotEmpty);
    expect(posted, contains('expiry'));
  });

  for (final locale in AppLocalizations.supportedLocales) {
    test('every channel is named in ${locale.languageCode}', () {
      final channels = androidNotificationChannels(
        lookupAppLocalizations(locale),
      );
      final ids = channels.map((channel) => channel.id).toSet();
      expect(ids, hasLength(channels.length));
      expect(ids, containsAll(posted.keys));
      expect(ids, contains(extremeWarningChannel.id));
      for (final channel in channels) {
        expect(channel.name, isNotEmpty, reason: channel.id);
        // As important as its notifications ask, should it be made here.
        if (posted[channel.id] case final importance?) {
          expect(channel.importance.toString(), endsWith(importance));
        }
      }
    });
  }

  test('English and Spanish are not German', () {
    String warnings(String language) => androidNotificationChannels(
      lookupAppLocalizations(Locale(language)),
    ).firstWhere((channel) => channel.id == 'warnings').name;
    expect(warnings('de'), 'Warnungen');
    expect(warnings('en'), 'Warnings');
    expect(warnings('es'), 'Avisos');
    final extreme = androidNotificationChannels(
      lookupAppLocalizations(const Locale('en')),
    ).firstWhere((channel) => channel.id == extremeWarningChannel.id);
    expect(extreme.importance, Importance.max);
  });

  test('a document deadline does not name its channel after itself', () {
    // The channel took the first reminder's title for good.
    expect(
      RegExp(
        r"'document-deadlines',\s*title,",
      ).hasMatch(source),
      isFalse,
    );
  });
}
