import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../application/article_viewer.dart';
import '../application/knowledge_bookmark_store.dart';

/// One article, rendered by the system's browser engine.
///
/// The page comes from the loopback server in front of the archive, so
/// every link, stylesheet and image inside it resolves against the same
/// origin and is answered from the same file. Following a link between
/// articles therefore needs no code here at all.
class ArticleScreen extends StatefulWidget {
  const ArticleScreen({
    super.key,
    required this.title,
    required this.uri,
    this.archiveId,
    this.archiveName,
    this.entryUrl,
  });

  final String title;
  final Uri uri;

  /// Set only for a concrete archive entry; browser-internal links have no
  /// stable ZIM entry id to put in a reading list.
  final String? archiveId;

  /// The archive's own name, which bookmarks share across devices (#240).
  final String? archiveName;
  final String? entryUrl;

  @override
  State<ArticleScreen> createState() => _ArticleScreenState();
}

class _ArticleScreenState extends State<ArticleScreen> {
  late final WebViewController _controller;

  /// The page currently on display, which is not always the one this
  /// screen was opened with.
  ///
  /// Links inside an archive navigate within the same web view, so the
  /// title bar used to keep naming the entry that was tapped three
  /// articles ago. In an iFixit archive that reads as a blank page
  /// labelled "iFixit in German" — which is exactly how a failed load
  /// looked too, with nothing to tell them apart.
  String? _pageTitle;

  bool _loading = true;
  bool _bookmarked = false;

  /// The entry on display, for the bookmark button.
  ///
  /// Follows the links (#295). The button used the entry this screen was
  /// opened with, so after a link the title bar named the new page while a
  /// tap bookmarked -- or removed the bookmark of -- the first one. Null
  /// for a page that is not an article of the archive.
  late String? _entryUrl = widget.entryUrl;

  /// Why the page did not arrive, in the engine's own words.
  String? _failure;

  /// The page being loaded or shown: what an HTTP error has to be about
  /// to be the page's (#407). Moved on by every navigation of the main
  /// frame, a followed link before it arrives and a page once it starts.
  late Uri? _document = widget.uri;

  @override
  void initState() {
    super.initState();
    unawaited(_restoreBookmark());
    _controller = WebViewController();
    // The pages carry their own scripts — real Wikipedia articles need
    // them for collapsible sections and maths. They are not trusted for
    // that: the reader opens whatever file the user selected, so an
    // archive could carry anything. What keeps it harmless is that it
    // cannot reach the network. The Content-Security-Policy the loopback
    // server sends does the actual work, and holds in the separate
    // window Linux and Windows use as well; the delegate below is the
    // second half, for the one thing a policy cannot express as
    // pleasantly — leaving the archive by following a link.
    //
    // Not waited for: initState cannot wait, and the three go out in the
    // order they always did as one cascade.
    unawaited(_controller.setJavaScriptMode(JavaScriptMode.unrestricted));
    unawaited(
      _controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _decideNavigation,
          onPageStarted: (url) {
            _follow(url);
            if (mounted) {
              setState(() {
                _loading = true;
                _failure = null;
              });
            }
          },
          onPageFinished: (_) async {
            // The page's own <title>, which is better than the entry's:
            // the iFixit start page is entry "home/home" titled "iFixit
            // in German" and page-titled "iFixit: Das kostenlose
            // Reparaturhandbuch".
            final title = (await _controller.getTitle())?.trim();
            if (!mounted) return;
            setState(() {
              _loading = false;
              _pageTitle = title == null || title.isEmpty ? null : title;
            });
          },
          // Both of these used to go unreported, which is the whole
          // reason a page that failed showed as a blank white area with
          // a stale title and no way to tell what had happened.
          onWebResourceError: (error) {
            // Only the main document. A missing image inside a
            // thirty-gigabyte archive is not worth a full-screen error,
            // and real archives have plenty of them.
            if (error.isForMainFrame == false) return;
            if (mounted) {
              setState(() {
                _loading = false;
                _failure = error.description;
              });
            }
          },
          onHttpError: (error) {
            // Android reports one for every picture and script too.
            if (!isPageHttpError(error, document: _document)) return;
            final status = error.response?.statusCode;
            if (mounted) {
              setState(() {
                _loading = false;
                _failure = status == null ? '' : '$status';
              });
            }
          },
          onUrlChange: (change) {
            // Cleared on the way out, so the bar never names the page
            // before last while the next one is still arriving.
            _follow(change.url);
            if (!mounted) return;
            final entryUrl = _entryUrlOf(change.url);
            setState(() {
              _pageTitle = null;
              if (entryUrl != _entryUrl) {
                _entryUrl = entryUrl;
                _bookmarked = false;
              }
            });
            unawaited(_restoreBookmark());
          },
        ),
      ),
    );
    unawaited(_controller.loadRequest(widget.uri));
    // White underneath, as in any browser (#18). The engine otherwise
    // paints the system's own background below the page, which in dark
    // mode is black -- and a page that sets no background of its own, as
    // the iFixit archive's pages after the start page do, then drew its
    // dark grey text on black: the whole page read as empty. A page with a
    // background of its own paints over this as before.
    unawaited(
      _controller.setBackgroundColor(const Color(0xFFFFFFFF)).catchError((_) {
        // An engine that does not take a background colour keeps its own.
      }),
    );
  }

  /// Moves [_document] to [url], where the engine names one.
  void _follow(String? url) {
    final page = url == null || url.isEmpty ? null : Uri.tryParse(url);
    if (page != null) _document = page;
  }

  /// The archive entry [url] shows, or null when it shows none.
  ///
  /// The loopback server puts an entry at `/<namespace>/<url>`; articles
  /// live in `C`, or in `A` in archives written before 2021.
  String? _entryUrlOf(String? url) {
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null || !isArchiveUrl(uri, widget.uri)) return null;
    final segments = uri.pathSegments;
    if (segments.length < 2) return null;
    if (segments.first != 'C' && segments.first != 'A') return null;
    return segments.skip(1).join('/');
  }

  Future<void> _restoreBookmark() async {
    final archiveId = widget.archiveId;
    final entryUrl = _entryUrl;
    if (archiveId == null || entryUrl == null) return;
    final saved = await const KnowledgeBookmarkStore().contains(
      archiveId,
      entryUrl,
      archiveName: widget.archiveName,
    );
    // Only for the page still on display: a link followed meanwhile has
    // an answer of its own coming.
    if (mounted && entryUrl == _entryUrl) setState(() => _bookmarked = saved);
  }

  Future<void> _toggleBookmark() async {
    final archiveId = widget.archiveId;
    final entryUrl = _entryUrl;
    if (archiveId == null || entryUrl == null) return;
    final saved = await const KnowledgeBookmarkStore().toggle(
      KnowledgeBookmark(
        archiveId: archiveId,
        entryUrl: entryUrl,
        // The first page under the title it was opened with, as before; a
        // page reached by a link under its own, or its entry's name while
        // that is still arriving.
        title: entryUrl == widget.entryUrl
            ? widget.title
            : _pageTitle ?? entryUrl.split('/').last.replaceAll('_', ' '),
        createdAt: DateTime.now(),
        archiveName: widget.archiveName,
      ),
    );
    if (mounted && entryUrl == _entryUrl) setState(() => _bookmarked = saved);
  }

  NavigationDecision _decideNavigation(NavigationRequest request) {
    final target = Uri.tryParse(request.url);
    if (isArchiveUrl(target, widget.uri)) {
      if (request.isMainFrame) _document = target;
      return NavigationDecision.navigate;
    }
    // Silently refusing looks like a broken app. Say it, because the link
    // is not broken — it points somewhere this app deliberately does not
    // go, and the reader is offline anyway.
    _reportBlocked();
    return NavigationDecision.prevent;
  }

  void _reportBlocked() {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.articleLinkLeavesArchive),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(_pageTitle ?? widget.title),
        actions: [
          if (widget.archiveId != null && _entryUrl != null)
            IconButton(
              tooltip: _bookmarked
                  ? l10n.articleBookmarkRemove
                  : l10n.articleBookmarkAdd,
              icon: Icon(_bookmarked ? Icons.bookmark : Icons.bookmark_border),
              onPressed: _toggleBookmark,
            ),
        ],
        bottom: _loading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      body: _failure == null
          ? WebViewWidget(controller: _controller)
          : _Failure(
              detail: _failure!,
              l10n: l10n,
              onRetry: () {
                setState(() {
                  _failure = null;
                  _loading = true;
                });
                // What goes wrong arrives through the delegate.
                unawaited(_controller.reload());
              },
            ),
    );
  }
}

/// A page that did not arrive, and what is known about why.
///
/// A blank web view is indistinguishable from an article with no content
/// in it, so this replaces the view entirely rather than sitting over it.
class _Failure extends StatelessWidget {
  const _Failure({
    required this.detail,
    required this.l10n,
    required this.onRetry,
  });

  /// The engine's description, or an HTTP status. Kept and shown: this is
  /// the app's own loopback server answering, so a status here means a
  /// named entry the archive would not give up, which is worth reporting
  /// rather than smoothing over.
  final String detail;

  final AppLocalizations l10n;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = int.tryParse(detail);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: 40,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.articleLoadFailed,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                status == null ? detail : l10n.articleHttpStatus('$status'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.articleReload),
            ),
          ],
        ),
      ),
    );
  }
}
