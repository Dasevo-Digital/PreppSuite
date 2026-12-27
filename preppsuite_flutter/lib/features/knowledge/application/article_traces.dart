import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/error_log.dart';
import 'article_viewer.dart';

/// Overridden in tests, which have no browser engine.
final articleTracesProvider = Provider<ArticleTraces>(
  (_) => const ArticleTraces(),
);

/// What the browser engine has kept of the articles read in it (#521).
///
/// An archive is public, but which of its articles somebody opened is not,
/// and it says as much as a bookmark does. Until 3.2.0 the engine was
/// allowed to keep every page for an hour and nothing ever emptied it, not
/// even "delete the household". The loopback server forbids it now
/// (`no-store`), which leaves three things to this class: what earlier
/// versions left behind, what the scripts of an archive store themselves,
/// and Windows, where the engine writes a history of its own whatever the
/// server says.
class ArticleTraces {
  const ArticleTraces({this.viewer, this.windowFolder, this.emptyEngine});

  /// All three only for tests; by default what this system has.
  final ArticleViewer? viewer;
  final Future<Directory> Function()? windowFolder;
  final Future<void> Function()? emptyEngine;

  /// Set once the engine has been emptied since the server says `no-store`.
  static const clearedKey = 'articleTracesCleared';

  ArticleViewer get _viewer => viewer ?? articleViewer;

  /// Called at every start, before an article can be opened.
  ///
  /// On Windows the whole folder goes each time: its history names every
  /// article by its title, and there is no way to keep WebView2 from
  /// writing it. Now is when no window can have it open. Where the engine
  /// is embedded, once after the update is enough. Never throws.
  Future<void> clearLeftOver() async {
    try {
      switch (_viewer) {
        case ArticleViewer.window:
          final removed = await _setFolderAside();
          // Up to a few hundred files; the start does not wait for them.
          if (removed != null) unawaited(_delete(removed));
        case ArticleViewer.panel:
          final prefs = await SharedPreferences.getInstance();
          if (prefs.getBool(clearedKey) ?? false) return;
          await _emptyAndNote(prefs);
        case ArticleViewer.builtIn || ArticleViewer.none:
          break;
      }
    } on Object catch (error, stack) {
      // The next start tries again: nothing was noted.
      ErrorLog.instance.record(error, stack, context: 'article traces');
    }
  }

  /// Goes with the household. Never throws: a folder still in use by an
  /// open article window goes at the next start, and so does an engine
  /// that refused, because it is no longer noted as emptied.
  Future<void> clear() async {
    try {
      switch (_viewer) {
        case ArticleViewer.window:
          // The engine's processes outlive a window just closed by a
          // moment and hold their files until they are gone.
          for (var attempt = 0; attempt < 5; attempt++) {
            if (attempt > 0) {
              await Future<void>.delayed(const Duration(milliseconds: 400));
            }
            try {
              final removed = await _setFolderAside();
              if (removed != null) await _delete(removed);
              return;
            } on FileSystemException {
              continue;
            }
          }
        case ArticleViewer.panel:
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(clearedKey);
          await _emptyAndNote(prefs);
        case ArticleViewer.builtIn || ArticleViewer.none:
          break;
      }
    } on Object {
      // See above.
    }
  }

  Future<void> _emptyAndNote(SharedPreferences prefs) async {
    await (emptyEngine ?? _emptySystemEngine)().timeout(
      const Duration(seconds: 10),
    );
    await prefs.setBool(clearedKey, true);
  }

  /// Renames the folder of the article window and returns it, or null when
  /// there is none.
  ///
  /// Renamed before anything in it is deleted, because Windows refuses that
  /// while a single file in it is open. A folder in use, by a window here or
  /// by a second copy of the app, therefore stays whole instead of losing
  /// half its files under a running engine.
  Future<Directory?> _setFolderAside() async {
    final folder = await (windowFolder ?? articleWindowFolder)();
    final aside = Directory('${folder.path}.alt');
    // From a start that ended before it was through.
    if (await aside.exists()) await _delete(aside);
    if (!await folder.exists()) return null;
    return folder.rename(aside.path);
  }

  static Future<void> _delete(Directory folder) async {
    try {
      await folder.delete(recursive: true);
    } on FileSystemException {
      // What is left of it goes at the next start.
    }
  }

  static Future<void> _emptySystemEngine() async {
    if (await _neverUsedOnAndroid()) return;
    final controller = WebViewController();
    Object? failure;
    // Each on its own: what one cannot do is no reason to keep the rest.
    for (final step in [
      controller.clearCache,
      controller.clearLocalStorage,
      () async => WebViewCookieManager().clearCookies(),
    ]) {
      try {
        await step();
      } on Object catch (error) {
        failure ??= error;
      }
    }
    if (failure != null) throw StateError('Not emptied: $failure');
  }

  /// Whether this installation has never shown an article.
  ///
  /// Asking the engine to empty itself starts it, which costs a cheap phone
  /// a noticeable part of a second, on the first screens after installing.
  /// Android's keeps everything in this one folder and creates it first.
  static Future<bool> _neverUsedOnAndroid() async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    final files = await getApplicationSupportDirectory();
    return !await Directory(p.join(files.parent.path, 'app_webview')).exists();
  }
}
