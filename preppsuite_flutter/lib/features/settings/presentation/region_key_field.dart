import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../warnings/application/dwd_areas_provider.dart';
import '../../warnings/application/region_key_input.dart';
import '../../warnings/application/warning_region_filter.dart'
    show isGermanRegionKey;

/// The field a region key is typed into, the same in all three places
/// that ask for one: the household setup, "Meine Region" and "Weitere
/// Orte" (#433).
///
/// They used to be three fields with two rules: setup and "Meine Region"
/// took five or twelve digits, "Weitere Orte" only five, and none of
/// them a key written the way it is printed. What is typed is read by
/// [readRegionKey]; what the caller stores is its district.
class RegionKeyField extends StatelessWidget {
  const RegionKeyField({
    super.key,
    required this.controller,
    required this.labelText,
    this.helperText,
    this.errorText,
    this.validator,
    this.onChanged,
  });

  final TextEditingController controller;
  final String labelText;
  final String? helperText;

  /// An error the caller found on saving; shown until it clears it.
  final String? errorText;

  /// For a field inside a [Form].
  final FormFieldValidator<String>? validator;

  /// Called on every edit, so the caller can clear [errorText].
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: controller,
          decoration: InputDecoration(
            labelText: labelText,
            helperText: helperText,
            helperMaxLines: 3,
            errorMaxLines: 3,
          ),
          forceErrorText: errorText,
          validator: validator,
          keyboardType: TextInputType.number,
          onChanged: onChanged,
        ),
        const SizedBox(height: 8),
        // Follows the field while it is typed: the point of naming the
        // district at all is that the person sees they have the right
        // place before saving.
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) =>
              RegionKeyPreview(regionKey: controller.text, l10n: l10n),
        ),
      ],
    );
  }
}

/// What the key in the field currently names.
///
/// The name appears as soon as there are five digits and stays while the
/// rest of an eight- or twelve-digit key is typed; spaces, dots and
/// dashes in it do not matter (#433).
class RegionKeyPreview extends ConsumerWidget {
  const RegionKeyPreview({
    super.key,
    required this.regionKey,
    required this.l10n,
  });

  final String regionKey;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final district = districtKeyBeingTyped(regionKey);
    if (district == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final described = describeRegionKey(
      ref.watch(dwdAreasProvider).value,
      district,
    );
    // A district the table has not been read for yet is not unknown.
    if (described == null && isGermanRegionKey(district)) {
      return const SizedBox.shrink();
    }

    return Row(
      children: [
        Icon(
          described == null ? Icons.help_outline : Icons.place_outlined,
          size: 18,
          color: described == null
              ? theme.colorScheme.error
              : theme.colorScheme.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            described ?? l10n.settingsRegionUnknownKey,
            style: theme.textTheme.bodySmall?.copyWith(
              color: described == null ? theme.colorScheme.error : null,
            ),
          ),
        ),
      ],
    );
  }
}
