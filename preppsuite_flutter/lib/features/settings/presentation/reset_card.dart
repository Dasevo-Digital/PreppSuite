import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/temporary_files.dart';
import '../../../core/app_database_providers.dart';
import '../../../core/error_log.dart';
import '../../../core/locale_provider.dart';
import '../../../core/notification_service.dart';
import '../../../core/notifications_provider.dart';
import '../../../core/settings_arrival.dart';
import '../../../core/settings_file_store.dart';
import '../../../core/theme_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../model/household_profile.dart';
import '../../emergency_points/application/emergency_points.dart';
import '../../energy/application/outage_alarms.dart';
import '../../first_aid/application/defibrillators.dart';
import '../../first_aid/application/knowledge_check_store.dart';
import '../../home/application/home_screen_widget.dart';
import '../../home/application/nearby_emergency_contacts.dart';
import '../../household/application/household_providers.dart';
import '../../household/application/lock_screen_card_file.dart';
import '../../inventory/application/charge_reminder_provider.dart';
import '../../inventory/application/inventory_photo_service.dart';
import '../../inventory/application/photo_content_index.dart';
import '../../knowledge/application/article_traces.dart';
import '../../knowledge/application/personal_document_index.dart';
import '../../knowledge/application/personal_document_store.dart';
import '../../maps/application/map_source_preference.dart';
import '../../maps/application/map_source_store.dart';
import '../../maps/application/vector_tile_disk_cache.dart';
import '../../sharing/application/folder_key_store.dart';
import '../../sharing/application/settings_sync_store.dart';
import '../../sharing/application/shared_folder_store.dart';
import '../../sharing/application/shared_folder_sync_service.dart';
import '../../sharing/application/sharing_providers.dart';
import '../../shelters/application/shelter_cache.dart';
import '../../warnings/application/stored_warnings.dart';
import '../../warnings/application/warning_freshness.dart';
import '../../warnings/application/warning_notification_scope.dart';
import '../../warnings/application/weather_outlook_store.dart';
import '../application/backup_reminder.dart';
import '../application/daily_copy.dart';
import '../application/local_encryption_readiness_store.dart';
import '../../../core/database_snapshots.dart';
import '../../../core/local_database_encryption.dart';

class ResetCard extends ConsumerWidget {
  const ResetCard({super.key, required this.profile, required this.l10n});

  final HouseholdProfile profile;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    child: Column(
      children: [
        ListTile(
          leading: const Icon(Icons.settings_backup_restore),
          title: Text(l10n.resetSettings),
          subtitle: Text(l10n.resetSettingsHint),
          onTap: () => _resetSettings(context, ref),
        ),
        const Divider(height: 1),
        ListTile(
          leading: Icon(
            Icons.delete_forever_outlined,
            color: Theme.of(context).colorScheme.error,
          ),
          title: Text(l10n.resetHousehold),
          subtitle: Text(l10n.resetHouseholdHint),
          onTap: () => _resetHousehold(context, ref),
        ),
      ],
    ),
  );

  Future<bool> _confirm(BuildContext context, String body) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.resetConfirmTitle),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.resetTitle),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _resetSettings(BuildContext context, WidgetRef ref) async {
    if (!await _confirm(context, l10n.resetSettingsHint)) return;
    final prefs = await SharedPreferences.getInstance();
    for (final key in const [
      'localeOverride',
      'themeModeOverride',
      'notificationsEnabled',
      'expiryLeadDays',
      'chargeReminderDays',
      'reviewReminderDays',
      'mapTileProvider',
      'mapSourcePreference',
      'warningExtraRegions',
      ...WarningNotificationScopeStore.keys,
    ]) {
      await prefs.remove(key);
    }
    await _forgetMapKey();
    // The additional regions are mirrored into preferences for the
    // background worker, but the profile is their source of truth. Clear
    // both, otherwise the next profile save would restore them.
    await ref
        .read(householdProfileProvider.notifier)
        .save(profile.copyWith(extraRegions: const []));
    ref.invalidate(localeOverrideProvider);
    ref.invalidate(themeModeProvider);
    ref.invalidate(notificationsEnabledProvider);
    ref.invalidate(mapSourceProvider);
    // The lead times and the charge interval are read once at start and
    // read again only when settings arrive; without this they stayed at
    // the old values, on screen and in the reminders, until a restart.
    announceSettingsArrival();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.resetDone)),
      );
    }
  }

  /// The key somebody got from MapTiler for themselves. It lies in the
  /// system's key store, not in the preferences, where alone it was looked
  /// for until #535.
  static Future<void> _forgetMapKey() async {
    try {
      await const MapSourceStore()
          .saveApiKey(null)
          .timeout(const Duration(seconds: 10));
    } on Object {
      // A key store that is out of reach right now, or waits for a password
      // nobody types, keeps nobody from resetting the rest.
    }
  }

  Future<void> _resetHousehold(BuildContext context, WidgetRef ref) async {
    if (!await _confirm(context, l10n.resetConfirmHousehold)) return;
    if (!context.mounted) return;
    // For what comes after the shell is gone, and this card's ref with it.
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final db = ref.read(appDatabaseProvider);
    // Out of the folder before anything is deleted, and after any run
    // under way has finished: a run that saw the rows go wrote the empty
    // household over this device's file (#336).
    await ref.read(sharedFolderProvider.notifier).leaveFolder();
    // Pictures first: the rows are the only record of which files were
    // this household's.
    await deleteHouseholdPhotos(db, householdId: profile.id);
    // And what was learned about them: every picture's name and hash, in
    // the clear (#406).
    await PhotoContentIndex.instance.clear();
    await db.deleteHouseholdData(profile.id);
    // The daily copies hold the same household (#140), and so does the
    // damaged database a restore from one of them set aside (#406).
    try {
      await DatabaseSnapshots(
        LocalDatabaseEncryption.instance.databaseFile(localDatabaseFilePrefix),
      ).clear();
    } on Object {
      // Not initialised in a test, or already gone.
    }
    await const SharedFolderStore().clearLocation();
    await const FolderKeyStore().clear(profile.id);
    await const FolderKeyStore().clearAllKeys();
    await SharedFolderSyncService.forgetPublishedSettings();
    await const NearbyEmergencyContactStore().clear();
    // What the household keeps beside the database: the crisis plan, the
    // meeting points, who is told it is alive, where it lives (#247).
    // Left behind, a household set up here afterwards found all of it.
    await forgetHouseholdSettings();
    await const PersonalDocumentStore().clear();
    // Which articles were read, in the browser engine's own files (#521).
    await ref.read(articleTracesProvider).clear();
    // Where shelters were looked for, to the square kilometre (#255).
    await const ShelterCache().clear();
    // The same goes for the last searches for help nearby (#336).
    await const EmergencyPointStore().clear();
    await const DefibrillatorStore().clear();
    // And for the weather outlook, which names the state (#484).
    await const WeatherOutlookStore().clear();
    await ref.read(backupStatusProvider.notifier).forget();
    await const LocalEncryptionReadinessStore().clear();
    // When somebody last went through the power banks, and what they knew
    // when last asked (#535).
    await ref.read(chargeCheckProvider.notifier).forget();
    await const KnowledgeCheckStore().forget();
    // A lock-screen card a share sheet was still holding (#293).
    await deleteLockScreenCardFiles();
    // And what else was handed on: backups, the meeting points as GPX or
    // KML, shopping lists (#325).
    await const ShareStaging().clear();
    try {
      final index = PersonalDocumentIndex();
      try {
        await index.clear();
      } finally {
        await index.close();
      }
    } on Object {
      // No index yet, or none in a test.
    }
    await ErrorLog.instance.clear();
    await HomeWidgetPublisher().clear();
    // Last before the shell goes, and not left to the schedulers: they
    // wait half a second, and the shell's end cancels them (#336). A
    // reminder naming something from this household would go on ringing
    // for a household that no longer exists, and a warning still on the
    // screen names where it lived (#535).
    try {
      await NotificationService.instance.cancelEverything();
    } on Object {
      // No plugin in a test, and nothing a failure here could undo.
    }
    // Nor may an alarm wake anybody for it (#528).
    try {
      await OutageAlarms.instance.removeAll();
    } on Object {
      // As above.
    }
    ref.invalidate(sharedFolderProvider);
    await ref.read(householdProfileProvider.notifier).clear();
    // Back to where a household is set up. The page this card is on lies
    // over it and stayed there as if nothing had happened (#535).
    if (context.mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    // Once more, now that nobody has a household to write for: what plans
    // the review had seen "never counted" above and begun to count again.
    await forgetHouseholdSettings();
    // The warnings only now that the region is gone (#535). Any earlier,
    // and a poll still out would store them again; one that ends after
    // this looks whether there is a region, and clears up behind itself.
    await forgetStoredWarnings(db);
    container.invalidate(warningPollStatusProvider);
    // It still names the copy that went with the household (#544).
    container.invalidate(dailyCopyProvider);
    // And the maps after the shell: nothing draws one any more, so nothing
    // writes there, and Windows does not refuse a file still open.
    await clearAllVectorTileDiskCaches();
    // Late, because a locked key ring asks somebody first.
    await _forgetMapKey();
    // Settings that were set aside as damaged hold the same profile and the
    // same plan (#496). After the last setting is gone.
    await forgetDamagedSettings();
    messenger?.showSnackBar(SnackBar(content: Text(l10n.resetDone)));
  }
}
