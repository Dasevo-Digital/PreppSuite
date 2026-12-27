import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:printing/printing.dart';

import '../../../core/content_swap.dart';
import '../../../core/error_text.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../household/application/meeting_point_places.dart';
import '../../shelters/application/shelter_bearing.dart';
import '../../shelters/application/shelter_l10n.dart';
import '../application/offline_map_coverage.dart';
import '../application/offline_map_providers.dart';
import '../application/paper_map.dart';
import '../application/paper_map_drawing.dart';
import '../application/paper_map_sheet.dart';
import '../application/personal_place.dart';
import '../application/pmtiles_archive.dart';
import '../application/pmtiles_tile_provider.dart';
import 'base_map_layer.dart';
import 'map_download_screen.dart';
import 'place_picker_screen.dart';

/// How much of a sheet the archive has, asked once for each sheet.
final _coverageProvider = FutureProvider.autoDispose
    .family<
      OfflineMapCoverage,
      ({
        PmTilesArchive archive,
        double west,
        double south,
        double east,
        double north,
        int zoom,
      })
    >(
      (ref, sheet) => offlineMapCoverage(
        sheet.archive,
        west: sheet.west,
        south: sheet.south,
        east: sheet.east,
        north: sheet.north,
        zoom: sheet.zoom,
      ),
    );

/// The map around one place on a sheet of paper (#529).
///
/// Everything is made here from the archive on this device. The places are
/// the ones the app keeps on the device only; a sheet shows them to whoever
/// holds it, and that is said above the button, not after it.
class PaperMapScreen extends ConsumerStatefulWidget {
  const PaperMapScreen({
    super.key,
    this.centre,
    this.printSheet = _systemPrint,
    this.places = const PersonalPlaceStore(),
  });

  /// The map's centre, where this is opened from the map.
  final LatLng? centre;

  /// Hands the sheet to the system's print dialogue; replaced in tests.
  final Future<void> Function(LayoutCallback build, String title) printSheet;

  /// Only ever passed by tests.
  @visibleForTesting
  final PersonalPlaceStore places;

  static Future<void> _systemPrint(LayoutCallback build, String title) =>
      Printing.layoutPdf(
        onLayout: build,
        name: title,
        format: PdfPageFormat.a4,
      );

  @override
  ConsumerState<PaperMapScreen> createState() => _PaperMapScreenState();
}

class _PaperMapScreenState extends ConsumerState<PaperMapScreen> {
  List<PersonalPlace>? _places;

  /// What gets a number, by id.
  final _numbered = <String>{};

  /// The place in the middle, by id. Null for [_point].
  String? _centreId;
  late LatLng? _point = widget.centre;
  var _picked = false;

  var _scale = PaperMapScale.district;
  var _working = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final places = await widget.places.load();
    if (!mounted) return;
    final meeting = {for (final point in MeetingPoint.values) point.placeId};
    setState(() {
      _places = places;
      // The meeting points are what the sheet is for. Any other place is
      // printed only when somebody says so.
      _numbered.addAll([
        for (final place in places)
          if (meeting.contains(place.id)) place.id,
      ]);
      if (_point == null) {
        _centreId =
            places
                .where((place) => meeting.contains(place.id))
                .firstOrNull
                ?.id ??
            places.firstOrNull?.id;
        if (_centreId case final id?) _numbered.add(id);
      }
    });
  }

  Future<void> _pick(AppLocalizations l10n) async {
    final chosen = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) =>
            PlacePickerScreen(title: l10n.paperMapCentre, initial: _point),
      ),
    );
    if (chosen == null || !mounted) return;
    setState(() {
      _point = chosen;
      _picked = true;
      _centreId = null;
    });
  }

  Future<void> _print(
    AppLocalizations l10n,
    OfflineMapState map,
    PaperMapFrame frame,
    List<PersonalPlace> numbered,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _working = true);
    try {
      final at = [
        for (final place in numbered) LatLng(place.latitude, place.longitude),
      ];
      final centre = numbered.where((place) => place.id == _centreId);
      final wording = PaperMapWording(
        // Only a name that is on the sheet anyway.
        title: centre.isEmpty
            ? l10n.paperMapSheetTitle
            : l10n.paperMapSheetTitleAround(centre.first.label),
        createdOn: l10n.pdfGeneratedOn(
          DateFormat.yMMMMd(l10n.localeName).format(DateTime.now()),
        ),
        places: [
          for (final (index, place) in numbered.indexed)
            frame.contains(at[index])
                ? place.label
                : l10n.paperMapOffSheet(
                    place.label,
                    formatShelterDistance(
                      l10n,
                      distanceMeters(frame.centre, at[index]),
                      bearingFrom(frame.centre, at[index]),
                    ),
                  ),
        ],
        scale: (denominator) => _scaleLine(l10n, denominator),
        scaleBar: _barLabels(PaperScaleBar.on(frame.scale).metres),
        // The address in full: on paper there is no link to follow.
        credit:
            '${offlineMapCredit(l10n, map.credit)} · '
            'openstreetmap.org/copyright',
      );
      // Drawn before the dialogue opens, and once. On iOS the dialogue
      // waits for the page while it is being laid out, and the drawing
      // would run again with every change of paper.
      final picture = await drawPaperMap(
        frame: frame,
        // Paper is white, whatever the app looks like.
        theme: ref.read(mapThemeProvider(Brightness.light)),
        tiles: PmTilesVectorTileProvider(map.archive!),
        cancelled: () => !mounted,
      );
      if (!mounted) return;
      final numbers = placePaperMapNumbers(frame, at);
      await widget.printSheet(
        (format) => buildPaperMapSheet(
          frame: frame,
          picture: picture,
          numbers: numbers,
          wording: wording,
          format: format,
        ),
        // Printers show the name of the job: no place in it.
        l10n.paperMapSheetTitle,
      );
    } on PaperMapCancelled {
      // The screen is gone, and with it whoever wanted the sheet.
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.paperMapFailed)));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  static String _scaleLine(AppLocalizations l10n, int denominator) {
    final figures = NumberFormat.decimalPattern(l10n.localeName);
    return l10n.paperMapSheetScale(
      figures.format(denominator),
      figures.format(denominator / 100),
    );
  }

  static (String, String, String) _barLabels(int metres) => metres < 1000
      ? ('0', '${metres ~/ 2}', '$metres m')
      : ('0', '${metres ~/ 2000}', '${metres ~/ 1000} km');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final map = ref.watch(offlineMapProvider);
    final places = _places;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.paperMapTitle)),
      body: ContentSwap(
        child: switch (map) {
          AsyncValue(:final value?) when places != null =>
            value.archive == null
                ? _withoutMap(l10n, l10n.paperMapNoMap)
                : mayBePrinted(value.credit)
                ? _form(l10n, value, value.archive!, places)
                : _withoutMap(l10n, l10n.paperMapNotPrintable),
          AsyncValue(:final error?) => Center(
            child: Text(describeError(l10n, error)),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _downloadButton(AppLocalizations l10n) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: OutlinedButton.icon(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const MapDownloadScreen()),
      ),
      icon: const Icon(Icons.cloud_download_outlined),
      label: Text(l10n.mapDownloadAction),
    ),
  );

  /// Why there is no sheet, and where to get a map that makes one.
  Widget _withoutMap(AppLocalizations l10n, String reason) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(l10n.paperMapIntro),
      const SizedBox(height: 16),
      _Notice(icon: Icons.map_outlined, text: reason),
      const SizedBox(height: 8),
      _downloadButton(l10n),
    ],
  );

  Widget _form(
    AppLocalizations l10n,
    OfflineMapState map,
    PmTilesArchive archive,
    List<PersonalPlace> places,
  ) {
    final theme = Theme.of(context);
    final centrePlace = places
        .where((place) => place.id == _centreId)
        .firstOrNull;
    final centre = centrePlace == null
        ? _point
        : LatLng(centrePlace.latitude, centrePlace.longitude);
    final numbered = [
      for (final place in places)
        if (_numbered.contains(place.id)) place,
    ];
    final full = numbered.length >= paperMapMaxPlaces;

    final frame = centre == null
        ? null
        : PaperMapFrame(
            centre: centre,
            scale: _scale,
            widthMm: paperMapSheetWidth,
            heightMm: paperMapHeight(numbered.length),
          );
    final header = archive.header;
    OfflineMapCoverage? coverage;
    if (frame != null) {
      final bounds = frame.bounds;
      coverage = ref
          .watch(
            _coverageProvider((
              archive: archive,
              west: bounds.west,
              south: bounds.south,
              east: bounds.east,
              north: bounds.north,
              zoom: frame.tileZoom(
                minZoom: header.minZoom,
                maxZoom: header.maxZoom,
              ),
            )),
          )
          .value;
    }
    final kilometres = NumberFormat.decimalPatternDigits(
      locale: l10n.localeName,
      decimalDigits: 1,
    );
    final figures = NumberFormat.decimalPattern(l10n.localeName);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text(l10n.paperMapIntro),
        const SizedBox(height: 20),
        if (places.isNotEmpty || _point != null)
          DropdownButtonFormField<String>(
            // Rebuilt when the choice came from the map and not from here.
            key: ValueKey('$_centreId $_point'),
            initialValue: _centreId ?? '',
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.paperMapCentre,
              border: const OutlineInputBorder(),
            ),
            items: [
              if (_point != null)
                DropdownMenuItem(
                  value: '',
                  child: Text(
                    _picked ? l10n.paperMapPicked : l10n.nearbyMapCentre,
                  ),
                ),
              for (final place in places)
                DropdownMenuItem(
                  value: place.id,
                  child: Text(place.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: _working
                ? null
                : (id) => setState(() {
                    _centreId = id == '' ? null : id;
                    if (_centreId case final id?
                        when _numbered.length < paperMapMaxPlaces) {
                      _numbered.add(id);
                    }
                  }),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: _working ? null : () => _pick(l10n),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: Text(l10n.paperMapPick),
          ),
        ),
        const SizedBox(height: 12),
        Text(l10n.paperMapScale, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final scale in PaperMapScale.values)
              ChoiceChip(
                label: Text(
                  '${switch (scale) {
                    PaperMapScale.onFoot => l10n.paperMapScaleOnFoot,
                    PaperMapScale.district => l10n.paperMapScaleDistrict,
                    PaperMapScale.surroundings => l10n.paperMapScaleSurroundings,
                  }} · 1:${figures.format(scale.denominator)}',
                ),
                selected: _scale == scale,
                onSelected: _working
                    ? null
                    : (_) => setState(() => _scale = scale),
              ),
          ],
        ),
        if (frame != null) ...[
          const SizedBox(height: 4),
          Text(
            l10n.paperMapCovers(
              kilometres.format(frame.widthKm),
              kilometres.format(frame.heightKm),
            ),
            style: theme.textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 20),
        Text(l10n.paperMapPlaces, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        if (places.isEmpty)
          Text(l10n.paperMapPlacesNone)
        else
          for (final place in places)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(place.label),
              value: _numbered.contains(place.id),
              onChanged: _working || (full && !_numbered.contains(place.id))
                  ? null
                  : (on) => setState(
                      () => on!
                          ? _numbered.add(place.id)
                          : _numbered.remove(place.id),
                    ),
            ),
        if (full)
          Text(
            l10n.paperMapPlacesFull(paperMapMaxPlaces),
            style: theme.textTheme.bodySmall,
          ),
        const SizedBox(height: 16),
        _Notice(icon: Icons.visibility_outlined, text: l10n.paperMapPrivacy),
        if (frame == null)
          _Notice(
            icon: Icons.place_outlined,
            text: l10n.paperMapCentreMissing,
          ),
        if (coverage != null && coverage.isMissing) ...[
          _Notice(icon: Icons.map_outlined, text: l10n.paperMapNotCovered),
          _downloadButton(l10n),
        ] else if (coverage != null && coverage.isPartial)
          _Notice(icon: Icons.map_outlined, text: l10n.paperMapPartly)
        else if (frame != null && frame.isCoarse(header.maxZoom))
          _Notice(icon: Icons.map_outlined, text: l10n.paperMapCoarse),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _working || frame == null || (coverage?.isMissing ?? false)
              ? null
              : () => _print(l10n, map, frame, numbered),
          icon: _working
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.print_outlined),
          label: Text(_working ? l10n.paperMapDrawing : l10n.paperMapPrint),
        ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(leading: Icon(icon), title: Text(text)),
  );
}
