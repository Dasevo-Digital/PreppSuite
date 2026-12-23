import 'geo_bounds.dart';
import 'shelter_cache.dart';
import 'shelter_classification.dart';

typedef ShelterSource = Future<List<ClassifiedShelter>> Function(
  GeoBoundingBox bounds,
);

/// What the two directories have said so far, each for itself (#493).
class ShelterSearchResult {
  const ShelterSearchResult({
    this.wwbota,
    this.overpass,
    this.wwbotaError,
    this.overpassError,
  });

  /// What the directory answered, or null while it has not. An empty list
  /// is a current, successful answer.
  final List<ClassifiedShelter>? wwbota;
  final List<ClassifiedShelter>? overpass;

  /// Why a source came back empty, or null when it did not.
  ///
  /// The reason used to be caught and dropped, which left the screen
  /// saying "OpenStreetMap/Overpass konnte nicht geladen werden" and
  /// nothing else — the same sentence for a rate limit that clears in
  /// seconds, a query that timed out and no network at all.
  final Object? wwbotaError;
  final Object? overpassError;

  List<ClassifiedShelter> get shelters => [...?wwbota, ...?overpass];

  /// How many directories are still being asked.
  int get pending =>
      (wwbota == null && wwbotaError == null ? 1 : 0) +
      (overpass == null && overpassError == null ? 1 : 0);

  bool get wwbotaFailed => wwbotaError != null;
  bool get overpassFailed => overpassError != null;
}

/// What the shelter list shows: per directory its answer to this search,
/// or the kept one with its date.
class ShelterListing {
  const ShelterListing({this.wwbota, this.overpass});

  /// Null where the directory has not answered for this box, now or
  /// within the cache's week.
  final DirectoryAnswer? wwbota;
  final DirectoryAnswer? overpass;

  List<ClassifiedShelter> get shelters => [
    ...?wwbota?.shelters,
    ...?overpass?.shelters,
  ];

  /// What a search for a new box starts from: what the cache holds for
  /// that box, or nothing (#404).
  ///
  /// Never the list of the box before. The list used to be replaced only
  /// by a cache hit or by a search that worked, so going from 50 km to
  /// 10 km, or to another town, with both services failing showed the
  /// old box's shelters under "within 10 km", with distances from the new
  /// place.
  factory ShelterListing.startingWith(ShelterCacheEntry? cached) =>
      ShelterListing(wwbota: cached?.wwbota, overpass: cached?.overpass);

  /// After [result]: what a directory answered, empty or not, in place of
  /// what was kept from it; what the other one said before stays.
  ///
  /// Until #493 one answer replaced the whole list. Overpass is the one
  /// that refuses, and WWBOTA's answer then took every shelter from
  /// OpenStreetMap off the map and out of the cache.
  ShelterListing after(ShelterSearchResult result) => ShelterListing(
    wwbota: result.wwbota == null ? wwbota : DirectoryAnswer(result.wwbota!),
    overpass: result.overpass == null
        ? overpass
        : DirectoryAnswer(result.overpass!),
  );
}

/// Independent sources publish partial results; only the newest search may win.
class ShelterSearch {
  ShelterSearch({
    required this.wwbota,
    required this.overpass,
    this.timeout = const Duration(seconds: 30),
  });
  final ShelterSource wwbota;
  final ShelterSource overpass;
  final Duration timeout;
  int _generation = 0;
  void cancel() => _generation++;

  Future<void> search(
    GeoBoundingBox bounds,
    void Function(ShelterSearchResult) publish,
  ) async {
    final generation = ++_generation;
    final results = <List<ClassifiedShelter>?>[null, null];
    final failed = <Object?>[null, null];
    void emit() {
      if (generation == _generation) {
        publish(
          ShelterSearchResult(
            wwbota: results[0],
            overpass: results[1],
            wwbotaError: failed[0],
            overpassError: failed[1],
          ),
        );
      }
    }

    emit();
    Future<void> load(int index, ShelterSource source) async {
      try {
        results[index] = await source(bounds).timeout(timeout);
      } catch (error) {
        failed[index] = error;
      }
      emit();
    }

    await Future.wait([load(0, wwbota), load(1, overpass)]);
  }
}
