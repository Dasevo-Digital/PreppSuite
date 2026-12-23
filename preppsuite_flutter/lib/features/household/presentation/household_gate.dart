import 'dart:async' show unawaited;
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_database_providers.dart';
import '../../../core/database_snapshots.dart';
import '../../../core/local_database_encryption.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../checklists/application/checklist_seeder.dart';
import '../../home/presentation/home_shell.dart';
import '../../inventory/application/inventory_photo_service.dart';
import '../../sharing/application/sharing_providers.dart';
import '../application/household_providers.dart';
import 'setup_choice_screen.dart';
import '../../../core/error_log.dart';
import '../../../core/error_text.dart';
import '../../../core/emergency_access.dart';
import '../../settings/presentation/error_log_card.dart';
import 'snapshot_restore_offer.dart';

/// Shows first-run setup until a profile exists, then the app.
///
/// What used to be two gates — sign in, then pick a household — is one,
/// because there is nothing to sign in to.
///
/// Also the place the shared-folder sync is started from. It has to be
/// somewhere that runs on every launch: the provider does nothing until
/// something reads it, and a sync that only happens while the settings
/// screen is open is not a sync.
class HouseholdGate extends ConsumerStatefulWidget {
  const HouseholdGate({super.key});

  @override
  ConsumerState<HouseholdGate> createState() => _HouseholdGateState();
}

class _HouseholdGateState extends ConsumerState<HouseholdGate> {
  late final AppLifecycleListener _lifecycle;

  /// The household whose built-in checklists have already been written on
  /// this run. See [_seedChecklists].
  String? _seededFor;

  /// The last load failure written to the error log, so a rebuild does
  /// not write the same one twice.
  Object? _logged;

  @override
  void initState() {
    super.initState();

    // Read rather than watch: this only has to bring the controller to
    // life — which starts its timer and its first run — without rebuilding
    // the whole app every time a sync begins or ends.
    ref.read(sharedFolderProvider);

    // Coming back to the app is the moment someone actually wants to see
    // what the others changed, and on mobile it is also when the periodic
    // timer has been frozen for however long the app was away.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(sharedFolderProvider.notifier).syncNow(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Whether this run has removed the pictures only deleted rows name.
  bool _photosSwept = false;

  /// Removes the pictures only deleted rows still name, once per start
  /// and once the household has loaded (#341). It takes its turn with the
  /// folder's picture work and any handover (`PhotoFileWork`).
  void _removePhotosOfDeletedRows() {
    if (_photosSwept) return;
    _photosSwept = true;
    final db = ref.read(appDatabaseProvider);
    unawaited(
      deletePhotosOfDeletedRows(db).then<void>(
        (_) {},
        onError: (Object error, StackTrace stack) {
          // Tried again at the next start; nothing waits for it.
          developer.log(
            'pictures of deleted rows could not be removed',
            name: 'preppsuite.household',
            error: error,
            stackTrace: stack,
          );
        },
      ),
    );
  }

  /// Writes the built-in checklists, once per household per launch.
  ///
  /// Still not behind a stored "has this been seeded" flag: such a flag
  /// goes stale the moment the shipped set grows, and the seeder is
  /// deliberately idempotent so that running it again is free of
  /// consequence. What it is not is free of cost -- it reads all eighteen
  /// templates -- and this used to sit unguarded in `build`, so it ran
  /// again on every rebuild of this widget rather than once at start.
  ///
  /// Fire-and-forget on purpose: nothing on screen waits for it. The
  /// checklists arrive through a stream, so the tab fills in when the
  /// write lands.
  ///
  /// Through [HouseholdProfileController.forHousehold], though (#397): on
  /// first setup the profile this sees is the one the form has just made,
  /// and joining a folder moves it a moment later. Run beside that move,
  /// the lists written after the re-stamp stayed under the old id.
  void _seedChecklists(String householdId) {
    if (_seededFor == householdId) return;
    _seededFor = householdId;
    final db = ref.read(appDatabaseProvider);
    unawaited(
      ref
          .read(householdProfileProvider.notifier)
          .forHousehold(
            householdId,
            () => ChecklistSeeder(db).seed(householdId),
          ),
    );
  }

  /// Lets go of a database that did not open and opens it anew (#316).
  /// Closed first and awaited, as for a restore: the next connection must
  /// not meet the old one still holding the file.
  Future<void> _reopenDatabase() async {
    try {
      await ref.read(appDatabaseProvider).close();
    } on Object {
      // A connection that never opened has nothing to let go of.
    }
    try {
      // A restore that failed and could not put the damaged database back
      // either (#497). Until it is, nothing is opened in its place.
      final encryption = LocalDatabaseEncryption.instance;
      putBackDamagedDatabase(encryption.databaseFile(localDatabaseFilePrefix));
    } on Object {
      // Not initialised in a test.
    }
    if (mounted) ref.invalidate(appDatabaseProvider);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(householdProfileProvider);
    // A household that does not load said only "an unexpected error" on
    // a phone after the update to 2.6.3 (#210), and the why went nowhere:
    // the provider caught it, and the error log, which would have had it,
    // sits behind the settings this screen stands in front of. So the
    // failure is written there, and the log is offered right here.
    if (profile case AsyncError(:final error, :final stackTrace)
        when !identical(error, _logged)) {
      _logged = error;
      ErrorLog.instance.record(error, stackTrace, context: 'Haushalt laden');
    }

    return profile.when(
      loading: () => const LoadingWithEmergencyAccess(),
      error: (error, stackTrace) => _failed(
        context,
        error,
        onRetry: () => ref.invalidate(householdProfileProvider),
      ),
      data: (profile) {
        // The profile is in the preferences; the household itself is in
        // the database, and a damaged one has to stop here, where the
        // day's copy is offered, not in every tab on its own (#316).
        // The tabs would wait for the same connection anyway.
        //
        // Before the setup too (#480): what took the profile can have taken
        // the database as well, and a household set up over it would have
        // another id than the copy that is then put back.
        final opens = ref.watch(appDatabaseOpensProvider);
        if (opens.hasError) {
          final error = opens.error!;
          if (!identical(error, _logged)) {
            _logged = error;
            ErrorLog.instance.record(
              error,
              opens.stackTrace,
              context: 'Haushalt laden',
            );
          }
          return _failed(context, error, onRetry: _reopenDatabase);
        }
        if (!opens.hasValue) return const LoadingWithEmergencyAccess();

        if (profile == null) return const SetupChoiceScreen();

        _seedChecklists(profile.id);
        _removePhotosOfDeletedRows();

        return HomeShell(profile: profile);
      },
    );
  }

  /// The screen of a household that does not load.
  ///
  /// A database that does not open used to leave only this sentence, and
  /// with it no way to 112 or to first aid -- neither of which needs the
  /// database (#136).
  Widget _failed(
    BuildContext context,
    Object error, {
    required VoidCallback onRetry,
  }) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      // Scrolls: with the log below it no longer fits a small phone, nor
      // any phone at a large text size.
      body: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    l10n.householdLoadFailedTitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(describeError(l10n, error), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: onRetry,
                    child: Text(l10n.householdLoadRetry),
                  ),
                  // The day's automatic copy, if one opens cleanly and the
                  // database itself does not (#140, #316).
                  const SnapshotRestoreOffer(),
                  const SizedBox(height: 24),
                  const EmergencyAccessButton(),
                  const SizedBox(height: 16),
                  // What actually failed, for whoever has to find out:
                  // the sentence above is kept plain on purpose.
                  const ErrorLogCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
