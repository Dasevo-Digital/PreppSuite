import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/compass.dart';
import '../../../core/geolocation_service.dart';
import '../../maps/application/personal_place.dart';
import '../../maps/presentation/way_dialog.dart';

/// A meeting point's coordinates as they are read out; see
/// [formatCoordinates].
String formatPlaceCoordinates(PersonalPlace place) =>
    formatCoordinates(LatLng(place.latitude, place.longitude));

/// "How far, which way" to a meeting point (#204).
class MeetingPointWayButton extends StatelessWidget {
  const MeetingPointWayButton({
    super.key,
    required this.place,
    this.geolocation,
    this.compass = const CompassService(),
  });

  final PersonalPlace place;

  /// Injectable for tests.
  final GeolocationService? geolocation;
  final CompassService compass;

  @override
  Widget build(BuildContext context) => WayButton(
    label: place.label,
    target: LatLng(place.latitude, place.longitude),
    geolocation: geolocation,
    compass: compass,
  );
}
