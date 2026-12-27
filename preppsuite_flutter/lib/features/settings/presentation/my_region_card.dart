import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../model/household_profile.dart';
import '../../household/application/household_providers.dart';
import '../../household/application/swedish_counties.dart';
import '../../household/application/warning_feed_countries.dart';
import '../../warnings/application/dwd_areas_provider.dart';
import '../../warnings/application/region_key_input.dart';
import 'region_key_field.dart';
import 'swedish_county_field.dart';

/// The household's own country and region.
///
/// Every "is the caller the owner" check is gone: there is one user, on one
/// device, and nobody to ask permission from.
class MyRegionCard extends ConsumerWidget {
  const MyRegionCard({super.key, required this.profile, required this.l10n});

  final HouseholdProfile profile;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final country = warningFeedCountries.firstWhere(
      (c) => c.code == profile.countryCode,
      orElse: () => WarningFeedCountry(
        profile.countryCode,
        profile.countryCode,
        profile.countryCode,
        profile.countryCode,
      ),
    );
    final countryName = country.nameIn(
      Localizations.localeOf(context).languageCode,
    );

    return Card(
      child: ListTile(
        title: Text(countryName),
        // The key written out, not just printed. `031010000000` is
        // unverifiable — it is exactly as plausible as the key for
        // somewhere else entirely, so somebody checking whether their
        // region is right had nothing to check against. The number stays
        // alongside the name: it is what the BBK endpoint is asked for,
        // and what a person compares against a table if they go looking.
        subtitle: Text(ownRegionTitle(ref, profile, l10n)),
        trailing: IconButton(
          icon: const Icon(Icons.edit_outlined),
          tooltip: l10n.csvImportEditRowTooltip,
          onPressed: () => showDialog<void>(
            context: context,
            builder: (context) => _EditRegionDialog(profile: profile),
          ),
        ),
      ),
    );
  }
}

class _EditRegionDialog extends ConsumerStatefulWidget {
  const _EditRegionDialog({required this.profile});

  final HouseholdProfile profile;

  @override
  ConsumerState<_EditRegionDialog> createState() => _EditRegionDialogState();
}

class _EditRegionDialogState extends ConsumerState<_EditRegionDialog> {
  // A Swedish county is no German key, and the German field would refuse
  // it when the country is changed.
  late final TextEditingController _regionKeyController = TextEditingController(
    text: _county == null ? widget.profile.regionKey ?? '' : '',
  );
  late SwedishCounty? _county = swedishCountyByKey(widget.profile.regionKey);
  late String _countryCode = widget.profile.countryCode;

  /// Set when the field holds something that could never match a
  /// warning. It used to accept anything: five letters passed the
  /// `length >= 5` test the region filter uses, so typing a town's name
  /// switched filtering on and then matched nothing.
  String? _error;

  @override
  void dispose() {
    _regionKeyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final typed = _regionKeyController.text;
    final german = _countryCode == 'DE';

    // Empty clears the region, which is a legitimate choice — it means
    // "show me everything". A key the preview below already marks as
    // unknown is refused too: stored, it hid the warnings for the own
    // district and state (#349).
    final problem = german
        ? regionKeyProblem(typed, l10n: AppLocalizations.of(context)!)
        : null;
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    // What is stored is the district (#433), the one part of any key the
    // warnings go by. A stored key of the same district stays as it was,
    // so saving without a change changes nothing.
    final stored = widget.profile.regionKey;
    final district = german ? readRegionKey(typed).district : null;
    final region = _countryCode == 'SE'
        ? _county?.key ?? ''
        : district == null
        ? typed.trim()
        : (stored != null && districtKeyBeingTyped(stored) == district
              ? stored
              : district);

    await ref
        .read(householdProfileProvider.notifier)
        .save(
          widget.profile.copyWith(
            countryCode: _countryCode,
            regionKey: region.isEmpty ? null : region,
            clearRegionKey: region.isEmpty,
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(l10n.settingsMyRegionTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _countryCode,
              decoration: InputDecoration(labelText: l10n.countryLabel),
              items: [
                for (final country in warningFeedCountries)
                  DropdownMenuItem(
                    value: country.code,
                    child: Text(
                      country.nameIn(
                        Localizations.localeOf(context).languageCode,
                      ),
                    ),
                  ),
              ],
              onChanged: (value) =>
                  setState(() => _countryCode = value ?? _countryCode),
            ),
            if (_countryCode == 'DE') ...[
              const SizedBox(height: 16),
              RegionKeyField(
                controller: _regionKeyController,
                labelText: l10n.regionKeyLabel,
                helperText: l10n.regionKeyHelper,
                errorText: _error,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
            ],
            if (_countryCode == 'SE') ...[
              const SizedBox(height: 16),
              SwedishCountyField(
                county: _county,
                onChanged: (county) => _county = county,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.saveButton)),
      ],
    );
  }
}

AppLocalizations l10nOf(BuildContext context) => AppLocalizations.of(context)!;

/// The household's own warning region in words, or that there is none.
String ownRegionTitle(
  WidgetRef ref,
  HouseholdProfile profile,
  AppLocalizations l10n,
) {
  final key = profile.regionKey;
  if (profile.countryCode == 'SE') {
    return swedishCountyByKey(key)?.name ?? l10n.swedishCountyAll;
  }
  if (key == null) return l10n.settingsNoRegionSet;

  final described = describeRegionKey(
    ref.watch(dwdAreasProvider).value,
    key,
  );
  // While the table is still loading, and for a key it does not know.
  // The second case is worth saying rather than passing over: a key
  // that names no district matches no warning either.
  return described == null
      ? '$key — ${l10n.settingsRegionUnknownKey}'
      : '$described ($key)';
}
