import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings_arrival.dart';
import 'warning_notification_scope.dart';

/// The [WarningNotificationScope] for the settings screen.
///
/// Only for showing and changing it. What announces a warning reads the
/// store itself, so that the open app and the background worker cannot go
/// by two different answers.
class WarningNotificationScopeController
    extends Notifier<WarningNotificationScope> {
  /// Counts the choices made here, so that a slow read that began before
  /// one does not put the old value back on the screen.
  var _choices = 0;

  @override
  WarningNotificationScope build() {
    ref.listen(settingsArrivalProvider, (_, _) => unawaited(_load()));
    unawaited(_load());
    return const WarningNotificationScope();
  }

  Future<void> _load() async {
    final before = _choices;
    final stored = await const WarningNotificationScopeStore().load();
    if (!ref.mounted || before != _choices) return;
    state = stored;
  }

  Future<void> choose(WarningNotificationScope scope) async {
    _choices++;
    state = scope;
    await const WarningNotificationScopeStore().save(scope);
  }
}

final warningNotificationScopeProvider =
    NotifierProvider<
      WarningNotificationScopeController,
      WarningNotificationScope
    >(WarningNotificationScopeController.new);
