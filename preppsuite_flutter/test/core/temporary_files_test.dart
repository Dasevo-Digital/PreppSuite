import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/temporary_files.dart';
import 'package:preppsuite_flutter/features/downloads/application/download_folder.dart';

/// What the app hands on or leaves half done does not stay for good (#325).
void main() {
  late Directory root;
  late Directory cache;
  late Directory temp;
  final now = DateTime(2026, 12, 15, 12);
  final hoursAgo = now.subtract(const Duration(hours: 3));

  setUp(() {
    root = Directory.systemTemp.createTempSync('leftovers');
    cache = Directory('${root.path}/cache')..createSync();
    temp = Directory('${root.path}/tmp')..createSync();
    ShareStaging.cacheFolder = () async => cache;
    ShareStaging.temporaryFolder = () async => temp;
  });
  tearDown(() => root.deleteSync(recursive: true));

  File at(Directory folder, String name, DateTime modified) =>
      File('${folder.path}/$name')
        ..createSync(recursive: true)
        ..writeAsStringSync(name)
        ..setLastModifiedSync(modified);

  group('files handed to the share sheet', () {
    test('go into a folder of their own in the cache', () async {
      final file = await const ShareStaging().file('preppsuite-orte.gpx');
      expect(file.parent.path, '${cache.path}/share');
      expect(file.parent.existsSync(), isTrue);
    });

    test('older than an hour go at the next start, newer ones stay', () async {
      final folder = await const ShareStaging().folder();
      final old = at(
        folder,
        'preppsuite-backup-2026-12-01.preppsuite',
        hoursAgo,
      );
      final fresh = at(
        folder,
        'preppsuite-orte.kml',
        now.subtract(const Duration(minutes: 5)),
      );

      await const ShareStaging().sweep(now: now);

      expect(old.existsSync(), isFalse);
      expect(fresh.existsSync(), isTrue);
    });

    test('what earlier versions left loose in the temporary folder goes, '
        'nothing else there', () async {
      final places = at(temp, 'preppsuite-orte.gpx', hoursAgo);
      final backup = at(
        temp,
        'preppsuite-backup-2026-11-30.preppsuite',
        hoursAgo,
      );
      final list = at(
        temp,
        'preppsuite-einkaufsliste-2026-12-01.json',
        hoursAgo,
      );
      final foreign = at(temp, 'fremd.gpx', hoursAgo);
      final card = at(temp, 'lock-screen-card/karte.png', hoursAgo);

      await const ShareStaging().sweep(now: now);

      expect(places.existsSync(), isFalse);
      expect(backup.existsSync(), isFalse);
      expect(list.existsSync(), isFalse);
      expect(foreign.existsSync(), isTrue);
      expect(card.existsSync(), isTrue);
    });

    test('all go with the household, whatever their age', () async {
      final folder = await const ShareStaging().folder();
      final fresh = at(folder, 'preppsuite-orte.gpx', now);
      final loose = at(temp, 'preppsuite-orte.kml', now);

      await const ShareStaging().clear();

      expect(fresh.existsSync(), isFalse);
      expect(folder.existsSync(), isFalse);
      expect(loose.existsSync(), isFalse);
    });
  });

  test('a picked photo on the desktops is the person\'s own file and '
      'stays', () async {
    final picked = at(temp, 'urlaub.jpg', now);
    await deletePickerCopy(picked.path);
    expect(picked.existsSync(), isTrue);
  }, skip: Platform.isIOS || Platform.isAndroid);

  group('partial archives', () {
    late Directory downloads;
    setUp(() => downloads = Directory('${root.path}/downloads')..createSync());

    test('untouched for a month go with their note, others stay', () async {
      final monthAgo = now.subtract(const Duration(days: 40));
      final stale = at(
        downloads,
        'wikipedia_de_all_2026-10.zim.part',
        monthAgo,
      );
      final staleNote = at(
        downloads,
        'wikipedia_de_all_2026-10.zim.part.id',
        monthAgo,
      );
      final running = at(
        downloads,
        'wikipedia_de_all_2026-12.zim.part',
        now.subtract(const Duration(days: 1)),
      );
      // Written when the download began, and never since.
      final runningNote = at(
        downloads,
        'wikipedia_de_all_2026-12.zim.part.id',
        monthAgo,
      );
      final archive = at(downloads, 'wikivoyage_de_2026-09.zim', monthAgo);
      final foreign = at(downloads, 'film.mkv.part', monthAgo);

      await const DownloadFolder().removeStaleParts(
        folder: downloads,
        now: now,
      );

      expect(stale.existsSync(), isFalse);
      expect(staleNote.existsSync(), isFalse);
      expect(running.existsSync(), isTrue);
      expect(runningNote.existsSync(), isTrue);
      expect(archive.existsSync(), isTrue);
      expect(foreign.existsSync(), isTrue);
    });
  });
}
