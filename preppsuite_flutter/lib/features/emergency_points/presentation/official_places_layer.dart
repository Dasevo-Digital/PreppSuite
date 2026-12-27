import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../application/official_registers.dart';

/// The authority's meeting points on the main map (#530).
///
/// A register is a whole country, and at a zoom that shows one its three
/// thousand marks would cover the map they are drawn on. They appear once
/// the view is down to a town and its surroundings.
class OfficialPlacesLayer extends StatelessWidget {
  const OfficialPlacesLayer({
    super.key,
    required this.places,
    required this.onTap,
  });

  /// The zoom from which the points are drawn.
  static const minZoom = 11.0;

  final List<OfficialPlace> places;
  final ValueChanged<OfficialPlace> onTap;

  @override
  Widget build(BuildContext context) {
    if (MapCamera.of(context).zoom < minZoom) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final bounds = MapCamera.of(context).visibleBounds;
    return MarkerLayer(
      markers: [
        for (final place in places)
          if (bounds.contains(LatLng(place.latitude, place.longitude)))
            Marker(
              point: LatLng(place.latitude, place.longitude),
              width: 30,
              height: 30,
              child: Semantics(
                button: true,
                label:
                    place.name ??
                    place.address ??
                    l10n.officialMeetingPointUnnamed,
                child: GestureDetector(
                  onTap: () => onTap(place),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xFFEF6C00),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.info, size: 17, color: Colors.white),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
