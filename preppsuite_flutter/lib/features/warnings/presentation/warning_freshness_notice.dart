import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../application/warning_freshness.dart';

/// "Stand: heute 14:32" while the warnings are current, and a card that
/// cannot be missed once they are not (#138).
class WarningFreshnessNotice extends StatelessWidget {
  const WarningFreshnessNotice({
    super.key,
    required this.freshness,
    required this.at,
    required this.now,
    this.clockBehind = false,
    this.onRetry,
  });

  final WarningFreshness freshness;
  final DateTime? at;
  final DateTime now;

  /// Whether [at] lies ahead of the clock (#494).
  final bool clockBehind;

  /// Asks the feeds again, from the card that says they are out of date
  /// (#178). Null while a fetch is already under way.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final at = this.at;
    if (freshness == WarningFreshness.current && at != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          l10n.warningsUpdatedAt(formatWarningTime(l10n, at, now)),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    final colours = theme.colorScheme;
    return Card(
      color: colours.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.cloud_off_outlined, color: colours.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.warningsStaleTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colours.onErrorContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    at == null
                        ? l10n.warningsNeverBody
                        : clockBehind
                        ? l10n.warningsClockBody(
                            // With its day, unless that is the poll's.
                            formatWarningTime(l10n, now, at),
                            formatWarningTime(l10n, at, now),
                          )
                        : l10n.warningsStaleBody(
                            formatWarningTime(l10n, at, now),
                          ),
                    style: TextStyle(color: colours.onErrorContainer),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: colours.onErrorContainer,
                      ),
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: Text(l10n.warningsRefreshShort),
                    ),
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
