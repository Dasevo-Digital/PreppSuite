import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notification_capabilities.dart';
import '../../../core/notification_service.dart';
import '../../../core/notifications_provider.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Whether the running blackout will be announced (#444), and what to do
/// where it will not: a household that relies on being told has to know
/// when nobody is going to.
class OutageReminderNote extends ConsumerWidget {
  const OutageReminderNote({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final small = Theme.of(context).textTheme.bodySmall;
    if (!supportsScheduledNotifications) {
      return Text(l10n.outageReminderUnsupported, style: small);
    }
    final enabled = ref.watch(notificationsEnabledProvider);
    final blocked =
        enabled && ref.watch(systemNotificationsAllowedProvider).value == false;
    if (enabled && !blocked) {
      return Text(
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android
            ? '${l10n.outageReminderOn} ${l10n.outageReminderLate}'
            : l10n.outageReminderOn,
        style: small,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.outageReminderOff, style: small),
        TextButton.icon(
          onPressed: () => _turnOn(ref),
          icon: const Icon(Icons.notifications_active_outlined),
          label: Text(l10n.outageReminderTurnOn),
        ),
      ],
    );
  }

  /// Asks the system, and leads to its settings where it has been refused
  /// for good and asking shows nothing.
  static Future<void> _turnOn(WidgetRef ref) async {
    final switched = ref.read(notificationsEnabledProvider.notifier);
    final container = ProviderScope.containerOf(ref.context, listen: false);
    await switched.setEnabled(true);
    if (!container.read(notificationsEnabledProvider)) {
      await NotificationService.instance.openSystemNotificationSettings();
    }
    container.invalidate(systemNotificationsAllowedProvider);
  }
}
