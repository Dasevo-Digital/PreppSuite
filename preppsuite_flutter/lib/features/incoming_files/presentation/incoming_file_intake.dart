import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_text.dart';
import '../../../core/feel.dart';
import '../../../core/protected_navigation.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../model/household_profile.dart';
import '../../downloads/application/byte_size.dart';
import '../../home/application/shell_layout.dart';
import '../../inventory/presentation/inventory_csv_import_screen.dart';
import '../../knowledge/application/knowledge_providers.dart';
import '../../knowledge/presentation/personal_documents_screen.dart';
import '../../maps/application/offline_map_providers.dart';
import '../../maps/application/personal_place.dart';
import '../../maps/presentation/personal_places_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../application/incoming_file.dart';
import '../application/incoming_file_store.dart';
import '../application/incoming_files.dart';
import 'keep_with_progress.dart';

/// A page with an import on it, until it is closed.
typedef _OpenImport = ({Future<void> closed});

/// Asks about each file handed to the app and takes it to the import it
/// belongs to (#533). Draws nothing.
///
/// The one door for files from outside, whichever way they come: "open
/// with", the share sheet, a drag into the window. In the shell, so that
/// there is a household to import into, and idle while a gate stands in
/// front of it: a locked app says nothing, not even a file's name, and the
/// file waits. Nothing is taken in without the question being answered,
/// and a backup is never restored from here, only shown to the card that
/// restores one.
class IncomingFileIntake extends ConsumerStatefulWidget {
  const IncomingFileIntake({
    super.key,
    required this.profile,
    required this.onNavigate,
    required this.screenFor,
    this.files,
    this.check = checkIncomingFile,
  });

  final HouseholdProfile profile;

  /// Switches the shell to a tab, when nothing is open above it.
  final void Function(ShellDestination destination) onNavigate;

  /// The tab's screen on its own, for when a page is open above the shell;
  /// see `NotificationTaps`.
  final Widget Function(ShellDestination destination) screenFor;

  /// Injectable for tests; the app's own by default.
  final IncomingFiles? files;
  final Future<IncomingFileCheck> Function(IncomingFile file) check;

  @override
  ConsumerState<IncomingFileIntake> createState() => _IncomingFileIntakeState();
}

class _IncomingFileIntakeState extends ConsumerState<IncomingFileIntake> {
  late final IncomingFiles _files = widget.files ?? IncomingFiles.instance;
  bool _open = false;
  bool _working = false;

  /// Completes when another file comes.
  Completer<void> _arrival = Completer<void>();

  @override
  void initState() {
    super.initState();
    _files
      ..addListener(_arrived)
      ..listen();
  }

  void _arrived() {
    _arrival.complete();
    _arrival = Completer<void>();
    unawaited(_work());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _open = ProtectedSurface.isOpen(context);
    // After this frame: a dialog cannot be opened while one is built.
    WidgetsBinding.instance.addPostFrameCallback((_) => _work());
  }

  @override
  void dispose() {
    _files.removeListener(_arrived);
    super.dispose();
  }

  bool get _ready => mounted && _open;

  /// One file after another: the next question comes once the import the
  /// last one led to is closed. Or when another file comes meanwhile:
  /// somebody has just opened that one and looks at the app for an answer.
  Future<void> _work() async {
    if (_working || !_ready) return;
    _working = true;
    try {
      final navigator = Navigator.of(context);
      while (_ready && !_files.isEmpty) {
        // Above a dialog there may be a passphrase being typed, or a
        // backup running whose end closes whatever is on top.
        if (_dialogOpen(navigator)) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          continue;
        }
        final file = _files.take();
        _OpenImport? import;
        try {
          import = await _handle(file);
        } on Object catch (error) {
          if (mounted) {
            _say(describeError(AppLocalizations.of(context)!, error));
          }
        }
        if (import == null) {
          await releaseIncomingFile(file);
        } else {
          await Future.any([
            import.closed.whenComplete(() => releaseIncomingFile(file)),
            _arrival.future,
          ]);
        }
      }
    } finally {
      _working = false;
    }
  }

  static bool _dialogOpen(NavigatorState navigator) {
    Route<Object?>? top;
    navigator.popUntil((route) {
      top = route;
      return true;
    });
    return top is PopupRoute;
  }

  /// Answers the import [incoming] led to, when that is a page still open.
  Future<_OpenImport?> _handle(IncomingFile incoming) async {
    final check = await widget.check(incoming);
    if (!mounted) return null;
    final l10n = AppLocalizations.of(context)!;
    final kind = check.kind;
    if (kind == null) {
      await _refuse(l10n, check);
      return null;
    }

    final file = IncomingFile(
      location: incoming.location,
      name: check.name,
      isCopy: incoming.isCopy,
    );
    if (!await _confirm(l10n, kind, file.name) || !mounted) return null;

    final navigator = Navigator.of(context);
    Future<T?> open<T>(Widget page) =>
        navigator.push<T>(MaterialPageRoute<T>(builder: (_) => page));
    switch (kind) {
      case IncomingFileKind.places:
        final places = await const PersonalPlaceStore().load();
        if (!mounted) return null;
        return (
          closed: open<void>(
            PersonalPlacesScreen(places: places, incoming: file),
          ),
        );
      case IncomingFileKind.inventory:
        final page = open<int>(
          InventoryCsvImportScreen(
            householdId: widget.profile.id,
            incoming: file,
          ),
        );
        return (
          closed: page.then((imported) {
            if (imported != null && mounted) {
              _say(l10n.csvImportSuccessMessage(imported));
            }
          }),
        );
      case IncomingFileKind.document:
        return (closed: open<void>(PersonalDocumentsScreen(incoming: file)));
      case IncomingFileKind.backup:
        return (
          closed: SettingsScreen.openDataCategory(
            context,
            widget.profile,
            backup: file,
          ),
        );
      case IncomingFileKind.archive:
        await _useKept(
          file,
          (location) async => switch (await ref
              .read(knowledgeProvider.notifier)
              .useArchive(location: location, label: file.name)) {
            null => null,
            KnowledgeProblem.away => l10n.storageAway,
            KnowledgeProblem.unreadable => l10n.knowledgeErrorUnreadable,
          },
          done: l10n.incomingArchiveDone(file.name),
          show: ShellDestination.knowledge,
        );
      case IncomingFileKind.map:
        await _useKept(
          file,
          (location) async => switch (await ref
              .read(offlineMapProvider.notifier)
              .useArchive(location: location, label: file.name)) {
            null => null,
            final problem => offlineMapProblemText(l10n, problem),
          },
          done: l10n.incomingMapDone(file.name),
          show: ShellDestination.map,
        );
    }
    return null;
  }

  /// Keeps [file] and has [use] take it into use; [use] answers why not,
  /// when it does not.
  Future<void> _useKept(
    IncomingFile file,
    Future<String?> Function(String location) use, {
    required String done,
    required ShellDestination show,
  }) async {
    final kept = await keepWithProgress(context, file);
    if (kept == null || !mounted) return;
    String? problem;
    try {
      problem = await use(kept.location);
    } on Object {
      await discardKeptFile(kept);
      rethrow;
    }
    if (problem != null) {
      await discardKeptFile(kept);
      Feel.failed();
      if (mounted) _say(problem);
      return;
    }
    if (!mounted) return;
    _say(done);
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => widget.screenFor(show)),
        ),
      );
    } else {
      widget.onNavigate(show);
    }
  }

  Future<bool> _confirm(
    AppLocalizations l10n,
    IncomingFileKind kind,
    String name,
  ) async {
    final map = kind == IncomingFileKind.map
        ? (await ref.read(offlineMapProvider.future)).label
        : null;
    if (!mounted) return false;
    final more = _files.length;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.incomingFileTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(switch (kind) {
                IncomingFileKind.places => l10n.incomingFilePlaces(name),
                IncomingFileKind.inventory => l10n.incomingFileInventory(name),
                IncomingFileKind.document => l10n.incomingFileDocument(name),
                IncomingFileKind.archive => l10n.incomingFileArchive(name),
                IncomingFileKind.map => l10n.incomingFileMap(name),
                IncomingFileKind.backup => l10n.incomingFileBackup(name),
              }),
              if (map != null) ...[
                const SizedBox(height: 8),
                Text(l10n.incomingFileMapReplaces(map)),
              ],
              if (more > 0) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.incomingFileMore(more),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(switch (kind) {
              IncomingFileKind.places ||
              IncomingFileKind.inventory => l10n.incomingFileImport,
              IncomingFileKind.document ||
              IncomingFileKind.archive => l10n.incomingFileAdd,
              IncomingFileKind.map => l10n.incomingFileUse,
              IncomingFileKind.backup => l10n.incomingFileContinue,
            }),
          ),
        ],
      ),
    );
    return accepted ?? false;
  }

  Future<void> _refuse(AppLocalizations l10n, IncomingFileCheck check) {
    final name = check.name;
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.incomingFileRefusedTitle),
        content: SingleChildScrollView(
          child: Text(switch (check.refusal!) {
            IncomingFileRefusal.unknown => l10n.incomingFileUnknown(name),
            IncomingFileRefusal.damaged => l10n.incomingFileDamaged(name),
            IncomingFileRefusal.unreadable => l10n.incomingFileUnreadable(name),
            IncomingFileRefusal.tooLarge => l10n.incomingFileTooLarge(
              name,
              formatByteSize(check.maxBytes!),
            ),
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).okButtonLabel),
          ),
        ],
      ),
    );
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
