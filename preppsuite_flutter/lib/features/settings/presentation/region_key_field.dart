import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../warnings/application/dwd_areas_provider.dart';
import '../../warnings/application/region_key_input.dart';
import '../../warnings/application/region_place_search.dart';
import '../../warnings/application/warning_region_filter.dart'
    show isGermanRegionKey;

/// The field a region key is typed into, the same in all three places
/// that ask for one: the household setup, "Meine Region" and "Weitere
/// Orte" (#433).
///
/// They used to be three fields with two rules: setup and "Meine Region"
/// took five or twelve digits, "Weitere Orte" only five, and none of
/// them a key written the way it is printed, nor a place's name. What is
/// typed is read by [readRegionKey]; what the caller stores is its
/// district. Letters search the DWD's table instead ([RegionPlaceSearch]),
/// and picking a suggestion puts its key into the field. Under it,
/// [RegionKeyInfo] says what the key is and where to look one up.
class RegionKeyField extends StatefulWidget {
  const RegionKeyField({
    super.key,
    required this.controller,
    required this.labelText,
    this.helperText,
    this.errorText,
    this.validator,
    this.onChanged,
    this.onPicked,
  });

  final TextEditingController controller;
  final String labelText;
  final String? helperText;

  /// An error the caller found on saving; shown until it clears it.
  final String? errorText;

  /// For a field inside a [Form].
  final FormFieldValidator<String>? validator;

  /// Called on every edit, also a picked suggestion, so the caller can
  /// clear [errorText].
  final ValueChanged<String>? onChanged;

  /// Called after a suggestion has put its key into the field.
  final ValueChanged<RegionPlace>? onPicked;

  @override
  State<RegionKeyField> createState() => _RegionKeyFieldState();
}

class _RegionKeyFieldState extends State<RegionKeyField> {
  final _field = GlobalKey<FormFieldState<String>>();

  void _pick(RegionPlace place) {
    final key = place.districtKey;
    widget.controller.value = TextEditingValue(
      text: key,
      selection: TextSelection.collapsed(offset: key.length),
    );
    // A form's "pick a place" stays until it is checked again; with a
    // place picked, it is answered.
    if (_field.currentState?.hasError ?? false) {
      _field.currentState!.validate();
    }
    widget.onChanged?.call(key);
    widget.onPicked?.call(place);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final controller = widget.controller;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: _field,
          controller: controller,
          decoration: InputDecoration(
            labelText: widget.labelText,
            helperText: widget.helperText,
            hintText: l10n.regionKeyHint,
            helperMaxLines: 3,
            errorMaxLines: 3,
          ),
          forceErrorText: widget.errorText,
          validator: widget.validator,
          // Letters as well as digits: a place's name is typed here too.
          keyboardType: TextInputType.text,
          textCapitalization: TextCapitalization.words,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: widget.onChanged,
        ),
        const SizedBox(height: 8),
        // Follows the field while it is typed: the point of naming the
        // district at all is that the person sees they have the right
        // place before saving.
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) => isPlaceNameInput(controller.text)
              ? RegionPlaceSuggestions(
                  query: controller.text,
                  l10n: l10n,
                  onPicked: _pick,
                )
              : RegionKeyPreview(regionKey: controller.text, l10n: l10n),
        ),
        const RegionKeyInfo(),
      ],
    );
  }
}

/// Opens a page in the browser; replaced in tests.
final registerLauncherProvider = Provider<Future<bool> Function(Uri uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// What a Regionalschlüssel is, and where anyone can look one up (#433).
///
/// Folded away under the field until asked for: the field is in a dialog
/// on a telephone, and most people never need it. Opened, it says that
/// the warnings go by the district, that Hamburg's and Berlin's Bezirke
/// have the city's key, and links to the official municipality directory
/// of the statistical offices of the Bund and the Länder, where a person
/// searches a municipality by name and sees its key. The app fetches
/// nothing there; the page opens in the browser on a tap, and the button
/// names the address, so nobody has to trust a label.
class RegionKeyInfo extends ConsumerStatefulWidget {
  const RegionKeyInfo({super.key});

  static final Uri register = Uri.https(
    'www.statistikportal.de',
    '/de/gemeindeverzeichnis',
  );

  /// The address as it reads, without the scheme.
  static String get shownRegister => 'statistikportal.de${register.path}';

  @override
  ConsumerState<RegionKeyInfo> createState() => _RegionKeyInfoState();
}

class _RegionKeyInfoState extends ConsumerState<RegionKeyInfo> {
  bool _open = false;
  bool _failed = false;

  Future<void> _openRegister() async {
    final launch = ref.read(registerLauncherProvider);
    bool opened;
    try {
      opened = await launch(RegionKeyInfo.register);
    } on Object {
      opened = false;
    }
    if (mounted) setState(() => _failed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          expanded: _open,
          child: TextButton.icon(
            onPressed: () => setState(() => _open = !_open),
            icon: Icon(_open ? Icons.expand_less : Icons.info_outline),
            label: Text(l10n.regionKeyInfoButton),
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.regionKeyInfoBody, style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
                Text(
                  l10n.regionKeyInfoRegister,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _openRegister,
                  icon: const Icon(Icons.open_in_new),
                  label: Text(RegionKeyInfo.shownRegister),
                ),
                if (_failed) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.regionKeyRegisterOpenFailed(
                      RegionKeyInfo.shownRegister,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// The places a typed name could mean, each with where it leads.
///
/// Each says the district and the state beside the name: the Kreis
/// Harburg in Niedersachsen and Hamburg-Harburg are both "Harburg", and
/// picking the wrong one brings the warnings for the wrong place.
class RegionPlaceSuggestions extends ConsumerWidget {
  const RegionPlaceSuggestions({
    super.key,
    required this.query,
    required this.l10n,
    required this.onPicked,
  });

  final String query;
  final AppLocalizations l10n;
  final ValueChanged<RegionPlace> onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final areas = ref.watch(dwdAreasProvider).value;
    // Still loading, or the table could not be read: the key can still
    // be typed, and saying "nothing found" would be untrue.
    if (areas == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final places = RegionPlaceSearch.of(areas).search(query);
    if (places.isEmpty) {
      // One letter is too little to search with, and too little to say
      // nothing was found.
      if (withoutKeySeparators(query).length < 2) {
        return const SizedBox.shrink();
      }
      return Semantics(
        liveRegion: true,
        child: Text(l10n.regionSearchNone, style: theme.textTheme.bodySmall),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(l10n.regionSearchPick, style: theme.textTheme.bodySmall),
        ),
        for (final place in places)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            title: Text(place.name),
            subtitle: Text(
              place.isDistrict
                  ? '${place.area} (${place.districtKey})'
                  : '→ ${place.area} (${place.districtKey})',
              semanticsLabel: place.isDistrict
                  ? l10n.regionSuggestionDistrict(place.area, place.districtKey)
                  : l10n.regionSuggestionPartOf(place.area, place.districtKey),
            ),
            onTap: () => onPicked(place),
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
