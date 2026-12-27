import 'dart:async' show TimeoutException;
import 'dart:io';

import 'bounded_input.dart';
import 'geolocation_service.dart'
    show LocationRefusal, LocationUnavailableException;

import 'package:drift/drift.dart'
    show DriftWrappedException, InvalidDataException;
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:flutter/services.dart' show PlatformException;
import 'package:intl/intl.dart' show NumberFormat;
import 'package:sqlite3/common.dart' show SqliteException;

import '../features/downloads/application/archive_downloader.dart'
    show DownloadException, DownloadProblem;
import '../features/downloads/application/byte_size.dart';
import '../features/knowledge/application/kiwix_catalogue.dart'
    show KiwixCatalogueException;
import '../features/knowledge/application/zim_archive.dart' show ZimException;
import '../features/maps/application/map_area_download.dart'
    show MapDownloadLimit, MapDownloadOverLimit;
import '../features/maps/application/pmtiles_archive.dart'
    show PmTilesException;
import '../features/maps/application/place_search.dart'
    show PlaceSearchException;
import '../features/maps/application/tile_source.dart'
    show MapTileProvider, TileSourceException;
import '../features/shelters/application/overpass_shelter_client.dart'
    show OverpassException;
import '../l10n/generated/app_localizations.dart';
import 'local_database_encryption.dart';
import '../features/inventory/application/inventory_numbers.dart';
import '../features/sharing/application/snapshot_exchange.dart'
    show InventoryNeedsCorrection;

/// What to put on the screen when something failed.
///
/// The app used to show `error.toString()` in sixteen places. That reads
/// as "Es ist ein Fehler aufgetreten: SqliteException(11): database disk
/// image is malformed" — English, technical, and in an app that gets
/// opened when something has already gone wrong. What somebody needs
/// there is what happened and what they can do about it.
///
/// Unknown failures stay deliberately generic. Platform error strings can
/// contain filesystem paths, provider details, or untranslated internals;
/// none belongs in an emergency-facing interface. Known failures below keep
/// the useful recovery instruction instead.
String describeError(AppLocalizations l10n, Object error) {
  return switch (error) {
    // Why there is no position, and what to do about it (#292). It fell
    // through to the generic sentence below on most screens, and two of
    // them printed the reason's own name: "servicesOff", "denied".
    LocationUnavailableException(:final reason) => switch (reason) {
      LocationRefusal.servicesOff => l10n.settingsLocationServicesOff,
      LocationRefusal.deniedForever => l10n.settingsLocationDeniedForever,
      LocationRefusal.denied => l10n.locationDenied,
      LocationRefusal.unavailable => l10n.locationUnavailable,
    },
    InputTooLarge() => l10n.errorInputLimit,
    // Which rows, where the failure knows them (#397).
    InventoryNeedsCorrection(:final shortList) =>
      l10n.inventoryInvalidNumbersIn(shortList),
    InvalidInventoryNumbers() => l10n.inventoryInvalidNumbers,
    // The databases run in a background isolate, and what fails there
    // arrives wrapped; unwrapped, a disk that is full still says so
    // instead of "an unexpected error" (#210).
    DriftRemoteException(:final remoteCause) => describeError(
      l10n,
      remoteCause,
    ),

    // No network. By far the most common of these, and the only one where
    // trying again is the right advice. An Overpass search that reached
    // none of its instances is the same thing in its own wrapping (#366).
    SocketException() ||
    HttpException() ||
    TimeoutException() ||
    OverpassException(noNetwork: true) => l10n.errorNoConnection,

    // A file that was there when it was picked and is not now: an unplugged
    // disk, a folder the user tidied, a permission that did not survive.
    PmTilesException() || ZimException() => l10n.errorArchiveUnreadable,

    // A full disk, said as such (#340). A download that ran into one
    // reported the file as unreadable, which sent people looking for a
    // damaged archive instead of for room.
    FileSystemException(:final osError?) when isDiskFull(osError) =>
      l10n.errorDiskFull,
    FileSystemException() => l10n.errorFileUnreadable,

    DownloadException(problem: DownloadProblem.checksum) =>
      l10n.errorDownloadChecksum,
    DownloadException(problem: DownloadProblem.insecureRedirect) =>
      l10n.errorDownloadInsecureRedirect,
    DownloadException() => l10n.errorDownloadFailed,

    // A map download larger than its provider allows (#427): which limit,
    // and what to do instead. Only OpenFreeMap sets one a plan can reach;
    // past the app's own budget the plan did not fit to begin with.
    MapDownloadOverLimit(:final limits, limit: MapDownloadLimit.bytes) =>
      l10n.mapDownloadOverByteLimit(
        formatByteSize(limits.bytes ?? 0, locale: l10n.localeName),
      ),
    MapDownloadOverLimit(
      :final limits,
      provider: MapTileProvider.openFreeMap,
    ) =>
      l10n.mapDownloadOverTileLimit(
        NumberFormat.decimalPattern(l10n.localeName).format(limits.tiles),
        formatByteSize(limits.bytes ?? 0, locale: l10n.localeName),
      ),
    MapDownloadOverLimit() => l10n.mapDownloadNoPlan,

    // The services behind the map and the library are somebody else's.
    //
    // `FormatException` belongs here and not in the unknown case below:
    // the app reads JSON from other people's services in some forty
    // places, and when one of them answers with an HTML error page
    // instead -- which the DWD, the UBA and Autobahn GmbH all do from
    // time to time -- the decoder throws this. What that means to the
    // person looking at it is "the service is not answering properly",
    // not "Unexpected character (at character 1)".
    TileSourceException() ||
    PlaceSearchException() ||
    OverpassException() ||
    KiwixCatalogueException() ||
    FormatException() => l10n.errorServiceUnavailable,

    // Drift wraps whatever the underlying database threw. The raw type is
    // named as well because one path does not go through that wrapper:
    // a failure while the database is being opened, i.e. a migration.
    // Without this, an interrupted migration put SQLite's own words on
    // the screen -- "duplicate column name: local_contact_point, SQL
    // logic error (code 1)", followed by the ALTER TABLE statement.
    // SQLITE_FULL, told apart from every other database error because it
    // is the one somebody can actually act on, and the one the encryption
    // upgrade runs into: copying a database needs room for a second copy
    // of it, and the knowledge indexes are the largest files the app
    // writes.
    SqliteException(resultCode: 13) => l10n.errorDiskFull,

    DriftWrappedException() ||
    InvalidDataException() ||
    SqliteException() => l10n.errorDatabase,

    // This installation cannot open its own databases, or is in the
    // middle of replacing them. Both are states with a way out, and
    // neither is worth a sentence that says nothing.
    LocalDataUnavailable() => l10n.errorLocalDataLocked,
    LocalDataBusy() => l10n.errorLocalDataBusy,

    // Camera, location, notifications, the file picker — everything the
    // system can refuse.
    PlatformException() => l10n.errorPlatformRefused,

    _ => l10n.errorGeneric,
  };
}

/// Whether [error] is the system saying the disk is full (#340).
///
/// `ENOSPC` is 28 on Linux, Android, macOS and iOS; Windows says
/// `ERROR_DISK_FULL` (112) or `ERROR_HANDLE_DISK_FULL` (39).
bool isDiskFull(OSError error) => Platform.isWindows
    ? error.errorCode == 112 || error.errorCode == 39
    : error.errorCode == 28;
