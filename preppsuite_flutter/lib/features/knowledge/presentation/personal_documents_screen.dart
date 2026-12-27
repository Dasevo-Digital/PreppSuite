import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/error_log.dart';
import '../../../core/error_text.dart';
import '../../../core/feel.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../downloads/application/byte_size.dart';
import '../../downloads/application/kept_files.dart';
import '../../incoming_files/application/incoming_file.dart';
import '../../incoming_files/presentation/keep_with_progress.dart';
import '../../maps/application/map_archive_access.dart' show pickMapArchive;
import '../../../core/platform_storage.dart';
import '../application/document_folder_import.dart';
import '../application/document_text_recognition.dart';
import '../application/text_recognition.dart';
import '../application/download_suggestions.dart';
import '../application/personal_document_index.dart';
import '../application/document_fingerprint.dart';
import '../application/personal_document_store.dart';
import '../application/document_deadline.dart';
import 'document_deadline_dialog.dart';
import 'personal_document_reader_screen.dart';

class PersonalDocumentsScreen extends StatefulWidget {
  const PersonalDocumentsScreen({
    super.key,
    this.downloadsDirectory,
    this.textRecognizer,
    this.pageSource,
    this.pickFile,
    this.pickFolder,
    this.incoming,
  });

  /// Where to look for documents to suggest (#33); the system's Downloads
  /// folder unless a test says otherwise.
  final Future<Directory?> Function()? downloadsDirectory;

  /// What reads a scanned page (#66); the system's engine unless a test
  /// hands in another.
  final TextRecognizer? textRecognizer;

  /// What draws a document's pages for that; PDFium unless a test says.
  final Future<PageSource> Function(PersonalDocument document)? pageSource;

  /// What asks for a file: one to add, or one once more where the app
  /// lost its way to it (#66); the system's panel unless a test says.
  final Future<PickedStorage?> Function()? pickFile;

  /// What asks for a folder to take in; the system's panel unless a test
  /// says.
  final Future<PickedStorage?> Function()? pickFolder;

  /// A document another app handed over, taken in as the screen opens
  /// (#533).
  final IncomingFile? incoming;

  @override
  State<PersonalDocumentsScreen> createState() =>
      _PersonalDocumentsScreenState();
}

class _PersonalDocumentsScreenState extends State<PersonalDocumentsScreen>
    with WidgetsBindingObserver {
  static const _store = PersonalDocumentStore();
  late Future<List<PersonalDocument>> _documents = _store.load();

  /// Documents whose file no longer matches the one their index was
  /// built from (#77). Found after the list is shown, not before it: a
  /// library of large files should not wait on its own check to appear.
  Set<String> _changed = const {};
  bool _deadlinesOnly = false;
  Timer? _dayTimer;
  StreamSubscription<int>? _updates;

  void _watchDay() {
    _dayTimer?.cancel();
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _dayTimer = Timer(next.difference(now) + const Duration(seconds: 1), () {
      if (mounted) setState(() {});
      _watchDay();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {
        _documents = _store.load();
      });
      _watchDay();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dayTimer?.cancel();
    unawaited(_updates?.cancel());
    super.dispose();
  }

  Future<void> _editDeadline(PersonalDocument document) async {
    final draft = await showDialog<DocumentDeadlineDraft>(
      context: context,
      builder: (_) => DocumentDeadlineDialog(document: document),
    );
    if (draft == null || !mounted) return;
    try {
      final updated = await _store.updateDeadline(
        document.id,
        validUntil: draft.validUntil,
        remindOn: draft.remindOn,
        reviewedOn: draft.reviewedOn,
        originalLocation: draft.originalLocation,
      );
      if (mounted) {
        setState(() {
          _documents = Future.value(updated);
        });
      }
    } on Object {
      if (mounted) {
        _say(AppLocalizations.of(context)!.documentDeadlineSaveFailed);
      }
    }
  }

  Widget _deadline(PersonalDocument document) {
    final l = AppLocalizations.of(context)!;
    final date = DateFormat.yMMMd(l.localeName);
    final status = documentDeadlineStatus(document, now: DateTime.now());
    final text = switch (status) {
      DocumentDeadlineStatus.expired => l.documentExpired(
        date.format(document.validUntil!),
      ),
      DocumentDeadlineStatus.expiresToday => l.documentExpiresToday,
      DocumentDeadlineStatus.reminderDue => l.documentReminderDue,
      DocumentDeadlineStatus.current =>
        document.validUntil == null
            ? null
            : l.documentValidUntilValue(date.format(document.validUntil!)),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (text != null)
          Text(
            text,
            style: TextStyle(
              color: status == DocumentDeadlineStatus.current
                  ? null
                  : Theme.of(context).colorScheme.error,
            ),
          ),
        if (document.remindOn != null)
          Text(l.documentRemindOnValue(date.format(document.remindOn!))),
        if (document.reviewedOn != null)
          Text(l.documentReviewedOnValue(date.format(document.reviewedOn!))),
        if (document.originalLocation.isNotEmpty)
          Text(l.documentOriginalLocationValue(document.originalLocation)),
      ],
    );
  }

  /// The scanned document being read, and how far it has got (#66).
  ({String id, int done, int total})? _recognizing;
  var _recognitionCancelled = false;

  TextRecognizer get _recognizer =>
      widget.textRecognizer ??
      (Platform.isLinux
          ? const TesseractRecognizer()
          : const PlatformTextRecognizer());

  /// Reads a scanned PDF by recognising its pages, after saying what that
  /// means: it takes a while, it stays on the device, and what it reads
  /// can have gaps nothing reports (`docs/texterkennung-messung.md`).
  Future<void> _recognize(
    PersonalDocument document, {
    bool confirmed = false,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final support = await _recognizer.support();
    if (!mounted) return;
    if (support != TextRecognitionSupport.available) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.knowledgeRecognizeTitle),
          content: Text(switch (support) {
            TextRecognitionSupport.needsLanguagePack =>
              l10n.knowledgeRecognizeNeedsLanguagePack,
            TextRecognitionSupport.needsTesseract =>
              l10n.knowledgeRecognizeNeedsTesseract,
            _ => l10n.knowledgeRecognizeUnsupported,
          }),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        ),
      );
      return;
    }
    final go =
        confirmed ||
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(l10n.knowledgeRecognizeTitle),
                content: Text(l10n.knowledgeRecognizeBody),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(
                      MaterialLocalizations.of(context).cancelButtonLabel,
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(l10n.knowledgeRecognizeAction),
                  ),
                ],
              ),
            ) ==
            true;
    if (!go || !mounted) return;

    _recognitionCancelled = false;
    setState(() => _recognizing = (id: document.id, done: 0, total: 0));
    // A page takes about a second on a phone, and Android stops the work
    // when the screen goes dark -- the measurement's run stood still at
    // page seventeen. So the screen stays on while this runs.
    await WakelockPlus.enable().catchError((Object _) {});
    PageSource? source;
    var unreachable = false;
    try {
      // Asked for by hand, like the reader (#523).
      await connectStorage(document.location);
      final fingerprint = await documentFingerprint(document.location);
      source = await (widget.pageSource ?? PdfPageSource.open)(document);
      final text = await recognizeDocument(
        source: source,
        recognizer: _recognizer,
        onProgress: (done, total) {
          if (mounted) {
            setState(
              () => _recognizing = (id: document.id, done: done, total: total),
            );
          }
        },
        isCancelled: () => _recognitionCancelled || !mounted,
      );
      final result = await PersonalDocumentIndexer().indexRecognized(
        document,
        text,
      );
      final updated = await _store.updateIndex(
        document.id,
        status: result.status.name,
        characters: result.characters,
        fingerprint: fingerprint,
        recognized: result.status == PersonalDocumentIndexStatus.ready,
      );
      if (!mounted) return;
      setState(() {
        _documents = Future.value(updated);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.status == PersonalDocumentIndexStatus.ready
                ? l10n.knowledgeRecognizeDone(result.characters)
                : l10n.knowledgeRecognizeNothing,
          ),
        ),
      );
    } on PersonalDocumentCancelled {
      // Stopped on purpose; the document stays as it was.
    } on PersonalDocumentUnreachable {
      unreachable = true;
    } on Object catch (error, stack) {
      // "Failed" says nothing about why, and the why is what someone
      // looking at a scan that will not read needs (#66).
      ErrorLog.instance.record(error, stack, context: 'Texterkennung');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.knowledgeRecognizeFailed)),
        );
      }
    } finally {
      await source?.close();
      await WakelockPlus.disable().catchError((Object _) {});
      if (mounted) setState(() => _recognizing = null);
    }
    // After the run has let go of everything: the question, then the run
    // again with what was picked, without asking a second time.
    if (unreachable && mounted) {
      final found = await _relink(document);
      if (found != null && mounted) await _recognize(found, confirmed: true);
    }
  }

  /// Asks for [document] once more where the app has lost its way to it,
  /// and points it at what was picked (#66).
  ///
  /// "Failed" was all a book in iCloud Drive got after an update: the
  /// bookmark from the earlier build no longer opened, and nothing said
  /// that picking the file again would do. The document keeps its id, so
  /// its search index and reading position stay with it.
  Future<PersonalDocument?> _relink(
    PersonalDocument document, {
    bool asked = false,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final again =
        asked ||
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(
                  l10n.knowledgeDocumentUnreachableTitle(document.label),
                ),
                content: Text(l10n.knowledgeDocumentUnreachableBody),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(
                      MaterialLocalizations.of(context).cancelButtonLabel,
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(l10n.knowledgeDocumentRelink),
                  ),
                ],
              ),
            ) ==
            true;
    if (!again || !mounted) return null;
    final picked =
        await (widget.pickFile ??
            () => pickMapArchive(dialogTitle: l10n.knowledgeDocumentRelink))();
    if (picked == null) return null;
    await _store.relocate(document.id, picked.value);
    final documents = await _store.load();
    if (!mounted) return null;
    setState(() {
      _documents = Future.value(documents);
    });
    for (final candidate in documents) {
      if (candidate.id == document.id) return candidate;
    }
    return null;
  }

  /// Documents in the Downloads folder the library does not have (#33).
  late Future<List<DownloadSuggestion>> _suggestions = _loadSuggestions();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _watchDay();
    _updates = PersonalDocumentStore.changes.listen((_) {
      if (mounted) {
        setState(() {
          _documents = _store.load();
        });
      }
    });
    unawaited(_checkForChanges());
    if (widget.incoming case final file?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_attempt(() => _addIncoming(file)));
      });
    }
  }

  Future<List<DownloadSuggestion>> _loadSuggestions() async {
    if (!canImportDocumentFolder && widget.downloadsDirectory == null) {
      return const [];
    }
    try {
      return await downloadSuggestions(
        downloads: await (widget.downloadsDirectory ?? systemDownloadsFolder)(),
        known: await _documents,
        dismissed: await const DismissedDownloads().load(),
      );
    } on Object {
      // A suggestion that cannot be made is no suggestion, not an error.
      return const [];
    }
  }

  /// Takes a suggested file into the library and builds its index: the
  /// one tap the suggestion promises.
  Future<void> _takeSuggestion(DownloadSuggestion suggestion) async {
    final remembered = await rememberStoragePath(
      suggestion.path,
      label: suggestion.name,
    );
    final location = remembered?.value ?? suggestion.path;
    final updated = await _store.add(
      location: location,
      label: suggestion.name,
    );
    final document = updated.firstWhere((item) => item.location == location);
    if (!mounted) return;
    setState(() {
      _documents = Future.value(updated);
      _suggestions = _loadSuggestions();
    });
    await _indexOrRestore(document);
  }

  Future<void> _dismissSuggestion(DownloadSuggestion suggestion) async {
    await const DismissedDownloads().add(suggestion.path);
    if (mounted) {
      setState(() {
        _suggestions = _loadSuggestions();
      });
    }
  }

  Future<void> _checkForChanges() async {
    final documents = await _documents;
    final changed = <String>{};
    for (final document in documents) {
      if (!document.isSearchable) continue;
      final current = await documentFingerprint(document.location);
      if (documentChanged(document.sourceFingerprint, current)) {
        changed.add(document.id);
      }
    }
    if (mounted) setState(() => _changed = changed);
  }

  Future<void> _refreshChanged() async {
    final documents = await _documents;
    for (final document in documents) {
      if (_changed.contains(document.id)) await _index(document, quiet: true);
    }
  }

  /// How far a folder import has got, or null when none is running.
  ({int done, int total})? _import;

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context)!;
    final picked =
        await (widget.pickFile ??
            () => pickMapArchive(dialogTitle: l10n.knowledgeDocumentAdd))();
    if (picked == null) return;
    if (!isPersonalDocumentName(picked.label)) {
      // Not taken in, so its grant goes back as well (#410).
      await releaseUnkeptFiles([picked.value]);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.knowledgeDocumentOpenFailed)),
        );
      }
      return;
    }

    final index = await _askToIndex(l10n);
    if (index == null) {
      await releaseUnkeptFiles([picked.value]);
      return;
    }
    await _take(picked.value, picked.label, index: index);
  }

  /// Takes in a document another app handed over, with the same question
  /// as one that was picked. Kept only once the question is answered:
  /// until then it is somebody else's file, or a copy to throw away.
  Future<void> _addIncoming(IncomingFile file) async {
    final index = await _askToIndex(AppLocalizations.of(context)!);
    if (index == null || !mounted) return;
    final kept = await keepWithProgress(context, file);
    if (kept == null) return;
    await _take(kept.location, file.name, index: index);
  }

  Future<void> _take(
    String location,
    String label, {
    required bool index,
  }) async {
    final updated = await _store.add(location: location, label: label);
    final document = updated.firstWhere((item) => item.location == location);
    if (mounted) {
      setState(() {
        _documents = Future.value(updated);
      });
    }
    if (index) await _indexOrRestore(document);
  }

  /// Takes in what lies in one folder.
  ///
  /// Asked once for the whole folder rather than once per file: the
  /// question is the same for all of them, and forty dialogs is not a
  /// question, it is an obstacle.
  Future<void> _addFolder() async {
    final l10n = AppLocalizations.of(context)!;
    final folder =
        await (widget.pickFolder ??
            () => pickDocumentFolder(
              dialogTitle: l10n.knowledgeDocumentAddFolder,
            ))();
    if (folder == null) return;

    final DocumentFolderContents contents;
    try {
      contents = await listFolderDocuments(folder.value);
    } on DocumentFolderUnreadable {
      // "Could not look" and "nothing in it" are different answers, and
      // a folder the app cannot read must not be reported as empty.
      _say(l10n.knowledgeDocumentFolderUnreadable);
      return;
    }
    if (contents.documents.isEmpty) {
      _say(l10n.knowledgeDocumentFolderEmpty);
      return;
    }
    if (!mounted) return;

    final index = await _askToImport(l10n, folder.label, contents);
    if (index == null) return;

    final result = await _store.addAll([
      for (final document in contents.documents)
        (location: document.value, label: document.label),
    ]);
    if (!mounted) return;
    setState(() {
      _documents = Future.value(result.all);
    });
    _say(
      l10n.knowledgeDocumentFolderAdded(
        result.added.length,
        contents.documents.length - result.added.length,
      ),
    );
    if (!index) return;

    // One at a time. Each run reads a whole document into memory, and
    // several at once on a laptop is the same peak several times over.
    // A run that throws ends the import, and the progress with it: left
    // standing, it kept the folder button off for good (#435).
    try {
      for (var done = 0; done < result.added.length; done++) {
        if (!mounted) return;
        setState(() => _import = (done: done, total: result.added.length));
        await _indexOrRestore(result.added[done], quiet: true);
      }
    } finally {
      if (mounted) setState(() => _import = null);
    }
  }

  Future<bool?> _askToImport(
    AppLocalizations l10n,
    String folderLabel,
    DocumentFolderContents contents,
  ) {
    var enabled = true;
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(folderLabel),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.knowledgeDocumentFolderFound(contents.found)),
              const SizedBox(height: 8),
              Text(l10n.knowledgeDocumentFolderScope),
              if (contents.isTruncated) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.knowledgeDocumentFolderLimit(contents.documents.length),
                ),
              ],
              const SizedBox(height: 8),
              CheckboxListTile(
                value: enabled,
                contentPadding: EdgeInsets.zero,
                onChanged: (value) =>
                    setDialogState(() => enabled = value ?? true),
                title: Text(l10n.knowledgeDocumentIndexOption),
                subtitle: Text(l10n.knowledgeDocumentIndexPrivacy),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(enabled),
              child: Text(l10n.knowledgeDocumentAdd),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _askToIndex(AppLocalizations l10n) {
    var enabled = true;
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(l10n.knowledgeDocumentIndexTitle),
          content: CheckboxListTile(
            value: enabled,
            contentPadding: EdgeInsets.zero,
            onChanged: (value) => setDialogState(() => enabled = value ?? true),
            title: Text(l10n.knowledgeDocumentIndexOption),
            subtitle: Text(l10n.knowledgeDocumentIndexPrivacy),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(enabled),
              child: Text(l10n.knowledgeDocumentAdd),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _index(PersonalDocument document, {bool quiet = false}) async {
    final l10n = AppLocalizations.of(context)!;
    // A block, not an arrow: an arrow hands setState the Future it
    // assigns, and a debug build refuses that with an error.
    setState(() {
      _documents = _store.updateIndex(document.id, status: 'indexing');
    });
    // One document, asked for by hand (#523). A whole folder is not worth
    // waiting for its drive once per file.
    if (!quiet) await connectStorage(document.location);
    // Taken before the text is read, so it describes at worst an older
    // file than the one indexed -- which reports a change that is not
    // there rather than hiding one that is.
    final fingerprint = await documentFingerprint(document.location);
    final result = await PersonalDocumentIndexer().index(document);
    final updated = await _store.updateIndex(
      document.id,
      status: result.status.name,
      characters: result.characters,
      fingerprint: fingerprint,
    );
    if (mounted) {
      setState(() {
        _documents = Future.value(updated);
        _changed = {..._changed}..remove(document.id);
      });
      // During a folder import the outcome of each file is already in
      // its own row; a snackbar per document would bury the list it is
      // reporting on.
      if (!quiet && result.status != PersonalDocumentIndexStatus.ready) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_indexStatus(l10n, result.status.name))),
        );
      }
    }
  }

  /// Opens [document] in the reader. A reader that lost its way to the
  /// file closes with a request to pick it again, and then the document
  /// opens once more where it is now (#66).
  Future<void> _open(PersonalDocument document) async {
    final relink = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => PersonalDocumentReaderScreen(document: document),
      ),
    );
    if (relink != true || !mounted) return;
    final found = await _relink(document, asked: true);
    if (found != null && mounted) await _open(found);
  }

  /// Runs what somebody asked of the library, and says so when it fails
  /// (#435).
  ///
  /// Adding a document, indexing it again, removing it, taking in or
  /// turning down a suggestion, taking in a folder and clearing the index
  /// were started with nothing to catch what failed in them: a refused
  /// write went into the error log, and the list went on showing what it
  /// had hoped for -- a removed document still there with no word why, a
  /// folder import whose progress never ended, or, where the write that
  /// failed was the list itself, a spinner for good. Afterwards the list
  /// is read again, so that it shows what is stored.
  Future<void> _attempt(Future<void> Function() action) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await action();
    } catch (error) {
      Feel.failed();
      if (!mounted) return;
      setState(() {
        _documents = _store.load();
      });
      _say(describeError(l10n, error));
    }
  }

  /// [_index], putting back what the document said before when the run
  /// throws.
  ///
  /// Left "being indexed", the row would offer no new run, and the index
  /// it had is still the one there: what throws out of a run is the store
  /// or the index database refusing -- the indexer answers "failed" by
  /// itself for a file it cannot read -- and the index is replaced in one
  /// transaction or not at all.
  Future<void> _indexOrRestore(
    PersonalDocument document, {
    bool quiet = false,
  }) async {
    try {
      await _index(document, quiet: quiet);
    } catch (_) {
      try {
        await _store.updateIndex(
          document.id,
          status: document.indexStatus,
          characters: document.indexedCharacters,
          recognized: document.recognized,
        );
      } catch (_) {
        // The list is read again afterwards and shows what is stored.
      }
      rethrow;
    }
  }

  Future<void> _remove(String id) async {
    await PersonalDocumentIndexer().remove(id);
    final updated = await _store.remove(id);
    if (mounted) {
      setState(() {
        _documents = Future.value(updated);
      });
    }
  }

  Future<void> _clearIndex() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.knowledgeDocumentClearIndex),
        content: Text(l10n.knowledgeDocumentClearIndexBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.knowledgeDocumentClearIndex),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final database = PersonalDocumentIndex();
    try {
      await database.clear();
    } finally {
      await database.close();
    }
    final updated = await _store.clearIndex();
    // Felt once the index is gone, not before (#435): it was felt at the
    // tap, and an index the database would not clear stayed.
    Feel.removed();
    if (mounted) {
      setState(() {
        _documents = Future.value(updated);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.knowledgeDocumentsTitle),
        actions: [
          if (canImportDocumentFolder)
            IconButton(
              tooltip: l10n.knowledgeDocumentAddFolder,
              icon: const Icon(Icons.folder_open_outlined),
              onPressed: _import == null ? () => _attempt(_addFolder) : null,
            ),
          IconButton(
            tooltip: l10n.knowledgeDocumentClearIndex,
            icon: const Icon(Icons.manage_search_outlined),
            onPressed: () => _attempt(_clearIndex),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _attempt(_add),
        icon: const Icon(Icons.add),
        label: Text(l10n.knowledgeDocumentAdd),
      ),
      body: FutureBuilder<List<PersonalDocument>>(
        future: _documents,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final documents = snapshot.data!;
          final due = documents
              .where(
                (d) =>
                    documentDeadlineStatus(d, now: DateTime.now()) !=
                    DocumentDeadlineStatus.current,
              )
              .toList();
          final indexed = documents.where((item) => item.isSearchable).length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.manage_search_outlined),
                  title: Text(
                    l10n.knowledgeDocumentIndexSummary(
                      indexed,
                      documents.length,
                    ),
                  ),
                  subtitle: Text(
                    canImportDocumentFolder
                        ? l10n.knowledgeDocumentsIntro
                        // Said rather than left out: on a phone the folder
                        // button is absent, and an absent button explains
                        // nothing by itself.
                        : '${l10n.knowledgeDocumentsIntro} '
                              '${l10n.knowledgeDocumentFolderOnComputer}',
                  ),
                ),
              ),
              if (documents.isNotEmpty)
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(l10n.documentShowAll),
                      selected: !_deadlinesOnly,
                      onSelected: (_) => setState(() => _deadlinesOnly = false),
                    ),
                    ChoiceChip(
                      label: Text(l10n.documentDueCount(due.length)),
                      selected: _deadlinesOnly,
                      onSelected: (_) => setState(() => _deadlinesOnly = true),
                    ),
                  ],
                ),
              FutureBuilder<List<DownloadSuggestion>>(
                future: _suggestions,
                builder: (context, snapshot) {
                  final suggestions = snapshot.data ?? const [];
                  if (suggestions.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _DownloadSuggestions(
                      suggestions: suggestions,
                      icon: _icon,
                      onTake: (suggestion) =>
                          _attempt(() => _takeSuggestion(suggestion)),
                      onDismiss: (suggestion) =>
                          _attempt(() => _dismissSuggestion(suggestion)),
                    ),
                  );
                },
              ),
              if (_changed.isNotEmpty) ...[
                const SizedBox(height: 8),
                Card(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: ListTile(
                    leading: const Icon(Icons.update_outlined),
                    title: Text(
                      l10n.knowledgeDocumentChangedSummary(_changed.length),
                    ),
                    trailing: TextButton(
                      onPressed: _refreshChanged,
                      child: Text(l10n.knowledgeDocumentRefreshChanged),
                    ),
                  ),
                ),
              ],
              if (_import case final progress?) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress.total == 0
                      ? null
                      : progress.done / progress.total,
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.knowledgeDocumentFolderProgress(
                    progress.done,
                    progress.total,
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (documents.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    l10n.knowledgeDocumentsEmpty,
                    textAlign: TextAlign.center,
                  ),
                )
              else if (_deadlinesOnly && due.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    l10n.documentNoDeadlinesDue,
                    textAlign: TextAlign.center,
                  ),
                )
              else
                for (final document in _deadlinesOnly ? due : documents)
                  Card(
                    child: ListTile(
                      leading: Icon(_icon(document.extension)),
                      title: Text(document.label),
                      subtitle: switch (_recognizing) {
                        (id: final id, done: final done, total: final total)
                            when id == document.id =>
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                total == 0
                                    ? l10n.knowledgeRecognizeStarting
                                    : l10n.knowledgeRecognizeProgress(
                                        done,
                                        total,
                                      ),
                              ),
                              const SizedBox(height: 4),
                              LinearProgressIndicator(
                                value: total == 0 ? null : done / total,
                              ),
                            ],
                          ),
                        _ => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${document.extension.toUpperCase()} · '
                              '${_changed.contains(document.id) ? l10n.knowledgeDocumentChanged : _indexStatus(l10n, document.indexStatus)}'
                              '${document.recognized ? ' · ${l10n.knowledgeRecognizedNote}' : ''}'
                              '${document.readerOffset > 0 ? ' · ${l10n.knowledgeDocumentContinue}' : ''}',
                            ),
                            _deadline(document),
                          ],
                        ),
                      },
                      onTap: () => _open(document),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // A scan has no text for the index to find; the
                          // pages can be read as images instead (#66).
                          if (_recognizing?.id == document.id)
                            IconButton(
                              tooltip: l10n.knowledgeRecognizeCancel,
                              icon: const Icon(Icons.stop_circle_outlined),
                              onPressed: () => _recognitionCancelled = true,
                            )
                          else if (document.indexStatus == 'noText' &&
                              document.extension == 'pdf')
                            IconButton(
                              tooltip: l10n.knowledgeRecognizeAction,
                              icon: const Icon(Icons.document_scanner_outlined),
                              onPressed: _recognizing == null
                                  ? () => _recognize(document)
                                  : null,
                            ),
                          PopupMenuButton<String>(
                            tooltip: l10n.documentActions,
                            onSelected: (value) async {
                              switch (value) {
                                case 'deadline':
                                  await _editDeadline(document);
                                case 'index':
                                  await _attempt(
                                    () => _indexOrRestore(document),
                                  );
                                case 'remove':
                                  await _attempt(() => _remove(document.id));
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'deadline',
                                child: Text(l10n.documentDeadlineEdit),
                              ),
                              PopupMenuItem(
                                value: 'index',
                                enabled: document.indexStatus != 'indexing',
                                child: Text(l10n.knowledgeDocumentReindex),
                              ),
                              PopupMenuItem(
                                value: 'remove',
                                child: Text(l10n.knowledgeDocumentRemove),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }

  String _indexStatus(AppLocalizations l10n, String status) => switch (status) {
    'ready' => l10n.knowledgeDocumentIndexed,
    'indexing' => l10n.knowledgeDocumentIndexing,
    'noText' => l10n.knowledgeDocumentNoText,
    'tooLarge' => l10n.knowledgeDocumentTooLarge(
      formatByteSize(personalDocumentByteLimit()),
    ),
    'failed' => l10n.knowledgeDocumentIndexFailed,
    _ => l10n.knowledgeDocumentNotIndexed,
  };

  IconData _icon(String extension) => switch (extension) {
    'pdf' => Icons.picture_as_pdf_outlined,
    'epub' => Icons.book_outlined,
    _ => Icons.description_outlined,
  };
}

/// What lies in the Downloads folder and is not in the library yet (#33).
class _DownloadSuggestions extends StatelessWidget {
  const _DownloadSuggestions({
    required this.suggestions,
    required this.icon,
    required this.onTake,
    required this.onDismiss,
  });

  final List<DownloadSuggestion> suggestions;
  final IconData Function(String extension) icon;
  final ValueChanged<DownloadSuggestion> onTake;
  final ValueChanged<DownloadSuggestion> onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final date = DateFormat.yMMMd(l10n.localeName);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text(
                l10n.knowledgeDownloadsTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Text(
                l10n.knowledgeDownloadsHint,
                style: theme.textTheme.bodySmall,
              ),
            ),
            for (final suggestion in suggestions)
              ListTile(
                leading: Icon(icon(suggestion.name.split('.').last)),
                title: Text(suggestion.name),
                subtitle: Text(
                  '${formatByteSize(suggestion.bytes)} · '
                  '${date.format(suggestion.modified)}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () => onTake(suggestion),
                      child: Text(l10n.knowledgeDownloadsTake),
                    ),
                    IconButton(
                      tooltip: l10n.knowledgeDownloadsDismiss,
                      icon: const Icon(Icons.close),
                      onPressed: () => onDismiss(suggestion),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
