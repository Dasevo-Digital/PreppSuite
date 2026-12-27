import 'dart:async' show unawaited;
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../l10n/generated/app_localizations.dart';
import 'protected_navigation.dart';

/// The Dart half of `macos/Runner/AppMenu.swift` (#525): the titles in the
/// app's language, "Settings…" and the edit commands of a Flutter field.
///
/// The menu was the untouched template. It was English whatever the app
/// spoke, Settings had no action, and Paste went to a hidden copy of the
/// text field instead of the field.
class MacMenuBar {
  MacMenuBar._();

  static final instance = MacMenuBar._();

  @visibleForTesting
  static const channel = MethodChannel('preppsuite/menu');

  /// The Mac only; the other platforms have no menu bar.
  static bool get supported => !kIsWeb && Platform.isMacOS;

  VoidCallback? _openSettings;

  void _listen() => channel.setMethodCallHandler((call) async {
    switch (call.method) {
      case 'openSettings':
        _openSettings?.call();
      case 'edit':
        _edit(call.arguments as String?);
    }
  });

  /// What "Settings…" does, or null while it must do nothing. The menu
  /// greys the item out then, and ⌘, with it.
  void _setOpenSettings(VoidCallback? open) {
    final changed = (open == null) != (_openSettings == null);
    _openSettings = open;
    if (changed) _send('setSettingsAvailable', open != null);
  }

  void _setTitles(AppLocalizations l10n) {
    // The native side puts the name in: the test version has its own.
    const app = 'APP_NAME';
    _send('setTitles', {
      'menuAbout': l10n.menuAbout(app),
      'menuSettings': l10n.menuSettings,
      'menuServices': l10n.menuServices,
      'menuHide': l10n.menuHide(app),
      'menuHideOthers': l10n.menuHideOthers,
      'menuShowAll': l10n.menuShowAll,
      'menuQuit': l10n.menuQuit(app),
      'menuEdit': l10n.menuEdit,
      'menuUndo': l10n.menuUndo,
      'menuRedo': l10n.menuRedo,
      'menuCut': l10n.menuCut,
      'menuCopy': l10n.menuCopy,
      'menuPaste': l10n.menuPaste,
      'menuSelectAll': l10n.menuSelectAll,
      'menuSpeech': l10n.menuSpeech,
      'menuStartSpeaking': l10n.menuStartSpeaking,
      'menuStopSpeaking': l10n.menuStopSpeaking,
      'menuView': l10n.menuView,
      'menuEnterFullScreen': l10n.menuEnterFullScreen,
      'menuExitFullScreen': l10n.menuExitFullScreen,
      'menuWindow': l10n.menuWindow,
      'menuMinimize': l10n.menuMinimize,
      'menuZoom': l10n.menuZoom,
      'menuBringAllToFront': l10n.menuBringAllToFront,
      'menuHelp': l10n.menuHelp,
    });
  }

  /// Runs what the shortcut of the same item would have run, on whatever
  /// has the focus: a text field, or text selected on a page. A field that
  /// hides its text refuses to copy it, and beneath a closed app lock
  /// nothing has the focus.
  static void _edit(String? command) {
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused == null) return;
    const cause = SelectionChangedCause.keyboard;
    final intent = switch (command) {
      'undo' => const UndoTextIntent(cause),
      'redo' => const RedoTextIntent(cause),
      'cut' => const CopySelectionTextIntent.cut(cause),
      'copy' => CopySelectionTextIntent.copy,
      'paste' => const PasteTextIntent(cause),
      'selectAll' => const SelectAllTextIntent(cause),
      _ => null,
    };
    if (intent != null) Actions.maybeInvoke(focused, intent);
  }

  static void _send(String method, Object? arguments) => unawaited(
    channel
        .invokeMethod<void>(method, arguments)
        // Nobody on the other end: a widget test on a Mac.
        .onError<MissingPluginException>((_, _) {}),
  );
}

/// Keeps the menu's titles in the app's language. Outside the gates,
/// because a locked app has a menu bar as well.
class MacMenuTitles extends StatefulWidget {
  const MacMenuTitles({super.key, required this.child, this.enabled});

  final Widget child;

  /// Overrides the platform check, for tests.
  @visibleForTesting
  final bool? enabled;

  @override
  State<MacMenuTitles> createState() => _MacMenuTitlesState();
}

class _MacMenuTitlesState extends State<MacMenuTitles> {
  String? _localeName;

  bool get _enabled => widget.enabled ?? MacMenuBar.supported;

  @override
  void initState() {
    super.initState();
    if (_enabled) MacMenuBar.instance._listen();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_enabled) return;
    final l10n = AppLocalizations.of(context)!;
    if (_localeName == l10n.localeName) return;
    _localeName = l10n.localeName;
    MacMenuBar.instance._setTitles(l10n);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Connects "Settings…" while the household is on screen. Draws nothing.
///
/// In the shell, so that there is nothing to open before a household
/// exists, and only while no gate is closed in front of it: a locked app
/// must not open a page behind the lock that is there after it.
class MacMenuSettings extends StatefulWidget {
  const MacMenuSettings({super.key, required this.onOpen, this.enabled});

  final VoidCallback onOpen;

  /// Overrides the platform check, for tests.
  @visibleForTesting
  final bool? enabled;

  @override
  State<MacMenuSettings> createState() => _MacMenuSettingsState();
}

class _MacMenuSettingsState extends State<MacMenuSettings> {
  bool get _enabled => widget.enabled ?? MacMenuBar.supported;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_enabled) return;
    MacMenuBar.instance._setOpenSettings(
      ProtectedSurface.isOpen(context) ? _open : null,
    );
  }

  void _open() {
    if (mounted) widget.onOpen();
  }

  @override
  void dispose() {
    if (_enabled) MacMenuBar.instance._setOpenSettings(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
