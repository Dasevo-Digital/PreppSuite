import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../settings/presentation/backup_flow.dart'
    show isBackupCancelled, runWithBackupProgress;
import '../application/incoming_file.dart';
import '../application/incoming_file_store.dart';

/// [keepIncomingFile], behind a dialog that can cancel it where the file
/// may have to be copied. Null when it was cancelled.
///
/// Only Android copies a file that way; everywhere else the file stays
/// where it is or is moved, and there is nothing to wait for.
Future<KeptIncomingFile?> keepWithProgress(
  BuildContext context,
  IncomingFile file,
) async {
  if (!file.location.startsWith('content://')) {
    return keepIncomingFile(file, name: file.name);
  }
  try {
    return await runWithBackupProgress(
      context,
      title: AppLocalizations.of(context)!.incomingFileCopying,
      job: (progress) => keepIncomingFile(
        file,
        name: file.name,
        cancellation: progress.cancellation,
      ),
    );
  } on Object catch (error) {
    if (isBackupCancelled(error)) return null;
    rethrow;
  }
}
