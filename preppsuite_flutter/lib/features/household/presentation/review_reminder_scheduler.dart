import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notification_service.dart';
import '../../../core/notifications_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/review_here.dart';
import '../application/review_items.dart';
import '../application/review_providers.dart';

/// Keeps one reminder to go through the household's details pending
/// (#486). Draws nothing.
///
/// Also what starts the counting, on every platform: where nothing can be
/// planned the overview says that it is due, and it needs the day as
/// well.
class ReviewReminderScheduler extends ConsumerStatefulWidget {
  const ReviewReminderScheduler({super.key, required this.householdId});

  final String householdId;

  @override
  ConsumerState<ReviewReminderScheduler> createState() =>
      _ReviewReminderSchedulerState();
}

class _ReviewReminderSchedulerState
    extends ConsumerState<ReviewReminderScheduler> {
  /// What was last planned and in which language, so that an edit which
  /// moves nothing does not plan the same morning again. Null until this
  /// start has planned once.
  (DateTime?, String)? _planned;
  var _started = false;

  Future<void> _follow(Review? review) async {
    if (review == null || !mounted) return;
    if (review.since == null) {
      // Comes back here with the day set.
      await const ReviewHereStore().startCounting(DateTime.now());
      return;
    }
    if (!ref.read(notificationsEnabledProvider)) return;
    final fireAt = review.fireAt(DateTime.now());
    final l10n = AppLocalizations.of(context)!;
    final plan = (fireAt, l10n.localeName);
    if (plan == _planned) return;
    _planned = plan;
    if (fireAt == null) {
      await NotificationService.instance.cancelReviewReminder();
      return;
    }
    await NotificationService.instance.scheduleReviewReminder(
      fireAt: fireAt,
      title: l10n.reviewTitle,
      body: l10n.reviewReminderBody,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = reviewProvider(widget.householdId);
    ref.listen(provider, (_, review) => unawaited(_follow(review)));
    if (!_started) {
      _started = true;
      scheduleMicrotask(() {
        if (mounted) unawaited(_follow(ref.read(provider)));
      });
    }
    ref.listen(notificationsEnabledProvider, (previous, next) {
      _planned = null;
      if (next) {
        unawaited(_follow(ref.read(provider)));
      } else if (previous == true) {
        unawaited(NotificationService.instance.cancelReviewReminder());
      }
    });
    return const SizedBox.shrink();
  }
}
