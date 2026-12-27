import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/error_text.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../household/application/household_providers.dart';
import '../application/official_registers.dart';

/// Offers an authority's register of the whole country, and says what is
/// kept of it (#530).
///
/// Only where it is of use: to a household living there, for a place
/// looked at there, and wherever it has been loaded, so that it can be
/// taken off the device again. Nothing is asked for before the tap.
class OfficialRegisterCard extends ConsumerWidget {
  const OfficialRegisterCard({
    super.key,
    required this.register,
    this.places = const [],
  });

  final OfficialRegister register;

  /// The places the screen is about, as latitude and longitude.
  final Iterable<(double, double)> places;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(officialRegisterProvider(register)).value;
    // Until the disk has answered, whether to offer it is not known.
    if (state == null) return const SizedBox.shrink();
    final kept = state.kept;
    final offered = register.offeredTo(
      household: ref.watch(householdProfileProvider).value?.countryCode,
      places: places,
    );
    if (!offered && kept == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final date = DateFormat.yMMMd(l10n.localeName);
    final notifier = ref.read(officialRegisterProvider(register).notifier);
    final swiss = register == OfficialRegister.swissMeetingPoints;
    return Card(
      // Its own space below, so that a screen that shows none has no gap.
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              swiss
                  ? l10n.officialRegisterTitleCh
                  : l10n.officialRegisterTitleNo,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              swiss
                  ? l10n.officialRegisterAboutCh
                  : l10n.officialRegisterAboutNo,
            ),
            const SizedBox(height: 8),
            if (kept == null)
              Text(
                l10n.officialRegisterLoadHint(
                  NumberFormat.decimalPatternDigits(
                    locale: l10n.localeName,
                    decimalDigits: 1,
                  ).format(register.megabytes),
                ),
                style: theme.textTheme.bodySmall,
              )
            else ...[
              Text(
                l10n.officialRegisterKept(
                  kept.places.length,
                  date.format(kept.asOf.toLocal()),
                  date.format(kept.fetchedAt.toLocal()),
                ),
                style: theme.textTheme.bodySmall,
              ),
              Text(
                swiss
                    ? l10n.officialRegisterSourceCh
                    : l10n.officialRegisterSourceNo,
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (state.error case final error?) ...[
              const SizedBox(height: 4),
              Text(
                kept == null
                    ? l10n.officialRegisterFailed
                    : l10n.officialRegisterFailedKept,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
              Text(
                describeError(l10n, error),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 8),
            if (state.fetching)
              const LinearProgressIndicator()
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (kept == null)
                    FilledButton.tonalIcon(
                      onPressed: () => unawaited(notifier.fetch()),
                      icon: const Icon(Icons.download_outlined),
                      label: Text(l10n.officialRegisterLoad),
                    )
                  else ...[
                    TextButton.icon(
                      onPressed: () => unawaited(notifier.fetch()),
                      icon: const Icon(Icons.refresh),
                      label: Text(l10n.officialRegisterReload),
                    ),
                    TextButton.icon(
                      onPressed: () => unawaited(notifier.forget()),
                      icon: const Icon(Icons.delete_outline),
                      label: Text(l10n.officialRegisterRemove),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}
