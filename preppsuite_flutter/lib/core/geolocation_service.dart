import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../features/maps/application/readable_position.dart';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../features/household/application/german_states.dart';
import 'http_client.dart';
import 'app_user_agent.dart';

/// Why the device's location could not be had.
enum LocationRefusal {
  /// Location is switched off for the whole device.
  servicesOff,

  /// Refused for this app, and the system will not ask again — the only
  /// way back is the system settings, which the app has to say.
  deniedForever,

  /// Refused this time.
  denied,

  /// Everything else: no implementation on this platform, a missing
  /// Info.plist key, a location manager that answered nothing.
  unavailable,
}

/// Thrown when the device's location can't be determined at all
/// (permission denied, services disabled) — as opposed to a successful
/// lookup that just couldn't be matched to a known state, which returns
/// `null` from [GeolocationService.determineBundesland] instead.
class LocationUnavailableException implements Exception {
  const LocationUnavailableException(this.reason, [this.detail]);

  final LocationRefusal reason;

  /// The platform's own words, for the cases where there is nothing
  /// better to say.
  final String? detail;

  @override
  String toString() => detail ?? reason.name;
}

/// Determines the user's Bundesland from device location — a deliberately
/// coarser fallback than manually entering an ARS. Nominatim (OpenStreetMap's
/// free, key-less geocoder) reports a state name but not an ARS/Kreis, so
/// there is no way to get Kreis-level precision this way; see
/// `docs/warning-feeds.md` and `SettingsScreen` for how this is presented to
/// the user.
class GeolocationService {
  GeolocationService({http.Client? httpClient})
    : _ownsClient = httpClient == null,
      _httpClient = httpClient ?? TimeoutClient();

  final http.Client _httpClient;
  final bool _ownsClient;
  void close() {
    if (_ownsClient) _httpClient.close();
  }

  /// Returns the matched [GermanState], or `null` if the position resolved
  /// but Nominatim's state name didn't match any of [germanStates] (e.g.
  /// outside Germany). Throws [LocationUnavailableException] if permission
  /// was denied or the position couldn't be read at all.
  Future<GermanState?> determineBundesland() async {
    final position = await _getPosition(precise: false);
    return stateAt(position.latitude, position.longitude);
  }

  /// The [GermanState] a coordinate lies in, by the same coarse lookup as
  /// [determineBundesland]: only two decimals of it leave the device.
  Future<GermanState?> stateAt(double latitude, double longitude) async {
    final stateName = await _reverseGeocodeState(latitude, longitude);
    if (stateName == null) return null;
    return germanStateByName(stateName);
  }

  /// Raw device coordinates, coarse and quick — for what is decided over
  /// kilometres: the Schutzräume map's search around the user
  /// (`ShelterMapScreen`), the daylight times, the heavy rain map. Same
  /// permission/error handling as [determineBundesland], without the
  /// reverse-geocoding step.
  ///
  /// Anything measured from where somebody stands asks [getCurrentFix].
  Future<LatLng> getCurrentLatLng() async {
    final position = await _getPosition(precise: false);
    return LatLng(position.latitude, position.longitude);
  }

  /// The fix as precisely as the device will give it, with what decides
  /// whether it is worth reading out: how far off it may be, when it was
  /// taken, and whether the system hands this app only an approximate
  /// position.
  ///
  /// For everything measured from where somebody stands (#390): "Meine
  /// Position", the check-in, the place picker, the way to the meeting
  /// point, the defibrillators, the emergency points and the offline
  /// search. Until 3.0.3 every request was coarse -- on iOS and macOS a
  /// kilometre, on Android the location manager without satellites -- so
  /// the screen for the control room nearly always said the fix did not
  /// reach a house number, and measuring again under open sky did not
  /// change that.
  ///
  /// A position without its accuracy is a claim without a confidence. Ten
  /// metres is a doorway; eight hundred is the wrong end of the village,
  /// and the screen that reads it aloud has to be able to say which.
  Future<ReadablePosition> getCurrentFix() async {
    final position = await _getPosition(precise: true);
    return ReadablePosition(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMetres: position.accuracy,
      // What a stale fix has and a fresh one does not: an age worth
      // saying. Somebody reading coordinates over a radio has to know
      // whether they are standing in them.
      takenAt: position.timestamp,
      approximateOnly: await _approximateOnly(),
    );
  }

  /// The position as it changes, for as long as somebody listens: an arrow
  /// drawn from where somebody stood three hundred metres ago points the
  /// wrong way (#532). Asks for nothing -- [getCurrentFix] has to have
  /// succeeded before -- and falls silent rather than failing when the
  /// receiver does.
  Stream<ReadablePosition> followFix() =>
      Geolocator.getPositionStream(
            locationSettings:
                !kIsWeb && defaultTargetPlatform == TargetPlatform.android
                ? AndroidSettings(
                    accuracy: LocationAccuracy.high,
                    forceLocationManager: true,
                  )
                : const LocationSettings(accuracy: LocationAccuracy.high),
          )
          .handleError((Object _) {})
          .map(
            (position) => ReadablePosition(
              latitude: position.latitude,
              longitude: position.longitude,
              accuracyMetres: position.accuracy,
              takenAt: position.timestamp,
            ),
          );

  /// Whether the system gives this app only an approximate position:
  /// "Genauer Standort" switched off for it on iOS, the approximate
  /// choice in Android's permission dialog. No precise request gets past
  /// that, so the screen has to name the setting rather than suggest
  /// going outside.
  static Future<bool> _approximateOnly() async {
    try {
      return await Geolocator.getLocationAccuracy() ==
          LocationAccuracyStatus.reduced;
    } on Object {
      // Not a question every platform answers.
      return false;
    }
  }

  /// Forward-geocodes a free-text place/postal code query (e.g. "38100" or
  /// "Braunschweig") to a coordinate, for the Schutzräume map's "PLZ oder
  /// Ort" search. Returns `null` if nothing matched — not an exception,
  /// since "no results" is an expected, non-exceptional outcome of a
  /// search (unlike a denied location permission).
  Future<LatLng?> searchPlace(String query) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'format': 'jsonv2',
      'q': query,
      'countrycodes': 'de',
      'limit': '1',
      'accept-language': 'de',
    });

    final response = await _httpClient
        .get(
          uri,
          headers: {'User-Agent': currentAppUserAgent()},
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Geocoding failed (${response.statusCode})',
        uri,
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List || decoded.isEmpty) return null;
    final first = decoded.first;
    if (first is! Map) return null;

    final lat = double.tryParse('${first['lat']}');
    final lon = double.tryParse('${first['lon']}');
    if (lat == null || lon == null) return null;
    return LatLng(lat, lon);
  }

  /// Asks for the position, turning every way this can fail into a
  /// [LocationUnavailableException].
  ///
  /// Everything is wrapped, not just the cases this code raises itself: a
  /// missing Info.plist key or a platform without an implementation comes
  /// back as a plain platform error, and an uncaught one of those is a
  /// button that looks like nothing happened when it was pressed.
  Future<Position> _getPosition({required bool precise}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const LocationUnavailableException(LocationRefusal.servicesOff);
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      switch (permission) {
        case LocationPermission.deniedForever:
          throw const LocationUnavailableException(
            LocationRefusal.deniedForever,
          );
        case LocationPermission.denied:
          throw const LocationUnavailableException(LocationRefusal.denied);
        case LocationPermission.unableToDetermine:
          throw const LocationUnavailableException(
            LocationRefusal.unavailable,
          );
        case LocationPermission.whileInUse:
        case LocationPermission.always:
          break;
      }

      try {
        return await Geolocator.getCurrentPosition(
          locationSettings: locationSettings(precise: precise),
        );
      } on Object {
        // A fresh fix is a receiver waking up, and indoors or on a
        // desktop it often does not manage it inside fifteen seconds.
        // The device meanwhile has a perfectly good position from three
        // minutes ago lying about, and telling somebody "your location
        // could not be determined" while holding it is simply wrong --
        // it sends them to check a setting that was never off.
        //
        // Only reached once the permission questions above are settled,
        // so this never papers over a refusal: those throw before here.
        final last = await Geolocator.getLastKnownPosition(
          forceAndroidLocationManager: true,
        );
        if (last != null) return last;
        rethrow;
      }
    } on LocationUnavailableException {
      rethrow;
    } on Object catch (error) {
      throw LocationUnavailableException(
        LocationRefusal.unavailable,
        error.toString(),
      );
    }
  }

  /// How long a coarse request waits: a network position is there in a
  /// few seconds or not at all.
  static const coarseTimeLimit = Duration(seconds: 15);

  /// How long a precise one waits: a receiver waking up under open sky
  /// needs that long, and indoors the last known fix follows anyway.
  static const preciseTimeLimit = Duration(seconds: 30);

  /// Coarse and quick where a region or a nearby shelter needs no more;
  /// precise, with more time, where a distance of a few hundred metres or
  /// a house number is the answer (#390).
  ///
  /// On Android through the system's own location manager rather than
  /// Google Play services' fused provider (#158). The fused provider is
  /// Google's, in a Google process; the location manager is the
  /// platform's. Whether the device itself asks Google for a network
  /// position is a system setting of its owner's, not this app's.
  @visibleForTesting
  static LocationSettings locationSettings({required bool precise}) {
    final accuracy = precise ? LocationAccuracy.high : LocationAccuracy.low;
    final timeLimit = precise ? preciseTimeLimit : coarseTimeLimit;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: accuracy,
        timeLimit: timeLimit,
        forceLocationManager: true,
      );
    }
    return LocationSettings(accuracy: accuracy, timeLimit: timeLimit);
  }

  Future<String?> _reverseGeocodeState(
    double latitude,
    double longitude,
  ) async {
    // Only the state is wanted, so only that much of the position goes
    // out: two decimals, about a kilometre. No `zoom` to go with it —
    // at the state level Berlin, Hamburg and Bremen are answered as
    // cities, and `address.state` would go missing for exactly those.
    // The fix itself names a front door, and Nominatim's logs are not the
    // place for this household's address. A device within a kilometre of
    // a state border may be told the neighbouring one — the setting it
    // fills in can be corrected by hand.
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'lat': latitude.toStringAsFixed(2),
      'lon': longitude.toStringAsFixed(2),
      'accept-language': 'de',
    });

    final response = await _httpClient
        .get(
          uri,
          // Nominatim's usage policy requires an identifying User-Agent for
          // non-browser clients. Named here and not only by the default
          // client, so that no client passed in can drop it (#437).
          headers: {'User-Agent': currentAppUserAgent()},
        )
        .timeout(const Duration(seconds: 15));
    // Not null, which is "outside Germany": a lookup that failed knows
    // nothing about where this is (#489).
    if (response.statusCode != 200) {
      throw http.ClientException(
        'State lookup failed (${response.statusCode})',
        uri,
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map) return null;
    final address = decoded['address'];
    if (address is! Map) return null;
    return address['state'] as String?;
  }
}
