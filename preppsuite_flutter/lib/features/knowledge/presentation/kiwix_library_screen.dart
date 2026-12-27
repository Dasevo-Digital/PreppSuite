import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/feel.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../core/error_text.dart';
import '../../../core/platform_storage.dart';
import '../../downloads/application/byte_size.dart';
import '../../downloads/application/download_folder.dart';
import '../../downloads/application/download_providers.dart';
import '../../downloads/presentation/download_banner.dart';
import '../../../core/adaptive_columns.dart';
import '../application/catalogue_presence.dart';
import '../application/kiwix_catalogue.dart';
import '../application/knowledge_providers.dart';
import '../application/recommended_archives.dart';

/// Overridden in tests so the screen can be shown against a captured
/// catalogue instead of the live library.
final kiwixCatalogueProvider = Provider((ref) => KiwixCatalogue());

// Asked again each time the library opens. Kept alive, a list that could
// not be fetched once (offline at the first look) left the language field
// dead for the rest of the run (#242).
final _languagesProvider = FutureProvider.autoDispose(
  (ref) => ref.read(kiwixCatalogueProvider).languages(),
);

/// Browses the public Kiwix library and downloads an archive from it.
///
/// The alternative was telling people to find a ZIM file themselves,
/// which meant a browser, a mirror listing and a file manager before the
/// feature could be used at all.
class KiwixLibraryScreen extends ConsumerStatefulWidget {
  const KiwixLibraryScreen({
    super.key,
    this.initialQuery,
    this.initialLanguage,
  });

  /// What to search for on opening, when the screen was reached from a
  /// suggestion rather than from the menu.
  final String? initialQuery;

  /// ISO 639-3. A suggestion names its own language, because half of them
  /// only exist in one.
  final String? initialLanguage;

  @override
  ConsumerState<KiwixLibraryScreen> createState() => _KiwixLibraryScreenState();
}

class _KiwixLibraryScreenState extends ConsumerState<KiwixLibraryScreen> {
  static const _pageSize = 25;

  final _queryController = TextEditingController();

  String? _language;
  String _query = '';
  final _entries = <KiwixEntry>[];
  int _total = 0;
  bool _loading = false;
  Object? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_language == null) {
      _language =
          widget.initialLanguage ??
          _isoThreeFor(Localizations.localeOf(context).languageCode);
      _query = widget.initialQuery ?? '';
      _queryController.text = _query;
      unawaited(_reload());
    }
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  /// The catalogue speaks ISO 639-3; the app's locales are two-letter.
  /// Spanish was missing and opened the library on English archives
  /// (#294).
  static String _isoThreeFor(String languageCode) => switch (languageCode) {
    'de' => 'deu',
    'es' => 'spa',
    _ => 'eng',
  };

  /// Which list is being asked for (#295). A page that arrives for an
  /// older one -- the language changed, a shortcut tapped while it was on
  /// its way -- is dropped instead of being appended to the new list,
  /// which then showed English archives under "Deutsch" and a total that
  /// belonged to neither.
  var _generation = 0;

  Future<void> _reload() async {
    _generation++;
    setState(() {
      _entries.clear();
      _total = 0;
      _error = null;
    });
    await _fetch();
  }

  Future<void> _fetch() async {
    final generation = _generation;
    setState(() => _loading = true);
    try {
      final page = await ref
          .read(kiwixCatalogueProvider)
          .entries(
            language: _language,
            query: _query,
            start: _entries.length,
            count: _pageSize,
          );
      if (!mounted || generation != _generation) return;
      setState(() {
        _entries.addAll(page.entries);
        _total = page.total;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _download(KiwixEntry entry, AppLocalizations l10n) async {
    if (ref.read(archiveDownloadProvider).isRunning) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.downloadBusyMessage)));
      return;
    }

    // The same file a second time is almost always a slip -- a tap on an
    // archive somebody wanted to look at. Asked rather than refused: a
    // damaged copy is a real reason to fetch it again (#37).
    final library = ref.read(knowledgeProvider).value?.library ?? const [];
    final again = presenceOf(entry, library) == CataloguePresence.sameBuild;
    if (again) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.kiwixAlreadyHereTitle),
          content: Text(l10n.kiwixAlreadyHereBody(entry.title)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.cancelButton),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.kiwixDownloadAgain),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    final folder = await const DownloadFolder().current();
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.downloadConfirmTitle),
        content: Text(
          l10n.downloadConfirmBody(
            entry.title,
            formatByteSize(entry.size),
            folder.path,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.downloadStartAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    Feel.removed();

    await ref
        .read(archiveDownloadProvider.notifier)
        .start(
          ArchiveDownloadRequest(
            url: entry.downloadUrl,
            fileName: entry.fileName,
            label: entry.title,
            estimatedLength: entry.size,
            sha256Url: entry.sha256Url,
            // Asked for again: fetched, not the copy on disk reopened.
            replace: again,
          ),
          // The copy being replaced is usually the one open in the reader,
          // and Windows will not rename onto an open file (#408).
          onReplacing: (downloadRef, path) => downloadRef
              .read(knowledgeProvider.notifier)
              .release(path: path, fileName: entry.fileName),
          // Taking it into use straight away is the point of downloading
          // it; there is no second step worth asking about.
          //
          // `downloadRef`, never this screen's `ref`: a 52 GB archive
          // takes an afternoon, and nobody sits on the library screen
          // while it comes down. Reading a provider through the ref of a
          // screen that has since been left throws, and that throw is
          // what used to swallow the whole take-up.
          onFinished: (downloadRef, path, label) async {
            // Sandboxed macOS can read the freshly written path only for
            // the current folder scope. Persist a security bookmark so the
            // archive remains reachable after the app is restarted.
            final remembered = await rememberStoragePath(path, label: label);
            // Awaited, so the library that is about to be written is the
            // stored one and not the empty placeholder of a provider
            // still building — which would save this archive over every
            // other one.
            await downloadRef.read(knowledgeProvider.future);
            final knowledge = downloadRef.read(knowledgeProvider.notifier);
            final location = remembered?.value ?? path;
            final problem = await knowledge.useArchive(
              location: location,
              label: remembered?.label ?? label,
              fileName: entry.fileName,
            );

            if (problem != null) {
              return switch (problem) {
                KnowledgeProblem.unreadable => l10n.knowledgeErrorUnreadable,
                KnowledgeProblem.away => l10n.storageAway,
              };
            }
            // Null for a file that was in the folder already.
            final matched = downloadRef
                .read(archiveDownloadProvider)
                .progress
                ?.matchedChecksum;
            if (matched != null) {
              await knowledge.noteChecksum(location, matched: matched);
            }

            // Back to the encyclopedia, where the archive now is: the
            // library was the way there, not the destination. Only from
            // on top of the stack — a download can finish long after the
            // user has gone somewhere else, and the banner says so
            // wherever they are.
            if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
              Navigator.of(context).pop();
            }
            return null;
          },
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.kiwixTitle)),
      body: Column(
        children: [
          const DownloadBanner(),
          // The search scrolls away with the results rather than sitting
          // above them: with the shortcuts under it, at twice the font
          // size it took the whole screen and left no room for a list.
          Expanded(child: _results(l10n, theme, _header(l10n, theme))),
        ],
      ),
    );
  }

  Widget _header(AppLocalizations l10n, ThemeData theme) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.kiwixIntro, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        _LanguagePicker(
          value: _language,
          l10n: l10n,
          onChanged: (code) {
            setState(() => _language = code);
            unawaited(_reload());
          },
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _queryController,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: l10n.kiwixSearchHint,
            prefixIcon: const Icon(Icons.search),
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (value) {
            _query = value;
            unawaited(_reload());
          },
        ),
        const SizedBox(height: 12),
        _CrisisShortcuts(
          l10n: l10n,
          onChoose: (archive) {
            setState(() {
              _language = archive.language;
              _query = archive.query;
              _queryController.text = archive.query;
            });
            unawaited(_reload());
          },
        ),
      ],
    ),
  );

  Widget _results(AppLocalizations l10n, ThemeData theme, Widget header) {
    if (_error != null) {
      return ListView(
        children: [
          header,
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              // A failed catalogue is actionable on its own (retry once a
              // connection exists), while the raw exception can expose server
              // addresses or local paths. Keep the familiar context but never
              // render implementation text.
              l10n.kiwixLoadError(describeError(l10n, _error!)),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      );
    }

    if (_entries.isEmpty) {
      return ListView(
        children: [
          header,
          Padding(
            padding: const EdgeInsets.all(32),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : Text(l10n.kiwixNoResults, textAlign: TextAlign.center),
          ),
        ],
      );
    }

    final library = ref.watch(knowledgeProvider).value?.library ?? const [];
    final catalogue = ref.read(kiwixCatalogueProvider);

    // Tiles rather than rows (#17): each archive with its own cover, the
    // way the library of archives already on the device shows them. As
    // many columns as the window has room for; one on a phone, which is
    // the list it always was, only with the picture.
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = AdaptiveColumns.columnsFor(
          constraints.maxWidth - 24,
          columnWidth: 360,
          spacing: 12,
          maxColumns: 4,
        );
        final rows = (_entries.length / columns).ceil();
        return ListView.builder(
          itemCount: rows + 2,
          itemBuilder: (context, index) {
            if (index == 0) return header;
            final row = index - 1;
            if (row == rows) return _footer(l10n);
            final cards = [
              for (
                var index = row * columns;
                index < (row + 1) * columns && index < _entries.length;
                index++
              )
                _EntryCard(
                  entry: _entries[index],
                  cover: catalogue.illustration(_entries[index]),
                  presence: presenceOf(_entries[index], library),
                  details: _details(_entries[index], l10n),
                  onDownload: () => _download(_entries[index], l10n),
                ),
            ];
            if (columns == 1) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: cards.single,
              );
            }
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var c = 0; c < columns; c++) ...[
                      if (c > 0) const SizedBox(width: 12),
                      Expanded(
                        child: c < cards.length ? cards[c] : const SizedBox(),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Size first: it is the number that decides whether an archive is
  /// worth starting on this device at all.
  String _details(KiwixEntry entry, AppLocalizations l10n) {
    final parts = <String>[formatByteSize(entry.size)];

    final flavour = switch (entry.flavour) {
      'maxi' => l10n.kiwixFlavourMaxi,
      'mini' => l10n.kiwixFlavourMini,
      'nopic' => l10n.kiwixFlavourNopic,
      _ => null,
    };
    if (flavour != null) parts.add(flavour);

    if (entry.articleCount > 0) {
      parts.add(l10n.kiwixArticleCount('${entry.articleCount}'));
    }
    if (entry.hasFullTextIndex) parts.add(l10n.kiwixFullTextTag);

    return parts.join(' · ');
  }

  Widget _footer(AppLocalizations l10n) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_entries.length >= _total) return const SizedBox(height: 16);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(l10n.kiwixResultCount('${_entries.length}', '$_total')),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _fetch, child: Text(l10n.kiwixLoadMore)),
        ],
      ),
    );
  }
}

/// Which language to browse the library in.
///
/// A field that opens a searchable list rather than a dropdown: the
/// catalogue offers 337 languages, and a menu that long is scrolled past
/// rather than read — on a phone it is several screens of names in their
/// own scripts. Typing two letters is the only way anyone finds "Deutsch"
/// in it.
class _LanguagePicker extends ConsumerWidget {
  const _LanguagePicker({
    required this.value,
    required this.l10n,
    required this.onChanged,
  });

  final String? value;
  final AppLocalizations l10n;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final languages = ref.watch(_languagesProvider);
    final known = languages.value;

    KiwixLanguage? current;
    for (final language in known ?? const <KiwixLanguage>[]) {
      if (language.code == value) current = language;
    }

    // The code until the list arrives, so the field shows what is in
    // effect rather than going blank.
    final label = current == null
        ? (value ?? '')
        : '${current.name} (${current.archiveCount})';

    return InputDecorator(
      decoration: InputDecoration(
        labelText: l10n.kiwixLanguageLabel,
        border: const OutlineInputBorder(),
        suffixIcon: const Icon(Icons.arrow_drop_down),
        // Says how much is behind the field, which is the reason it is
        // not a menu.
        helperText: known == null
            ? null
            : l10n.kiwixLanguageCount(known.length),
      ),
      child: InkWell(
        onTap: known == null
            ? null
            : () async {
                final picked = await showDialog<String>(
                  context: context,
                  builder: (context) => _LanguageDialog(
                    languages: known,
                    selected: value,
                    l10n: l10n,
                  ),
                );
                if (picked != null) onChanged(picked);
              },
        child: Row(
          children: [
            Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

/// The searchable list itself.
class _LanguageDialog extends StatefulWidget {
  const _LanguageDialog({
    required this.languages,
    required this.selected,
    required this.l10n,
  });

  final List<KiwixLanguage> languages;
  final String? selected;
  final AppLocalizations l10n;

  @override
  State<_LanguageDialog> createState() => _LanguageDialogState();
}

class _LanguageDialogState extends State<_LanguageDialog> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Matched on the name and on the code, because both are things people
  /// type: "deu" is what the catalogue calls German and what a
  /// suggestion names, and "Deutsch" is what a person looking for it
  /// reads.
  List<KiwixLanguage> get _matches {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return widget.languages;
    return [
      for (final language in widget.languages)
        if (language.name.toLowerCase().contains(query) ||
            language.code.toLowerCase().contains(query))
          language,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;

    return AlertDialog(
      title: Text(widget.l10n.kiwixLanguageLabel),
      content: SizedBox(
        width: 420,
        height: 440,
        child: Column(
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: widget.l10n.kiwixLanguageSearchHint,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: matches.isEmpty
                  ? Center(child: Text(widget.l10n.kiwixLanguageNoMatch))
                  : ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (context, index) {
                        final language = matches[index];
                        return ListTile(
                          selected: language.code == widget.selected,
                          title: Text(language.name),
                          subtitle: Text(
                            widget.l10n.kiwixLanguageArchives(
                              language.archiveCount,
                            ),
                          ),
                          trailing: Text(language.code),
                          onTap: () => Navigator.of(context).pop(language.code),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.l10n.cancelButton),
        ),
      ],
    );
  }
}

/// One archive of the library: its cover, what it is, what it costs, and
/// whether it is already here.
class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.entry,
    required this.cover,
    required this.presence,
    required this.details,
    required this.onDownload,
  });

  final KiwixEntry entry;
  final Uri? cover;
  final CataloguePresence presence;
  final String details;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final placeholder = Icon(
      Icons.menu_book_outlined,
      size: 32,
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onDownload,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox.square(
                    dimension: 48,
                    child: cover == null
                        ? placeholder
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.network(
                              cover.toString(),
                              width: 48,
                              height: 48,
                              fit: BoxFit.contain,
                              // A cover that does not arrive is cosmetic;
                              // the archive is no less there without it.
                              errorBuilder: (_, _, _) => placeholder,
                              semanticLabel: '',
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.title, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          details,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      presence == CataloguePresence.sameBuild
                          ? Icons.download_done_outlined
                          : Icons.download_outlined,
                    ),
                    tooltip: presence == CataloguePresence.sameBuild
                        ? l10n.kiwixDownloadAgain
                        : l10n.downloadStartAction,
                    onPressed: onDownload,
                  ),
                ],
              ),
              if (entry.summary.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  entry.summary,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (presence != CataloguePresence.absent) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      presence == CataloguePresence.sameBuild
                          ? Icons.check_circle_outline
                          : Icons.update,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        presence == CataloguePresence.sameBuild
                            ? l10n.kiwixOnDevice
                            : l10n.kiwixOtherBuildOnDevice,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// What helps in a crisis, one tap away (#38).
///
/// The library opens on whatever the catalogue ranks first, which is
/// Wikipedia. These search for the smaller archives that answer the
/// urgent questions -- each in its own language, because three of them
/// only exist in English.
class _CrisisShortcuts extends StatelessWidget {
  const _CrisisShortcuts({required this.l10n, required this.onChoose});

  final AppLocalizations l10n;
  final ValueChanged<RecommendedArchive> onChoose;

  static const _archives = [
    RecommendedArchive.medicine,
    RecommendedArchive.ifixit,
    RecommendedArchive.waterTreatment,
    RecommendedArchive.postDisaster,
    RecommendedArchive.appropedia,
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.kiwixCrisisShortcuts,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final archive in _archives)
              ActionChip(
                label: Text(
                  archive.language == 'eng'
                      ? l10n.kiwixInEnglish(archive.name)
                      : archive.name,
                ),
                onPressed: () => onChoose(archive),
              ),
          ],
        ),
      ],
    );
  }
}
