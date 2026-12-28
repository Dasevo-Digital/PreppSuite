import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/app_database_providers.dart';
import '../../../core/error_text.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../incoming_files/application/incoming_file.dart';
import '../application/backup_container.dart';
import '../application/backup_reminder.dart';
import '../application/backup_service.dart';
import '../application/daily_copy.dart';
import 'backup_check_flow.dart';
import 'backup_flow.dart';
import 'local_encryption_card.dart' show localEncryptionStatusProvider;
import 'passphrase_dialog.dart';
import '../../household/application/household_providers.dart';

class BackupCard extends ConsumerWidget {
  const BackupCard({
    super.key,
    required this.householdId,
    required this.l10n,
    this.incoming,
  });

  final String householdId;
  final AppLocalizations l10n;

  /// A backup another app handed over (#533). Offered above the rest, and
  /// restored like one that is picked: nothing happens before the button
  /// and the passphrase.
  final IncomingFile? incoming;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    child: Column(
      children: [
        if (incoming case final file?) ...[
          ListTile(
            leading: const Icon(Icons.restore),
            title: Text(l10n.incomingBackup(file.name)),
            subtitle: Text(l10n.incomingBackupHint),
          ),
          // Below and not at the end of the line: a backup's name is long.
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 16, bottom: 8),
              child: FilledButton(
                onPressed: () => _restore(context, ref, file: file),
                child: Text(l10n.incomingBackupRestore),
              ),
            ),
          ),
          const Divider(height: 1),
        ],
        _BackupStatusTile(l10n: l10n),
        ListTile(
          leading: const Icon(Icons.save_alt),
          title: Text(l10n.backupCreate),
          subtitle: Text(l10n.backupHint),
          onTap: () => _export(context, ref),
        ),
        ListTile(
          leading: const Icon(Icons.ios_share),
          title: Text(l10n.backupShare),
          subtitle: Text(l10n.backupShareHint),
          onTap: () => _share(context, ref),
        ),
        ListTile(
          leading: const Icon(Icons.restore),
          title: Text(l10n.backupRestore),
          onTap: () => _restore(context, ref),
        ),
        ListTile(
          leading: const Icon(Icons.fact_check_outlined),
          title: Text(l10n.settingsLocalEncryptionTestBackup),
          subtitle: Text(l10n.settingsLocalEncryptionTestBackupHint),
          onTap: () => _check(context, ref),
        ),
        _DailyCopyTile(l10n: l10n),
      ],
    ),
  );

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final passphrase = await _askPassphrase(context, confirm: true);
      if (passphrase == null || !context.mounted) return;
      final written = await writeBackupWithProgress(
        context,
        ref,
        householdId: householdId,
        passphrase: passphrase,
        target: () => backupTarget(dialogTitle: l10n.backupCreate),
      );
      if (written == null) return;
      final saved = await saveOrShareBackup(
        written.file,
        dialogTitle: l10n.backupCreate,
        subject: l10n.backupShareSubject,
      );
      if (!saved) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.backupNotSaved)));
        return;
      }
      await ref.read(backupStatusProvider.notifier).markBackedUp();
      messenger.showSnackBar(
        SnackBar(content: Text(_created(written.unreadable))),
      );
    } catch (error) {
      _reportFailure(messenger, error);
    }
  }

  /// Hands the backup to whatever the system offers.
  ///
  /// The saving road above goes through the file picker, and on Android
  /// that road does not reach OneDrive or Google Drive: neither
  /// registers a document tree, so neither appears. Both are perfectly
  /// ordinary *share* targets, and so is every messenger and mail app —
  /// which makes this the difference between a cloud being a usable
  /// transport for a household backup and not being one at all.
  ///
  /// What leaves the device is the same encrypted file `_export` writes.
  /// Sending it through somebody else's server is not a leak of the
  /// household; without the passphrase it is noise.
  Future<void> _share(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    File? file;
    try {
      final passphrase = await _askPassphrase(context, confirm: true);
      if (passphrase == null || !context.mounted) return;
      // The app's own temporary directory, not the documents folder: this
      // copy exists for the seconds it takes another app to pick it up.
      final written = await writeBackupWithProgress(
        context,
        ref,
        householdId: householdId,
        passphrase: passphrase,
        target: sharedBackupTarget,
      );
      if (written == null) return;
      file = written.file;
      if (!await shareBackup(file, subject: l10n.backupShareSubject)) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.backupNotSaved)));
        return;
      }
      await ref.read(backupStatusProvider.notifier).markBackedUp();
      if (written.unreadable.isNotEmpty) {
        messenger.showSnackBar(
          SnackBar(content: Text(_created(written.unreadable))),
        );
      }
    } catch (error) {
      _reportFailure(messenger, error);
    }
  }

  Future<void> _restore(
    BuildContext context,
    WidgetRef ref, {
    IncomingFile? file,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    PickedBackup? picked;
    try {
      try {
        picked = file == null
            ? await pickBackup(dialogTitle: l10n.backupRestore)
            : await openBackup(file.location);
      } on BackupFormatException {
        messenger.showSnackBar(SnackBar(content: Text(l10n.backupInvalid)));
        return;
      }
      if (picked == null || !context.mounted) return;
      final passphrase = await _askPassphrase(context);
      if (passphrase == null || !context.mounted) return;

      final service = BackupService(ref.read(appDatabaseProvider));
      final backup = picked.file;
      final opened = await runWithBackupProgress(
        context,
        title: l10n.backupProgressPreparing,
        job: (progress) => service.open(
          backup,
          passphrase,
          householdId: householdId,
          cancellation: progress.cancellation,
        ),
      );
      if (opened == null) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.backupInvalid)));
        return;
      }
      final count = await service.restoreOpened(
        opened,
        saveProfile: ref.read(householdProfileProvider.notifier).adopt,
      );
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupRestored(count))),
      );
      if (!context.mounted) return;

      final files = await restoreBackupFilesWithProgress(
        context,
        ref,
        opened: opened,
      );
      final said = describeFilesRestored(l10n, files);
      if (said != null) {
        messenger.showSnackBar(SnackBar(content: Text(said)));
      }
    } catch (error) {
      _reportFailure(messenger, error);
    } finally {
      await picked?.source.close();
    }
  }

  /// Here as well as beside the encryption (#543): there it is a step on the
  /// way to something else, and gone from sight once that is done.
  Future<void> _check(BuildContext context, WidgetRef ref) async {
    final counts = await checkBackupWithProgress(
      context,
      ref,
      householdId: householdId,
    );
    if (counts && context.mounted) {
      ref.invalidate(localEncryptionStatusProvider);
    }
  }

  String _created(List<String> unreadable) => unreadable.isEmpty
      ? l10n.backupCreated
      : '${l10n.backupCreated} '
            '${l10n.backupFilesUnreadable(unreadable.join(', '))}';

  /// The reason, not just the fact. This is somebody's whole household
  /// failing to leave the device or failing to come back, and "could not
  /// be processed" alone gives them nothing to act on — a full disk and
  /// a refused folder need different answers. A wrong passphrase does not
  /// land here; `open` reports that as `backupInvalid` instead.
  void _reportFailure(ScaffoldMessengerState messenger, Object error) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          isBackupCancelled(error)
              ? l10n.backupCancelled
              : '${l10n.backupFailed} ${describeError(l10n, error)}',
        ),
      ),
    );
  }

  Future<String?> _askPassphrase(
    BuildContext context, {
    bool confirm = false,
  }) {
    return showDialog<String>(
      context: context,
      builder: (dialogContext) =>
          PassphraseDialog(l10n: l10n, confirm: confirm),
    );
  }
}

/// When this device last made a backup, and how often to be reminded
/// (#122). The date is the point: a backup is only as good as it is
/// recent, and nothing on the card used to say how recent it was.
class _BackupStatusTile extends ConsumerWidget {
  const _BackupStatusTile({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(backupStatusProvider);
    final days = ref.watch(backupReminderDaysProvider);
    final theme = Theme.of(context);
    final last = status.lastBackup?.toLocal();
    final current = status.isCurrent();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                current ? Icons.check_circle_outline : Icons.history,
                color: current
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  last == null
                      ? l10n.backupLastNever
                      : l10n.backupLastAt(
                          DateFormat.yMMMd(l10n.localeName).format(last),
                          backupAge(l10n, status.daysSince() ?? 0),
                        ),
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(l10n.backupReminderLabel, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final interval in selectableBackupReminderDays)
                ChoiceChip(
                  label: Text(
                    interval == 0
                        ? l10n.settingsChargeReminderOff
                        : l10n.chargeReminderInterval(interval),
                  ),
                  selected: days == interval,
                  onSelected: (_) => ref
                      .read(backupReminderDaysProvider.notifier)
                      .setDays(interval),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// When the app last copied the database on its own (#544), and that such a
/// copy is no backup: it lies on the same device.
///
/// Says nothing where nothing is known, which is before the folder was
/// looked into and, on a new household, before the first copy.
class _DailyCopyTile extends ConsumerWidget {
  const _DailyCopyTile({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(dailyCopyProvider);
    final newest = status.newest?.toLocal();
    final stopped = status.stopped();
    if (!status.looked || (newest == null && !stopped)) {
      return const SizedBox.shrink();
    }
    final error = status.error;
    return Column(
      children: [
        const Divider(height: 1),
        ListTile(
          leading: stopped
              ? Icon(
                  Icons.warning_amber_outlined,
                  color: Theme.of(context).colorScheme.error,
                )
              : const Icon(Icons.history),
          title: Text(
            newest == null
                ? l10n.dailyCopyNone
                : l10n.dailyCopyLastAt(
                    DateFormat.yMMMd(l10n.localeName).format(newest),
                    backupAge(l10n, status.daysSince() ?? 0),
                  ),
          ),
          subtitle: Text(
            stopped && error != null
                ? l10n.dailyCopyStopped(describeError(l10n, error))
                : l10n.dailyCopyHint,
          ),
        ),
      ],
    );
  }
}

/// "heute", "gestern", "vor 47 Tagen" -- the readiness overview's words.
String backupAge(AppLocalizations l10n, int days) => switch (days) {
  <= 0 => l10n.backupAgeToday,
  1 => l10n.backupAgeYesterday,
  _ => l10n.readinessDaysAgo(days),
};
