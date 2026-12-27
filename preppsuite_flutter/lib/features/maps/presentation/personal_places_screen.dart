import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/temporary_files.dart';
import '../../../core/feel.dart';
import '../../../core/number_input.dart';
import '../../../core/bounded_input.dart';
import '../../../core/error_text.dart';
import '../../../core/resource_limits.dart';
import '../../../core/worker_job.dart';

import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../incoming_files/application/incoming_file.dart';
import '../../incoming_files/application/incoming_file_store.dart';
import '../application/personal_place.dart';
import '../application/place_exchange.dart';

/// A compact, device-local situation map directory.
class PersonalPlacesScreen extends StatefulWidget {
  const PersonalPlacesScreen({super.key, required this.places, this.incoming});

  final List<PersonalPlace> places;

  /// A file another app handed over, imported as the screen opens (#533).
  final IncomingFile? incoming;

  @override
  State<PersonalPlacesScreen> createState() => _PersonalPlacesScreenState();
}

class _PersonalPlacesScreenState extends State<PersonalPlacesScreen> {
  static const _store = PersonalPlaceStore();
  late List<PersonalPlace> _places = [...widget.places];

  CancellationToken? _importing;

  @override
  void initState() {
    super.initState();
    PersonalPlaceStore.revision.addListener(_reload);
    if (widget.incoming case final file?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_import(file));
      });
    }
  }

  @override
  void dispose() {
    PersonalPlaceStore.revision.removeListener(_reload);
    _importing?.cancel();
    super.dispose();
  }

  /// Places can come in on a page of their own, opened above this one for
  /// a file from another app.
  Future<void> _reload() async {
    final places = await _store.load();
    if (mounted) setState(() => _places = places);
  }

  Future<void> _edit({PersonalPlace? existing}) async {
    final l10n = AppLocalizations.of(context)!;
    final label = TextEditingController(text: existing?.label ?? '');
    final latitude = TextEditingController(
      text: existing?.latitude.toString() ?? '',
    );
    final longitude = TextEditingController(
      text: existing?.longitude.toString() ?? '',
    );
    final note = TextEditingController(text: existing?.note ?? '');
    String? error;

    final route = DialogRoute<PersonalPlace>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? l10n.mapPlaceAdd : l10n.mapPlaceEdit,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.mapPlacePrivacy,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: label,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: l10n.mapPlaceLabel),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: latitude,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: l10n.mapPlaceLatitude),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: longitude,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.mapPlaceLongitude,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: note,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.mapPlaceNote,
                    hintText: l10n.mapPlaceNoteHint,
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.cancelButton),
            ),
            FilledButton(
              onPressed: () {
                // The app's reading of a typed number, signed (#323).
                final lat = readFiniteNumber(latitude.text);
                final lon = readFiniteNumber(longitude.text);
                if (label.text.trim().isEmpty ||
                    !PersonalPlace.isValidCoordinates(lat, lon)) {
                  setDialogState(() => error = l10n.mapPlaceCoordinatesInvalid);
                  return;
                }
                Navigator.of(dialogContext).pop(
                  PersonalPlace(
                    id: existing?.id ?? const Uuid().v4(),
                    label: label.text.trim(),
                    latitude: lat!,
                    longitude: lon!,
                    note: note.text.trim().isEmpty ? null : note.text.trim(),
                  ),
                );
              },
              child: Text(l10n.saveButton),
            ),
          ],
        ),
      ),
    );
    final result = await Navigator.of(context, rootNavigator: true).push(route);
    // The pop result precedes the closing animation. Its text fields
    // still use these controllers until the route has left the overlay.
    await route.completed;
    label.dispose();
    latitude.dispose();
    longitude.dispose();
    note.dispose();
    if (result == null || !mounted) return;

    try {
      final saved = await _store.update(
        (current) => existing == null
            ? [...current, result]
            : [
                for (final place in current)
                  if (place.id == existing.id) result else place,
              ],
      );
      if (mounted) setState(() => _places = saved);
    } catch (error) {
      if (mounted) _say(describeError(l10n, error));
    }
  }

  Future<void> _delete(PersonalPlace place) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.mapPlaceDeleteConfirm(place.label)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.deleteButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final saved = await _store.update(
        (current) => [
          for (final item in current)
            if (item.id != place.id) item,
        ],
      );
      if (!mounted) return;
      Feel.removed();
      setState(() => _places = saved);
    } catch (error) {
      if (mounted) _say(describeError(l10n, error));
    }
  }

  /// Hands the places to whatever else can read a map.
  ///
  /// Two formats and not one: GPX is what receivers and hiking software
  /// speak, KML what the mapping services do. Which is wanted depends on
  /// where it is going, and this app cannot know.
  Future<void> _export({required bool asGpx}) async {
    final l10n = AppLocalizations.of(context)!;
    if (_places.isEmpty) return;
    try {
      // In the reader's language, like the PDFs (#344), and in the clear,
      // so in a folder the next start and the household's deletion empty
      // (#325).
      final name = '${l10n.mapPlacesFileName}.${asGpx ? 'gpx' : 'kml'}';
      final file = await const ShareStaging().file(name);
      await file.writeAsString(
        asGpx ? placesToGpx(_places) : placesToKml(_places),
        flush: true,
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType: asGpx
                  ? 'application/gpx+xml'
                  : 'application/vnd.google-earth.kml+xml',
            ),
          ],
          subject: l10n.mapPlacesTitle,
        ),
      );
    } on Object {
      if (!mounted) return;
      _say(l10n.mapPlacesExportFailed);
    }
  }

  /// The bytes of a file the person picks, or null when they back out.
  Future<Uint8List?> _pick(CancellationToken token) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['gpx', 'kml', 'xml'],
    );
    if (file == null || !mounted || token.cancelled) return null;
    return readBoundedBytes(
      file.readAsByteStream(),
      maxBytes: maxImportBytes,
      declaredLength: file.lengthSync(),
      cancellation: token,
      timeout: const Duration(seconds: 60),
    );
  }

  /// Reads a file somebody else wrote, and says what came of it: one the
  /// person picks, or the one that was handed to the app.
  ///
  /// Merged rather than replaced, and the same file twice adds nothing:
  /// importing twice is what people do when they are not sure it worked.
  Future<void> _import([IncomingFile? incomingFile]) async {
    final l10n = AppLocalizations.of(context)!;
    final token = CancellationToken();
    _importing?.cancel();
    setState(() => _importing = token);
    try {
      final bytes = incomingFile == null
          ? await _pick(token)
          : await readIncomingFile(incomingFile, cancellation: token);
      if (bytes == null || !mounted || token.cancelled) return;
      final incoming = await runInWorker(
        bytes,
        placesFromBytes,
        cancellation: token,
      );
      if (!mounted || token.cancelled) return;
      if (incoming.isEmpty) {
        _say(l10n.mapPlacesImportNothing);
        return;
      }
      var added = 0;
      final merged = await _store.update((current) {
        final merged = mergePlaces(current, incoming);
        added = merged.length - current.length;
        return merged;
      });
      if (!mounted) return;
      setState(() => _places = merged);
      _say(l10n.mapPlacesImported(added));
    } on OperationCancelled {
      // Cancellation leaves the stored places intact.
    } catch (error) {
      if (mounted && !token.cancelled) _say(describeError(l10n, error));
    } finally {
      if (mounted && identical(_importing, token)) {
        setState(() => _importing = null);
      }
    }
  }

  void _say(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_places);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.mapPlacesTitle),
          actions: [
            IconButton(
              onPressed: _importing == null ? _import : null,
              tooltip: l10n.mapPlacesImport,
              icon: const Icon(Icons.file_download_outlined),
            ),
            // A plan that cannot leave the app it was made in is a plan
            // that ends with the app.
            PopupMenuButton<bool>(
              enabled: _places.isNotEmpty,
              tooltip: l10n.mapPlacesExport,
              icon: const Icon(Icons.file_upload_outlined),
              onSelected: (asGpx) => _export(asGpx: asGpx),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: true,
                  child: Text(l10n.mapPlacesExportGpx),
                ),
                PopupMenuItem(
                  value: false,
                  child: Text(l10n.mapPlacesExportKml),
                ),
              ],
            ),
          ],
        ),
        body: _importing != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    TextButton(
                      onPressed: () => _importing?.cancel(),
                      child: Text(l10n.cancelButton),
                    ),
                  ],
                ),
              )
            : _places.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    l10n.mapPlacesEmpty,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(l10n.mapPlacesIntro),
                  const SizedBox(height: 8),
                  for (final place in _places)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.place_outlined),
                        title: Text(place.label),
                        subtitle: Text(
                          [
                            '${place.latitude.toStringAsFixed(5)}, ${place.longitude.toStringAsFixed(5)}',
                            if (place.note != null) place.note!,
                          ].join('\n'),
                        ),
                        isThreeLine: place.note != null,
                        onTap: () => _edit(existing: place),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: l10n.deleteButton,
                          onPressed: () => _delete(place),
                        ),
                      ),
                    ),
                ],
              ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _edit,
          icon: const Icon(Icons.add_location_alt_outlined),
          label: Text(l10n.mapPlaceAdd),
        ),
      ),
    );
  }
}
