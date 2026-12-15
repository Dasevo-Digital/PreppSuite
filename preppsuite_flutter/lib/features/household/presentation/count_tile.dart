import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

/// One head count with a minus and a plus.
///
/// Shared between setting a household up and editing it later, on purpose.
/// These four numbers — adults, children, dogs, cats — are the whole input
/// to the supply calculation, and the app has already had the bug that
/// comes from asking for them in two places: the inventory screen used to
/// keep a person count of its own, and the two drifted apart.
class CountTile extends StatelessWidget {
  const CountTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    this.minimum = 0,
  });

  final IconData icon;
  final String label;
  final int value;

  /// One for the adults — a household with nobody in it has nothing to
  /// plan for. Zero for everyone else.
  final int minimum;

  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final numberStyle = theme.textTheme.titleMedium;

    final stepper = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          tooltip: l10n.stepperDecrease(label),
          onPressed: value > minimum ? () => onChanged(value - 1) : null,
        ),
        Text(
          '$value',
          style: numberStyle,
          semanticsLabel: l10n.stepperValue(label, value),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          tooltip: l10n.stepperIncrease(label),
          onPressed: () => onChanged(value + 1),
        ),
      ],
    );

    // At twice the font size on a phone, the minus, the number and the
    // plus left the label so little room that "Erwachsene" broke in the
    // middle of the word (#344). Where the label's longest word does not
    // fit beside them, they go beneath it instead.
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        double widthOf(String text, TextStyle? style) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: Directionality.of(context),
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width;
        }

        final longestWord = label
            .split(RegExp(r'\s+'))
            .map((word) => widthOf(word, theme.textTheme.bodyLarge))
            .fold<double>(0, (a, b) => a > b ? a : b);
        // The list tile's padding and gaps, the icon and the two buttons.
        const around = 16 + 24 + 24 + 16 + 16 + 2 * 48;
        final beside =
            !constraints.hasBoundedWidth ||
            longestWord + widthOf('$value', numberStyle) + around <=
                constraints.maxWidth;

        return ListTile(
          leading: Icon(icon),
          title: Text(label),
          subtitle: beside
              ? null
              : Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: stepper,
                ),
          trailing: beside ? stepper : null,
        );
      },
    );
  }
}
