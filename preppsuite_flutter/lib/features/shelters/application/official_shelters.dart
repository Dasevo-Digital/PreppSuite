import 'package:latlong2/latlong.dart';

import '../../emergency_points/application/official_registers.dart';
import 'overpass_shelter_client.dart' show OverpassShelterFeature;
import 'shelter_classification.dart';

/// What [OverpassShelterFeature] calls a bunker that can be the same room
/// as a public shelter. The coast of Norway has thirteen thousand mapped
/// gun emplacements and pillboxes besides, and one of those a street away
/// is a place of its own.
const _shelterTypes = {null, 'bomb_shelter', 'personnel_shelter'};

/// The shelters [found] by the two directories, together with the public
/// ones of Norway's register within [radiusKm] of [center] (#530).
///
/// Where OpenStreetMap has the same one, the authority's entry stands. Two
/// entries of the register stay two, also at one address: they are rooms
/// with a number and a size of their own.
List<ClassifiedShelter> withOfficialShelters(
  List<ClassifiedShelter> found, {
  required OfficialList? official,
  required LatLng? center,
  required double radiusKm,
  required String unnamed,
}) {
  if (official == null || center == null) return found;
  final near = official.near(
    center.latitude,
    center.longitude,
    radiusKm * 1000,
  );
  if (near.isEmpty) return found;
  return [
    for (final place in near)
      ClassifiedShelter(
        id: 'dsb:${place.id}',
        name: place.address ?? unnamed,
        lat: place.latitude,
        lon: place.longitude,
        confidence: ShelterConfidence.official,
        sourceLabel: 'DSB',
        capacity: place.capacity,
      ),
    for (final shelter in found)
      if (!_canBeOfficial(shelter) ||
          !isOfficialPlace(near, shelter.lat, shelter.lon))
        shelter,
  ];
}

bool _canBeOfficial(ClassifiedShelter shelter) =>
    shelter.id.startsWith('osm:') &&
    (shelter.confidence == ShelterConfidence.green ||
        shelter.confidence == ShelterConfidence.yellow &&
            _shelterTypes.contains(shelter.subtitle));
