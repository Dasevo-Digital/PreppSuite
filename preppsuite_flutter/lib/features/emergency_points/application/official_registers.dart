/// Official registers of a whole country, kept on the device (#530).
///
/// OpenStreetMap knows most Swiss emergency meeting points and next to
/// none of Norway's public shelters: on 27 December 2026 it had seven of
/// some 250 meeting points in Valais, and seventeen of 554 Norwegian
/// shelters within a hundred metres. The authorities publish both lists
/// whole, small enough to fetch in one go.
///
/// Whole is also what keeps the request quiet: it asks for the country,
/// never for a place, so nobody learns where the household looks. It is
/// made on a tap only, never by itself, and what it brings stays until it
/// is fetched again or removed.
///
/// Sweden is left out on purpose. Its register of 63,000 shelters names no
/// licence (`docs/anfrage-skyddsrum.md`).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart' show XmlException;
import 'package:xml/xml_events.dart';

import '../../../core/app_database_directory.dart' show appSupportDirectory;
import '../../../core/bounded_input.dart';
import '../../../core/durable_files.dart';
import '../../../core/error_log.dart';
import '../../../core/http_client.dart';
import '../../first_aid/application/defibrillators.dart' show distanceMetres;
import 'emergency_points.dart';
import 'register_outlines.dart';

/// Which register, and what is asked for it.
enum OfficialRegister {
  /// Notfalltreffpunkte, reported by the cantons and published by the
  /// Federal Office for Civil Protection (BABS). Liechtenstein's thirteen
  /// are in the same file.
  swissMeetingPoints(
    'CH',
    'https://data.geo.admin.ch/ch.babs.notfalltreffpunkte/'
        'notfalltreffpunkte/notfalltreffpunkte.geojson',
    1.5,
    swissOutline,
  ),

  /// Offentlige tilfluktsrom, published by the Directorate for Civil
  /// Protection (DSB) through Norway's mapping authority.
  norwegianShelters(
    'NO',
    'https://wfs.geonorge.no/skwms1/wfs.tilfluktsrom_offentlige'
        '?service=WFS&version=2.0.0&request=GetFeature'
        '&typeNames=app:Tilfluktsrom'
        '&srsName=urn:ogc:def:crs:EPSG::4326',
    0.6,
    norwegianOutline,
  );

  const OfficialRegister(
    this.countryCode,
    this.address,
    this.megabytes,
    this.outline,
  );

  /// The household's country the register is offered in.
  final String countryCode;
  final String address;

  /// What the whole register weighs, told before it is loaded.
  final double megabytes;
  final List<(double, double)> outline;

  bool covers(double latitude, double longitude) =>
      outlineContains(outline, latitude, longitude);

  /// Whether to offer it: to a household living in the country, and where
  /// the place looked at lies in it. Anybody else would only be asked to
  /// load a list of another country.
  bool offeredTo({
    required String? household,
    Iterable<(double, double)> places = const [],
  }) =>
      household == countryCode ||
      places.any((place) => covers(place.$1, place.$2));
}

/// One entry of a register.
class OfficialPlace {
  const OfficialPlace({
    required this.id,
    required this.latitude,
    required this.longitude,
    this.name,
    this.address,
    this.note,
    this.capacity,
  });

  final String id;
  final double latitude;
  final double longitude;

  /// The building, as the authority calls it. Norway's list has none.
  final String? name;
  final String? address;

  /// What the authority says about this one point: which side to come
  /// from, or that it stands beside the address rather than at it.
  final String? note;

  /// For how many people a shelter is laid out.
  final int? capacity;

  Map<String, Object?> toJson() => {
    'id': id,
    'lat': latitude,
    'lon': longitude,
    'name': ?name,
    'address': ?address,
    'note': ?note,
    'capacity': ?capacity,
  };

  static OfficialPlace? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final latitude = json['lat'];
    final longitude = json['lon'];
    if (id is! String || latitude is! num || longitude is! num) return null;
    final name = json['name'];
    final address = json['address'];
    final note = json['note'];
    final capacity = json['capacity'];
    return OfficialPlace(
      id: id,
      latitude: latitude.toDouble(),
      longitude: longitude.toDouble(),
      name: name is String ? name : null,
      address: address is String ? address : null,
      note: note is String ? note : null,
      capacity: capacity is int ? capacity : null,
    );
  }
}

/// A register as it is kept: the entries, and how old they are.
class OfficialList {
  const OfficialList({
    required this.places,
    required this.fetchedAt,
    this.publishedAt,
  });

  final List<OfficialPlace> places;
  final DateTime fetchedAt;

  /// When the authority last changed the file, where it says so.
  final DateTime? publishedAt;

  /// What the list says as of: the authority's own date, or else the day
  /// it was fetched.
  DateTime get asOf => publishedAt ?? fetchedAt;

  /// The entries within [radiusMetres], nearest first.
  List<OfficialPlace> near(
    double latitude,
    double longitude,
    double radiusMetres,
  ) {
    final found = <(double, OfficialPlace)>[];
    // A degree of latitude is 111 km everywhere: most of a country is
    // passed over without a sine.
    final reach = radiusMetres / 110000;
    for (final place in places) {
      if ((place.latitude - latitude).abs() > reach) continue;
      final away = distanceMetres(
        latitude,
        longitude,
        place.latitude,
        place.longitude,
      );
      if (away <= radiusMetres) found.add((away, place));
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, place) in found) place];
  }
}

/// The most a register may weigh. Switzerland's is 1.5 MB, Norway's 0.6.
const officialRegisterMaxBytes = 8 * 1024 * 1024;

/// The most entries taken. Switzerland has 2,959, Norway 554.
const officialRegisterMaxEntries = 20000;

/// How long the whole answer may take.
const officialRegisterTimeout = Duration(seconds: 60);

/// How much of a register's own text is kept per field.
const _maxText = 200;

/// Asks an authority for its whole register.
Future<OfficialList> fetchOfficialRegister(
  OfficialRegister register, {
  http.Client? httpClient,
}) async {
  final client = httpClient ?? TimeoutClient();
  try {
    final response = await client.send(
      http.Request('GET', Uri.parse(register.address)),
    );
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Register answered ${response.statusCode}',
        Uri.parse(register.address),
      );
    }
    final bytes = await readBoundedBytes(
      response.stream,
      maxBytes: officialRegisterMaxBytes,
      declaredLength: response.contentLength,
      timeout: officialRegisterTimeout,
    );
    final modified = _httpDate(response.headers['last-modified']);
    final read = await Isolate.run(
      () => parseOfficialRegister(register, bytes),
    );
    return OfficialList(
      places: read.places,
      fetchedAt: DateTime.now(),
      publishedAt: read.publishedAt ?? modified,
    );
  } finally {
    if (httpClient == null) client.close();
  }
}

DateTime? _httpDate(String? value) {
  if (value == null) return null;
  try {
    return HttpDate.parse(value);
  } on Object {
    return null;
  }
}

/// The entries of [bytes], which is what [register]'s address answered.
///
/// Throws a [FormatException] for anything that is not the register: an
/// error page, a file cut short, other coordinates than the ones agreed.
/// A list that reads as nearly empty would put "none here" on the screen
/// in place of a good one kept from before, so one entry in ten that
/// cannot be used is where this stops believing the rest.
({List<OfficialPlace> places, DateTime? publishedAt}) parseOfficialRegister(
  OfficialRegister register,
  Uint8List bytes,
) {
  final text = utf8.decode(bytes);
  final read = switch (register) {
    OfficialRegister.swissMeetingPoints => _readSwiss(text),
    OfficialRegister.norwegianShelters => _readNorwegian(text),
  };
  final places = [
    for (final place in read.places)
      if (register.covers(place.latitude, place.longitude)) place,
  ];
  if (places.isEmpty || places.length < read.entries * 0.9) {
    throw FormatException(
      '${places.length} of ${read.entries} entries of the register usable',
    );
  }
  return (places: places, publishedAt: read.publishedAt);
}

typedef _Read = ({
  List<OfficialPlace> places,
  int entries,
  DateTime? publishedAt,
});

_Read _readSwiss(String text) {
  final json = jsonDecode(text);
  final features = json is Map ? json['features'] : null;
  if (features is! List) throw const FormatException('No features');
  if (features.length > officialRegisterMaxEntries) {
    throw const InputTooLarge(officialRegisterMaxEntries);
  }

  // The same remark at several points is about how the canton runs them:
  // whose numbers they carry, which staff looks after them. One that
  // stands at a single point is about that point.
  final remarks = <String, int>{};
  for (final feature in features) {
    final remark = _text(_property(feature, 'bemerkungen'));
    if (remark != null) remarks[remark] = (remarks[remark] ?? 0) + 1;
  }

  final places = <OfficialPlace>[];
  for (final feature in features) {
    final id = _text(_property(feature, 'ntp-id'));
    final geometry = feature is Map ? feature['geometry'] : null;
    final coordinates = geometry is Map ? geometry['coordinates'] : null;
    if (id == null || coordinates is! List || coordinates.length < 2) continue;
    final [east, north, ...] = coordinates;
    if (east is! num || north is! num) continue;
    final at = wgs84FromLv95(east.toDouble(), north.toDouble());
    if (at == null) continue;
    final street = [
      ?_text(_property(feature, 'strasse')),
      ?_text(_property(feature, 'nummer')),
    ].join(' ');
    final town = [
      ?_text(_property(feature, 'plz')),
      ?_text(_property(feature, 'ort')),
    ].join(' ');
    final address = [
      if (street.isNotEmpty) street,
      if (town.isNotEmpty) town,
    ].join(', ');
    final remark = _text(_property(feature, 'bemerkungen'));
    places.add(
      OfficialPlace(
        id: id,
        latitude: at.latitude,
        longitude: at.longitude,
        name: _text(_property(feature, 'gebbezeichnung')),
        address: address.isEmpty ? null : address,
        note: remarks[remark] == 1 ? remark : null,
      ),
    );
  }
  return (places: places, entries: features.length, publishedAt: null);
}

Object? _property(Object? feature, String name) {
  final properties = feature is Map ? feature['properties'] : null;
  return properties is Map ? properties[name] : null;
}

/// Read as a stream of events rather than a tree: nothing is built that
/// the file could make deep or large on purpose, and a DTD is refused.
_Read _readNorwegian(String text) {
  final places = <OfficialPlace>[];
  var entries = 0;
  DateTime? publishedAt;
  final fields = <String, String>{};
  String? field;
  final value = StringBuffer();
  try {
    for (final event in parseEvents(text, validateNesting: true)) {
      switch (event) {
        case XmlDoctypeEvent():
          throw const FormatException('DTD in the register');
        case XmlStartElementEvent(:final localName):
          // Both are how a WFS says, with status 200, that it gave up.
          if (localName == 'ExceptionReport' ||
              localName == 'truncatedResponse') {
            throw FormatException('Register answered $localName');
          }
          if (localName == 'Tilfluktsrom') {
            if (++entries > officialRegisterMaxEntries) {
              throw const InputTooLarge(officialRegisterMaxEntries);
            }
            fields.clear();
          }
          field = _norwegianFields.contains(localName) ? localName : null;
          value.clear();
        case XmlTextEvent(value: final part) when field != null:
          value.write(part);
        case XmlEndElementEvent(:final localName):
          if (localName == field) fields[localName] = value.toString();
          field = null;
          if (localName != 'Tilfluktsrom') continue;
          final place = _norwegianPlace(fields);
          if (place != null) places.add(place);
          final day = DateTime.tryParse(fields['datauttaksdato'] ?? '');
          if (day != null && (publishedAt?.isBefore(day) ?? true)) {
            publishedAt = day;
          }
        default:
      }
    }
  } on XmlException catch (error) {
    throw FormatException('Not a register: ${error.message}');
  }
  return (places: places, entries: entries, publishedAt: publishedAt);
}

const _norwegianFields = {
  'lokalId',
  'pos',
  'romnr',
  'plasser',
  'adresse',
  'datauttaksdato',
};

OfficialPlace? _norwegianPlace(Map<String, String> fields) {
  final id = _text(fields['lokalId']);
  final position = (fields['pos'] ?? '').trim().split(RegExp(r'\s+'));
  if (id == null || position.length != 2) return null;
  // Latitude first: that is how the coordinate system asked for by its URN
  // is defined.
  final latitude = double.tryParse(position[0]);
  final longitude = double.tryParse(position[1]);
  if (latitude == null || longitude == null) return null;
  final capacity = int.tryParse(fields['plasser']?.trim() ?? '');
  return OfficialPlace(
    id: id,
    latitude: latitude,
    longitude: longitude,
    // "Storgata 1 (off)", "Off. Storgata 1": the register marks each as
    // public, which all of them are.
    address: _text(
      fields['adresse']
          ?.replaceAll(RegExp(r'\s*\(off\.?\)', caseSensitive: false), '')
          .replaceAll(RegExp(r'\s*-\s*Off\.(?=\s|$)'), ' -')
          .replaceAll(RegExp(r'[\s-]+$'), ''),
    ),
    // Two of them are listed with none.
    capacity: capacity != null && capacity > 0 && capacity < 100000
        ? capacity
        : null,
  );
}

/// [value] on one line, cut to a length a list can show, or null.
String? _text(Object? value) {
  if (value == null || value is Map || value is List) return null;
  final flat = '$value'.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (flat.isEmpty) return null;
  return flat.length <= _maxText
      ? flat
      : '${String.fromCharCodes(flat.runes.take(_maxText - 1))}…';
}

/// Swiss LV95 coordinates as WGS84, by swisstopo's approximation formulas
/// ("Näherungsformeln für die Transformation zwischen Schweizer
/// Projektionskoordinaten und WGS84"). Within five metres of swisstopo's
/// own REFRAME service all over the country, which is less than the way
/// around the building. Null for numbers that are not LV95.
({double latitude, double longitude})? wgs84FromLv95(
  double east,
  double north,
) {
  if (east < 2400000 || east > 2900000 || north < 1000000 || north > 1400000) {
    return null;
  }
  final y = (east - 2600000) / 1000000;
  final x = (north - 1200000) / 1000000;
  final longitude =
      2.6779094 +
      4.728982 * y +
      0.791484 * y * x +
      0.1306 * y * x * x -
      0.0436 * y * y * y;
  final latitude =
      16.9023892 +
      3.238272 * x -
      0.270978 * y * y -
      0.002528 * x * x -
      0.0447 * y * y * x -
      0.0140 * x * x * x;
  // The formulas give units of ten thousand seconds of arc.
  return (latitude: latitude * 100 / 36, longitude: longitude * 100 / 36);
}

/// How close an entry of OpenStreetMap and one of a register have to be to
/// be the same place. Measured on 27 December 2026: of 1,739 help points
/// OpenStreetMap has in and around Switzerland, 94 in 100 stand within 75
/// metres of an official one, while two official ones are practically
/// never less than 118 metres apart.
const sameOfficialPlaceMetres = 100.0;

/// Whether one of [official] is the place at [latitude], [longitude].
bool isOfficialPlace(
  Iterable<OfficialPlace> official,
  double latitude,
  double longitude,
) => official.any(
  (place) =>
      (place.latitude - latitude).abs() < 0.002 &&
      distanceMetres(latitude, longitude, place.latitude, place.longitude) <=
          sameOfficialPlaceMetres,
);

/// A help point as list and map show it: mapped by volunteers, or named by
/// the authority.
class HelpPlace {
  const HelpPlace.mapped(EmergencyPoint this.mapped) : official = null;
  const HelpPlace.official(OfficialPlace this.official) : mapped = null;

  final EmergencyPoint? mapped;
  final OfficialPlace? official;

  double get latitude => official?.latitude ?? mapped!.latitude;
  double get longitude => official?.longitude ?? mapped!.longitude;
  String? get name => official?.name ?? mapped?.name;
  String? get address => official?.address ?? mapped?.address;
}

/// The help points nearest to a place, from both sources, each place once.
///
/// Where both have it the authority's entry stands: its name, address and
/// spot are the ones the municipality announces. As far out and as many as
/// for OpenStreetMap alone.
List<HelpPlace> nearestHelpPlaces({
  required double latitude,
  required double longitude,
  required Iterable<EmergencyPoint> mapped,
  required OfficialList? official,
}) {
  const kind = EmergencyPointKind.helpPoint;
  final named =
      official?.near(latitude, longitude, kind.radiusMetres.toDouble()) ??
      const <OfficialPlace>[];
  double away(HelpPlace place) =>
      distanceMetres(latitude, longitude, place.latitude, place.longitude);
  final all = [
    for (final place in named) HelpPlace.official(place),
    for (final point in mapped)
      if (point.kind == kind &&
          !isOfficialPlace(
            official?.places ?? const [],
            point.latitude,
            point.longitude,
          ))
        HelpPlace.mapped(point),
  ]..sort((a, b) => away(a).compareTo(away(b)));
  return all.take(kind.kept).toList();
}

/// The registers on disk, one packed file each.
///
/// Not encrypted, like the points of the offline map: a public list of a
/// whole country says nothing about where in it somebody lives. In the
/// app's own directory, which device backups leave out; it can be fetched
/// again.
class OfficialRegisterStore {
  const OfficialRegisterStore({this.directory});

  /// Where the files go; the app's support directory by default.
  final Future<Directory> Function()? directory;

  Future<File> _file(OfficialRegister register) async {
    final dir = await (directory ?? appSupportDirectory)();
    return File(
      '${dir.path}${Platform.pathSeparator}'
      'official_register_${register.name}.json.gz',
    );
  }

  /// What is kept, or null for nothing or for a file that does not read.
  Future<OfficialList?> load(OfficialRegister register) async {
    try {
      final path = (await _file(register)).path;
      return await Isolate.run(() {
        final file = File(path);
        return file.existsSync() ? _decode(file.readAsBytesSync()) : null;
      });
    } on Object {
      return null;
    }
  }

  /// Keeps [list] in place of what was there. Written beside it and put in
  /// its place by a rename, so a write that stops halfway costs the new
  /// list and never the old one.
  Future<void> save(OfficialRegister register, OfficialList list) async {
    final file = await _file(register);
    final part = File('${file.path}.part');
    final bytes = await Isolate.run(() => _encode(list));
    await part.writeAsBytes(bytes, flush: true);
    await renameOver(part, file.path);
  }

  Future<void> clear(OfficialRegister register) async {
    try {
      final file = await _file(register);
      await deleteQuietly(File('${file.path}.part'));
      await deleteQuietly(file);
    } on Object {
      // No directory in a test.
    }
  }

  static List<int> _encode(OfficialList list) => gzip.encode(
    utf8.encode(
      jsonEncode({
        'version': 1,
        'fetchedAt': list.fetchedAt.toUtc().toIso8601String(),
        'publishedAt': ?list.publishedAt?.toUtc().toIso8601String(),
        'places': [for (final place in list.places) place.toJson()],
      }),
    ),
  );

  static OfficialList? _decode(List<int> bytes) {
    final json = jsonDecode(utf8.decode(gzip.decode(bytes)));
    if (json is! Map || json['version'] != 1) return null;
    final fetchedAt = DateTime.tryParse('${json['fetchedAt']}');
    final places = json['places'];
    if (fetchedAt == null || places is! List) return null;
    return OfficialList(
      fetchedAt: fetchedAt,
      publishedAt: DateTime.tryParse('${json['publishedAt']}'),
      places: [for (final place in places) ?OfficialPlace.fromJson(place)],
    );
  }
}

final officialRegisterStoreProvider = Provider<OfficialRegisterStore>(
  (ref) => const OfficialRegisterStore(),
);

/// How a register is asked for. A provider so tests never reach the
/// network.
final officialRegisterFetcherProvider =
    Provider<Future<OfficialList> Function(OfficialRegister register)>(
      (ref) => fetchOfficialRegister,
    );

class OfficialRegisterState {
  const OfficialRegisterState({this.kept, this.fetching = false, this.error});

  final OfficialList? kept;
  final bool fetching;

  /// Why the last attempt brought nothing; what was kept before stays.
  final Object? error;
}

final officialRegisterProvider =
    AsyncNotifierProvider.family<
      OfficialRegisterController,
      OfficialRegisterState,
      OfficialRegister
    >(OfficialRegisterController.new);

class OfficialRegisterController extends AsyncNotifier<OfficialRegisterState> {
  OfficialRegisterController(this.register);

  final OfficialRegister register;

  Future<void>? _running;

  /// Counts up when the list is dropped, so that a fetch still under way
  /// then does not bring it back.
  var _dropped = 0;

  OfficialRegisterStore get _store => ref.read(officialRegisterStoreProvider);

  @override
  Future<OfficialRegisterState> build() async => OfficialRegisterState(
    kept: await ref.watch(officialRegisterStoreProvider).load(register),
  );

  /// Fetches the register now. Only ever called for a tap.
  Future<void> fetch() =>
      _running ??= _fetch().whenComplete(() => _running = null);

  Future<void> _fetch() async {
    final kept = (await future).kept;
    final dropped = _dropped;
    state = AsyncData(OfficialRegisterState(kept: kept, fetching: true));
    try {
      final list = await ref.read(officialRegisterFetcherProvider)(register);
      if (dropped != _dropped) return;
      await _store.save(register, list);
      if (dropped != _dropped) return await _store.clear(register);
      state = AsyncData(OfficialRegisterState(kept: list));
    } on Object catch (error, stack) {
      if (dropped != _dropped) return;
      // A device without a network is not a fault worth keeping.
      if (error is! SocketException) {
        ErrorLog.instance.record(
          error,
          stack,
          context: 'Amtliches Verzeichnis ${register.countryCode}',
        );
      }
      state = AsyncData(OfficialRegisterState(kept: kept, error: error));
    }
  }

  /// Removes the list from the device.
  Future<void> forget() async {
    _dropped++;
    await _store.clear(register);
    state = const AsyncData(OfficialRegisterState());
  }
}
