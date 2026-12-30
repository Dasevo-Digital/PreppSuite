import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/app_database_providers.dart';
import '../../../core/error_text.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/backup_container.dart';
import '../application/backup_files.dart';
import '../application/backup_service.dart';
import '../application/local_encryption_readiness_store.dart';
import 'backup_flow.dart';
import 'passphrase_dialog.dart';

/// Lets the person pick a backup, reads it to its end and says what is still
/// in it (#543). Nothing on this device changes.
///
/// Answers whether the backup now counts as the one that was read back:
/// everything in it whole, and written within the last day. What counts is
/// the age of the backup, not the moment of the check (#406): one from last
/// year read back today holds last year's household. [forEncryption] says so
/// to somebody who is testing it for that.
Future<bool> checkBackupWithProgress(
  BuildContext context,
  WidgetRef ref, {
  required String householdId,
  bool forEncryption = false,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  void say(String text) =>
      messenger.showSnackBar(SnackBar(content: Text(text)));

  PickedBackup? picked;
  try {
    try {
      picked = await pickBackup(
        dialogTitle: l10n.settingsLocalEncryptionTestBackup,
      );
    } on BackupFormatException {
      say(l10n.settingsLocalEncryptionBackupUnreadable);
      return false;
    }
    if (picked == null || !context.mounted) return false;
    final passphrase = await showDialog<String>(
      context: context,
      builder: (_) => PassphraseDialog(l10n: l10n, confirm: false),
    );
    if (passphrase == null || !context.mounted) return false;

    final service = BackupService(ref.read(appDatabaseProvider));
    final file = picked.file;
    final check = await runWithBackupProgress(
      context,
      title: l10n.backupProgressChecking,
      job: (progress) async {
        final opened = await service.open(
          file,
          passphrase,
          householdId: householdId,
          cancellation: progress.cancellation,
        );
        if (opened == null) return null;
        int? total = 0;
        for (final entry in opened.files) {
          final size = entry.size;
          total = size == null || total == null ? null : total + size;
        }
        progress.start(total);
        return service.check(
          opened,
          cancellation: progress.cancellation,
          onFile: (entry) => progress.label.value = entry.label,
          onBytes: progress.add,
        );
      },
    );
    if (check == null) {
      say(l10n.settingsLocalEncryptionBackupUnreadable);
      return false;
    }

    final counts =
        check.isSound &&
        await const LocalEncryptionReadinessStore().recordIfRecent(
          check.writtenAt,
        );
    if (context.mounted) {
      // A dialog and not a line that goes by itself: a large backup takes
      // minutes, and whoever comes back to the device wants to know.
      await showDialog<void>(
        context: context,
        builder: (_) => BackupCheckDialog(
          check: check,
          tooOld: forEncryption && check.isSound && !counts,
        ),
      );
    }
    return counts;
  } catch (error) {
    say(
      isBackupCancelled(error)
          ? l10n.backupCheckCancelled
          : describeError(l10n, error),
    );
    return false;
  } finally {
    await picked?.source.close();
  }
}

/// What a check found: that everything is there, or what is not.
@visibleForTesting
class BackupCheckDialog extends StatelessWidget {
  const BackupCheckDialog({
    super.key,
    required this.check,
    this.tooOld = false,
  });

  final BackupCheck check;

  /// Whole, and still not one to encrypt the device on.
  final bool tooOld;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final sound = check.isSound;
    final date = DateFormat.yMMMd(
      l10n.localeName,
    ).add_Hm().format(check.writtenAt.toLocal());
    final files = check.files;
    final lines = [
      l10n.backupCheckRead(date, check.rows, files.readable),
      if (files.brokenOff) l10n.backupCheckBrokenOff,
      if (files.damaged.isNotEmpty)
        l10n.backupCheckDamagedFiles(backupFileNames(l10n, files.damaged)),
      // Where a file is missing for it, that is said already.
      if (files.unlisted && files.damaged.isEmpty && !check.fileListUnreadable)
        l10n.backupCheckUnlisted,
      if (check.fileListUnreadable) l10n.backupFileListUnreadable,
      if (check.planUnreadable) l10n.backupCheckPlanUnreadable,
      if (check.settingsUnreadable) l10n.backupCheckSettingsUnreadable,
      if (files.missing.isNotEmpty)
        l10n.backupFilesUnreadable(backupFileNames(l10n, files.missing)),
      if (!sound) l10n.backupCheckAdvice,
      if (tooOld) l10n.settingsLocalEncryptionBackupTooOld(date),
    ];
    return AlertDialog(
      icon: Icon(
        sound ? Icons.check_circle_outline : Icons.error_outline,
        color: sound ? colors.primary : colors.error,
      ),
      title: Text(
        sound ? l10n.backupCheckSoundTitle : l10n.backupCheckDamagedTitle,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [for (final line in lines) Text(line)],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    );
  }
}

/// The names of [entries] in one line. Photos as a number, since theirs are
/// not names anybody has seen, and no more than a handful of the others.
@visibleForTesting
String backupFileNames(
  AppLocalizations l10n,
  List<BackupFileEntry> entries, {
  int most = 8,
}) {
  final photos = entries.where((e) => e.kind == BackupFileKind.photo).length;
  final named = [
    for (final entry in entries)
      if (entry.kind != BackupFileKind.photo) entry.label,
  ];
  return [
    if (photos > 0) l10n.backupContentsPhotos(photos),
    ...named.take(most),
    if (named.length > most) l10n.backupCheckMore(named.length - most),
  ].join(', ');
}
