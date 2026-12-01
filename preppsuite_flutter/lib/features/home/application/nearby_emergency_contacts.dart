import 'dart:convert';

import '../../../core/private_preferences.dart';

/// Somebody close by to call when something happens: the neighbour, the
/// doctor round the corner. Typed in by hand on the emergency directory.
class NearbyEmergencyContact {
  const NearbyEmergencyContact({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
    required this.coordinates,
  });

  final String id;
  final String name;
  final String phone;
  final String address;
  final String coordinates;

  Map<String, String> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    'address': address,
    'coordinates': coordinates,
  };

  static NearbyEmergencyContact? fromJson(Object? value) {
    if (value is! Map || value['id'] is! String || value['name'] is! String) {
      return null;
    }
    return NearbyEmergencyContact(
      id: value['id'] as String,
      name: value['name'] as String,
      phone: value['phone'] as String? ?? '',
      address: value['address'] as String? ?? '',
      coordinates: value['coordinates'] as String? ?? '',
    );
  }
}

/// The nearby emergency contacts, kept sealed like the other private
/// settings (#342).
///
/// Names, numbers, addresses and coordinates of the people a household
/// would call lay in the preferences file in the clear, beside a database
/// that gave nothing away; `ARCHITEKTUR.md` did not name them as open on
/// purpose. A list written before is read and sealed on the way.
class NearbyEmergencyContactStore {
  const NearbyEmergencyContactStore();

  /// The key since the list exists, kept so nothing has to move.
  static const key = 'nearbyEmergencyContacts';

  Future<List<NearbyEmergencyContact>> load() async {
    try {
      return _decode(await const PrivatePreferences().getString(key));
    } on Object {
      return const [];
    }
  }

  /// Reads the list, hands it to [change] and writes what comes back, in
  /// one go: what the screen last showed is not what is written (#258).
  Future<List<NearbyEmergencyContact>> update(
    List<NearbyEmergencyContact> Function(List<NearbyEmergencyContact> current)
    change,
  ) async {
    var changed = const <NearbyEmergencyContact>[];
    await const PrivatePreferences().updateString(key, (raw) {
      changed = change(_decode(raw));
      return jsonEncode([for (final contact in changed) contact.toJson()]);
    });
    return changed;
  }

  /// For a household that is deleted.
  Future<void> clear() => const PrivatePreferences().remove(key);

  static List<NearbyEmergencyContact> _decode(String? raw) {
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded) ?NearbyEmergencyContact.fromJson(item),
      ];
    } on FormatException {
      return const [];
    }
  }
}
