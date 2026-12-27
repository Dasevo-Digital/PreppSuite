import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../household/application/swedish_counties.dart';

/// The county of a Swedish household, or all of Sweden (#531).
///
/// What the regional key is in Germany. A list to pick from, because there
/// are only 21 of them, in the order Swedish sorts them.
class SwedishCountyField extends StatelessWidget {
  const SwedishCountyField({
    super.key,
    required this.county,
    required this.onChanged,
  });

  final SwedishCounty? county;
  final ValueChanged<SwedishCounty?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DropdownButtonFormField<SwedishCounty?>(
      isExpanded: true,
      initialValue: county,
      decoration: InputDecoration(
        labelText: l10n.swedishCountyLabel,
        helperText: l10n.swedishCountyHelper,
        helperMaxLines: 3,
      ),
      items: [
        DropdownMenuItem(child: Text(l10n.swedishCountyAll)),
        for (final county in _sorted)
          DropdownMenuItem(value: county, child: Text(county.name)),
      ],
      onChanged: onChanged,
    );
  }

  static final _sorted = [...swedishCounties]
    ..sort((a, b) => _order(a.name).compareTo(_order(b.name)));

  // Å, Ä and Ö come after Z there, in this order.
  static String _order(String name) => name
      .toLowerCase()
      .replaceAll('å', '{a')
      .replaceAll('ä', '{b')
      .replaceAll('ö', '{c');
}
