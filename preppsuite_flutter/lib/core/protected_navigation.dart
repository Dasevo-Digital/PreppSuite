import 'package:flutter/material.dart';

import 'selectable_everywhere.dart';

/// Keeps a protected navigator out of sight, input and semantics while a
/// gate is closed. Its routes survive a relock, but are not built at all
/// before the first successful opening. Public help has its own navigator.
class ProtectedNavigation extends StatefulWidget {
  const ProtectedNavigation({
    super.key,
    required this.child,
    required this.gate,
    this.gateNavigatorKey,
  });

  final Widget child;
  final Widget? gate;
  final GlobalKey<NavigatorState>? gateNavigatorKey;

  @override
  State<ProtectedNavigation> createState() => _ProtectedNavigationState();
}

class _ProtectedNavigationState extends State<ProtectedNavigation> {
  bool _opened = false;
  final _heroes = HeroController();

  @override
  void dispose() {
    _heroes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gate = widget.gate;
    final closed = gate != null;
    if (!closed) _opened = true;
    // Behind an outer gate that is closed, this one being open is not
    // enough.
    final open = !closed && ProtectedSurface.isOpen(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: closed,
          child: ExcludeFocus(
            excluding: closed,
            child: TickerMode(
              enabled: !closed,
              child: ProtectedSurface._(
                open: open,
                child: _opened ? widget.child : const SizedBox.shrink(),
              ),
            ),
          ),
        ),
        if (gate != null)
          SelectableEverywhere(
            child: HeroControllerScope(
              controller: _heroes,
              child: Navigator(
                key: widget.gateNavigatorKey,
                pages: [
                  // No PopScope: the only page of its navigator cannot be
                  // popped anyway, and refusing made system back "handled"
                  // with nothing done (#224).
                  MaterialPage<void>(
                    key: const ValueKey('closed-gate'),
                    child: gate,
                  ),
                ],
                onDidRemovePage: (_) {},
              ),
            ),
          ),
      ],
    );
  }
}

/// Tells what lies behind the gates whether they are open.
///
/// Routes survive a relock, and so does everything mounted in them. What
/// is asked for from outside the window, by the menu bar or by a file
/// handed to the app, must wait for this rather than run behind the lock.
class ProtectedSurface extends InheritedWidget {
  const ProtectedSurface._({required this.open, required super.child});

  @visibleForTesting
  const ProtectedSurface.test({
    super.key,
    required this.open,
    required super.child,
  });

  final bool open;

  /// True without any gate above: nothing is protected there.
  static bool isOpen(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ProtectedSurface>()?.open ??
      true;

  @override
  bool updateShouldNotify(ProtectedSurface oldWidget) => open != oldWidget.open;
}
