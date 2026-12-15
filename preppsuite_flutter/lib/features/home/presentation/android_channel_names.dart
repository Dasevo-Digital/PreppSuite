import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notification_service.dart';
import '../../../core/notifications_provider.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Names Android's notification channels in the app's language (#344).
/// Draws nothing.
///
/// Once at start and again when the language changes, and only with
/// notifications on: without them there is nothing to name.
class AndroidChannelNames extends ConsumerStatefulWidget {
  const AndroidChannelNames({super.key});

  @override
  ConsumerState<AndroidChannelNames> createState() =>
      _AndroidChannelNamesState();
}

class _AndroidChannelNamesState extends ConsumerState<AndroidChannelNames> {
  /// The language the channels were last named in.
  String? _named;

  void _name() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (!ref.read(notificationsEnabledProvider)) return;
    final l10n = AppLocalizations.of(context)!;
    if (_named == l10n.localeName) return;
    _named = l10n.localeName;
    unawaited(
      NotificationService.instance.nameAndroidChannels(l10n).catchError((_) {
        // Tried again with the next start or language.
        _named = null;
      }),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _name();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(notificationsEnabledProvider, (_, enabled) {
      if (enabled) _name();
    });
    return const SizedBox.shrink();
  }
}
