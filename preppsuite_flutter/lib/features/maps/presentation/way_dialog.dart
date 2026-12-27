import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/compass.dart';
import '../../../core/content_swap.dart';
import '../../../core/error_text.dart';
import '../../../core/geolocation_service.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../shelters/application/shelter_bearing.dart';
import '../../shelters/application/shelter_l10n.dart';
import '../application/readable_position.dart';
import 'map_screen.dart';

/// Opens "how far, which way" to a place, from wherever the device is
/// (#204, #532).
class WayButton extends StatelessWidget {
  const WayButton({
    super.key,
    required this.label,
    required this.target,
    this.geolocation,
    this.compass = const CompassService(),
  });

  final String label;
  final LatLng target;

  /// Injectable for tests.
  final GeolocationService? geolocation;
  final CompassService compass;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context)!.meetingPlaceWay,
    icon: const Icon(Icons.near_me_outlined),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (_) => _WayDialog(
        label: label,
        target: target,
        geolocation: geolocation,
        compass: compass,
      ),
    ),
  );
}

/// How far and which way a place is. Satellites and the place on this
/// device are all it needs; no network. On a phone with a compass an arrow
/// points there and turns with the phone.
class _WayDialog extends StatefulWidget {
  const _WayDialog({
    required this.label,
    required this.target,
    required this.compass,
    this.geolocation,
  });

  final String label;
  final LatLng target;
  final GeolocationService? geolocation;
  final CompassService compass;

  @override
  State<_WayDialog> createState() => _WayDialogState();
}

class _WayDialogState extends State<_WayDialog> {
  late final _geolocation = widget.geolocation ?? GeolocationService();
  late final AppLifecycleListener _lifecycle;

  /// The fix everything is measured from. Said when it is old (#390): the
  /// device hands over its last known position when it gets no fresh one,
  /// and "300 m north-east" from where somebody was yesterday is a wrong
  /// direction, not a rough one.
  ReadablePosition? _from;
  Object? _error;

  /// From the start: the dialog measures as it opens.
  var _measuring = true;

  /// The way somebody is walking, where there is an arrow to keep right.
  StreamSubscription<ReadablePosition>? _following;

  /// Fires when [_from] has become old while the dialog stood open.
  Timer? _ageing;
  var _hidden = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _hidden = true;
        _stopFollowing();
      },
      onShow: () {
        _hidden = false;
        _follow();
      },
    );
    unawaited(_measure());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _stopFollowing();
    _ageing?.cancel();
    if (widget.geolocation == null) _geolocation.close();
    super.dispose();
  }

  void _follow() {
    if (!mayHaveCompass || _hidden || _from == null || _following != null) {
      return;
    }
    _following = _geolocation.followFix().listen((fix) {
      // The stream may begin with a position older than the one there is.
      final (before, now) = (_from?.takenAt, fix.takenAt);
      if (before != null && (now == null || now.isBefore(before))) return;
      _error = null;
      _take(fix);
    });
  }

  void _take(ReadablePosition fix) {
    setState(() => _from = fix);
    _ageing?.cancel();
    _ageing = Timer(
      ReadablePosition.staleAfter + const Duration(seconds: 1),
      () => setState(() {}),
    );
  }

  void _stopFollowing() {
    unawaited(_following?.cancel());
    _following = null;
  }

  /// Measures again, from the button a stale fix or a failure offers.
  void _again() {
    setState(() {
      _measuring = true;
      _error = null;
    });
    unawaited(_measure());
  }

  Future<void> _measure() async {
    try {
      final fix = await _geolocation.getCurrentFix();
      if (!mounted) return;
      _take(fix);
      _follow();
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _measuring = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final error = _measuring ? null : _error;
    final from = _measuring ? null : _from;
    final now = DateTime.now();
    final here = from == null ? null : LatLng(from.latitude, from.longitude);
    final metres = here == null ? 0.0 : distanceMeters(here, widget.target);
    final staleAt = error == null && from != null && from.isStaleAt(now)
        ? from.takenAtLabel(l10n.localeName, now)
        : null;
    final accuracy = from?.accuracyMetres;

    // Scrolls: at twice the font size the distance, the note on an old
    // fix and the coordinates do not fit a small phone (#344).
    return AlertDialog(
      scrollable: true,
      title: Text(widget.label),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (error != null)
            Text(describeError(l10n, error))
          else if (here != null) ...[
            Text(
              formatShelterDistance(
                l10n,
                metres,
                bearingFrom(here, widget.target),
              ),
              style: theme.textTheme.headlineSmall,
            ),
            Text(l10n.wayStraightLine, style: theme.textTheme.bodySmall),
            if (staleAt != null) ...[
              const SizedBox(height: 8),
              Text(
                l10n.positionStaleWay(staleAt),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ] else if (mayHaveCompass) ...[
              const SizedBox(height: 12),
              // Closer than twice what the position may be off, the arrow
              // could point more than thirty degrees past the place.
              if (accuracy != null && metres < 2 * accuracy)
                Text(l10n.wayTooClose(accuracy.round()))
              else
                _WayArrow(
                  from: here,
                  to: widget.target,
                  fromAccuracy: accuracy ?? 0,
                  compass: widget.compass,
                ),
            ],
          ] else
            Row(
              children: [
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(l10n.meetingPlaceLocating)),
              ],
            ),
          const SizedBox(height: 12),
          SelectableText(
            formatCoordinates(widget.target),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        if (staleAt != null || error != null)
          TextButton(
            onPressed: _again,
            child: Text(l10n.myPositionMeasure),
          ),
        TextButton(
          onPressed: () {
            final navigator = Navigator.of(context)..pop();
            navigator.push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    MapScreen(focus: widget.target, focusLabel: widget.label),
              ),
            );
          },
          child: Text(l10n.meetingPlaceOnMap),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }
}

/// Coordinates as they are read out: five decimals, about a metre, with a
/// point whatever the language -- the form every map and every radio
/// operator takes.
String formatCoordinates(LatLng place) =>
    '${place.latitude.toStringAsFixed(5)}, '
    '${place.longitude.toStringAsFixed(5)}';

enum _Compass { waiting, pointing, inaccurate, missing }

/// An arrow that points at [to] however the phone is turned, or a sentence
/// about why there is none.
///
/// Not an animation (see "Bewegung gibt es nur an den Nahtstellen"): it is
/// drawn where the sensor says, without a tween, like the needle of a
/// compass. Where the system asks for less motion it moves in steps of 15
/// degrees. A screen reader does not hear of it at all: the distance and
/// the direction stand above it in words, and a label that changed with
/// every turn of the wrist would be read over everything else.
class _WayArrow extends StatefulWidget {
  const _WayArrow({
    required this.from,
    required this.to,
    required this.fromAccuracy,
    required this.compass,
  });

  final LatLng from;
  final LatLng to;

  /// How many metres [from] may be off, which turns the arrow as well.
  final double fromAccuracy;
  final CompassService compass;

  @override
  State<_WayArrow> createState() => _WayArrowState();
}

class _WayArrowState extends State<_WayArrow> {
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<CompassReading>? _readings;

  /// Until the next thing is said without a further reading: that the
  /// sensor is no good, or that it is again.
  Timer? _wait;

  var _compass = _Compass.waiting;

  /// Rounded to whole degrees, so that a phone lying still draws nothing.
  var _heading = 0;

  /// How far off the compass may be, in whole degrees.
  var _accuracy = 0;

  @override
  void initState() {
    super.initState();
    // The sensor runs while it is seen, and not in a pocket. What the arrow
    // showed is where the phone was turned then, so it goes with it.
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _stop();
        _become(_Compass.waiting);
      },
      onShow: _start,
    );
    _start();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _stop();
    super.dispose();
  }

  void _start() {
    if (_readings != null) return;
    // A sensor just woken up is unsure of itself for a moment.
    _wait = Timer(
      const Duration(seconds: 2),
      () => _become(_Compass.inaccurate),
    );
    _readings = widget.compass
        .headings(
          latitude: widget.from.latitude,
          longitude: widget.from.longitude,
        )
        .listen(
          _read,
          onError: (Object _) => _become(_Compass.missing),
        );
  }

  void _stop() {
    _wait?.cancel();
    _wait = null;
    unawaited(_readings?.cancel());
    _readings = null;
  }

  void _become(_Compass compass) {
    _wait?.cancel();
    _wait = null;
    if (mounted && compass != _compass) setState(() => _compass = compass);
  }

  void _read(CompassReading reading) {
    final accuracy = reading.accuracy;
    if (!compassCarriesArrow(accuracy, shows: _compass == _Compass.pointing)) {
      // While it wakes up there is no arrow to take away yet.
      if (_compass != _Compass.waiting) _become(_Compass.inaccurate);
      return;
    }
    final heading = reading.degrees.round() % 360;
    final roughly = accuracy!.ceil();
    if (heading != _heading || roughly != _accuracy) {
      setState(() {
        _heading = heading;
        _accuracy = roughly;
      });
    }
    if (_compass == _Compass.inaccurate) {
      // Good for a second on end, or the arrow would flicker while
      // somebody walks past a row of parked cars.
      _wait ??= Timer(
        const Duration(seconds: 1),
        () => _become(_Compass.pointing),
      );
    } else {
      _become(_Compass.pointing);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colours = Theme.of(context).colorScheme;
    final step = MediaQuery.disableAnimationsOf(context) ? 15 : 1;
    final turn =
        ((bearingDegrees(widget.from, widget.to) - _heading) / step).round() *
        step;
    final metres = distanceMeters(widget.from, widget.to);
    final byPosition = metres <= widget.fromAccuracy
        ? 90.0
        : math.asin(widget.fromAccuracy / metres) * 180 / math.pi;
    // Two errors that know nothing of each other, up to the next five.
    final accuracy = math.max(
      5,
      (math.sqrt(_accuracy * _accuracy + byPosition * byPosition) / 5).ceil() *
          5,
    );

    return ContentSwap(
      child: switch (_compass) {
        _Compass.waiting => const SizedBox(
          key: ValueKey(_Compass.waiting),
          height: _arrowSize,
        ),
        _Compass.pointing => ExcludeSemantics(
          key: const ValueKey(_Compass.pointing),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: RepaintBoundary(
                  child: Transform.rotate(
                    angle: turn * math.pi / 180,
                    child: Icon(
                      Icons.navigation,
                      size: _arrowSize,
                      color: colours.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(l10n.wayCompassAccuracy(accuracy)),
            ],
          ),
        ),
        _Compass.inaccurate => Text(
          key: const ValueKey(_Compass.inaccurate),
          l10n.wayCompassInaccurate,
        ),
        _Compass.missing => Text(
          key: const ValueKey(_Compass.missing),
          l10n.wayCompassMissing,
        ),
      },
    );
  }
}

const _arrowSize = 128.0;
