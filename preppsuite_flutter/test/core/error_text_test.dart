import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show DriftWrappedException;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/error_text.dart';
import 'package:preppsuite_flutter/core/geolocation_service.dart';
import 'package:preppsuite_flutter/features/downloads/application/archive_downloader.dart';
import 'package:preppsuite_flutter/features/knowledge/application/zim_archive.dart';
import 'package:preppsuite_flutter/features/maps/application/map_area_download.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:preppsuite_flutter/features/maps/application/tile_download_limits.dart';
import 'package:preppsuite_flutter/features/maps/application/tile_source.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

/// What the user is told when something fails.
///
/// The point is not the wording but that the technical text stops
/// reaching the screen. Sixteen places used to print `error.toString()`,
/// which in an app that gets opened when something has already gone wrong
/// is the worst moment for "SqliteException(11)".
void main() {
  late AppLocalizations de;
  late AppLocalizations en;

  setUpAll(() async {
    de = await AppLocalizations.delegate.load(const Locale('de'));
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  test('a failure with a name gets a sentence, not a type', () {
    final cases = <Object, String Function(AppLocalizations)>{
      const SocketException('failed host lookup'): (l) => l.errorNoConnection,
      TimeoutException('too slow'): (l) => l.errorNoConnection,
      const PmTilesException('bad magic'): (l) => l.errorArchiveUnreadable,
      const ZimException('bad header'): (l) => l.errorArchiveUnreadable,
      const FileSystemException('no such file'): (l) => l.errorFileUnreadable,
      // A full disk is said as such, not as an unreadable file (#340).
      FileSystemException(
        'write failed',
        '/archiv.zim.part',
        Platform.isWindows
            ? const OSError('There is not enough space on the disk.', 112)
            : const OSError('No space left on device', 28),
      ): (l) =>
          l.errorDiskFull,
      const DownloadException('got 3 of 9 bytes'): (l) => l.errorDownloadFailed,
      // Not "goes on where it stopped": the file is gone (#520).
      const DownloadException('sum', problem: DownloadProblem.checksum): (l) =>
          l.errorDownloadChecksum,
      const DownloadException(
        'http',
        problem: DownloadProblem.insecureRedirect,
      ): (l) =>
          l.errorDownloadInsecureRedirect,
      DriftWrappedException(
        message: 'insert',
        cause: 'disk image is malformed',
        trace: StackTrace.empty,
      ): (l) =>
          l.errorDatabase,
      PlatformException(code: 'denied'): (l) => l.errorPlatformRefused,
      // What `jsonDecode` throws when a service answers with an HTML
      // error page instead of JSON. Before this it reached the screen
      // as "Unexpected character (at character 1)".
      const FormatException(
        'Unexpected character',
        '<!DOCTYPE html>',
        0,
      ): (l) =>
          l.errorServiceUnavailable,
    };

    cases.forEach((error, expected) {
      expect(describeError(de, error), expected(de), reason: '$error');
      expect(describeError(en, error), expected(en), reason: '$error');
    });
  });

  // OpenFreeMap's terms of 24 November 2026 (#427): a refused or stopped
  // map download names the limit and the way on, MapTiler.
  test('a map download over OpenFreeMap\'s limit says which, and what '
      'to do', () {
    const limits = TileDownloadLimits.openFreeMap;
    const stopped = MapDownloadOverLimit(
      limit: MapDownloadLimit.bytes,
      provider: MapTileProvider.openFreeMap,
      limits: limits,
    );
    const refused = MapDownloadOverLimit(
      limit: MapDownloadLimit.tiles,
      provider: MapTileProvider.openFreeMap,
      limits: limits,
    );

    expect(
      describeError(de, stopped),
      'Der Download hat die 50 MB überschritten, die OpenFreeMap je Download '
      'erlaubt, und wurde abgebrochen. Behalten wurde nichts. Wähle ein '
      'kleineres Gebiet oder weniger Detailstufen, oder lade mit einem '
      'eigenen MapTiler-Schlüssel.',
    );
    expect(
      describeError(en, refused),
      contains('at most 3,000 tiles and 50 MB'),
    );
    expect(describeError(en, refused), contains('MapTiler'));
  });

  test('an unknown failure does not disclose technical text', () {
    final described = describeError(de, StateError('kaputt'));

    expect(described, de.errorGeneric);
    expect(described, isNot(contains('kaputt')));
  });

  test('none of the named ones leak the exception text', () {
    // The regression this file exists for.
    const error = PmTilesException('magic 0x1234 at offset 0');

    expect(describeError(de, error), isNot(contains('0x1234')));
    expect(describeError(de, error), isNot(contains('PmTiles')));
  });

  test('a refused position says why, not its own name (#292)', () {
    expect(
      describeError(
        de,
        const LocationUnavailableException(LocationRefusal.servicesOff),
      ),
      de.settingsLocationServicesOff,
    );
    expect(
      describeError(
        en,
        const LocationUnavailableException(LocationRefusal.denied),
      ),
      en.locationDenied,
    );
    expect(
      describeError(
        de,
        const LocationUnavailableException(
          LocationRefusal.unavailable,
          'kCLErrorDomain error 0',
        ),
      ),
      de.locationUnavailable,
    );
  });
}
