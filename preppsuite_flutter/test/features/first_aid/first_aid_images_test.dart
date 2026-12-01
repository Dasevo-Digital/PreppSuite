import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/third_party_licenses.dart';
import 'package:preppsuite_flutter/features/first_aid/application/first_aid_guides.dart';
import 'package:preppsuite_flutter/features/first_aid/application/first_aid_images.dart';

/// #172: the pictures beside the guides are other people's work under
/// their licences. Every one has to be carried, listed where it came from,
/// and named on the licence page; nothing may be carried that is not.
void main() {
  // `flutter test` runs from the package root, where the assets live.
  const folders = ['assets/first_aid/images', 'assets/first_aid/pictograms'];
  final sources = File('assets/first_aid/SOURCES.md').readAsStringSync();
  final credits = File(
    'assets/licenses/first-aid-images.txt',
  ).readAsStringSync();

  test('every guide a picture names exists, in both languages', () {
    final named = {...firstAidActionImages.keys, ...firstAidPictograms.keys};
    expect(firstAidGuideIds, containsAll(named));
    for (final language in ['de', 'en']) {
      for (final id in named) {
        expect(firstAidGuide(language, id), isNotNull, reason: '$language/$id');
      }
    }
  });

  test('every picture belongs to a guide, as its kind, and to one only', () {
    final used = [
      for (final images in firstAidActionImages.values) ...images,
      ...firstAidPictograms.values,
    ];
    expect(used.toSet(), FirstAidImage.values.toSet());
    expect(used, hasLength(used.toSet().length));
    for (final images in firstAidActionImages.values) {
      for (final image in images) {
        expect(image.kind, FirstAidImageKind.action, reason: image.name);
      }
    }
    for (final image in firstAidPictograms.values) {
      expect(image.kind, FirstAidImageKind.pictogram, reason: image.name);
    }
  });

  test('every picture is carried, as WebP, at the size it says', () {
    for (final image in FirstAidImage.values) {
      final file = File(image.asset);
      expect(file.existsSync(), isTrue, reason: image.asset);
      final size = _webpSize(file.readAsBytesSync());
      expect(size, (image.width, image.height), reason: image.asset);
    }
  });

  test('nothing is carried that no guide shows', () {
    final carried = {
      for (final folder in folders)
        for (final file in Directory(folder).listSync()) file.path,
    };
    expect(carried, {for (final image in FirstAidImage.values) image.asset});
    // Beside the two folders, only the record of where they came from.
    expect(
      {
        for (final entry in Directory('assets/first_aid').listSync())
          entry.path,
      },
      {...folders, 'assets/first_aid/SOURCES.md'},
    );
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final folder in folders) {
      expect(pubspec, contains('    - $folder/\n'), reason: folder);
    }
    // SOURCES.md is a record for the repository, not part of the app.
    expect(pubspec, isNot(contains('    - assets/first_aid/\n')));
  });

  test('SOURCES.md records every file, and no file that is not there', () {
    final named = {
      for (final match in RegExp(
        r'`((?:images|pictograms)/[\w.-]+\.webp)`',
      ).allMatches(sources))
        'assets/first_aid/${match[1]}',
    };
    expect(named, {for (final image in FirstAidImage.values) image.asset});
    for (final image in FirstAidImage.values) {
      final row = sources
          .split('\n')
          .firstWhere(
            (line) => line.startsWith('| `${image.asset.substring(17)}`'),
            orElse: () => '',
          );
      expect(row, isNotEmpty, reason: image.asset);
      expect(row, contains('(${image.source})'), reason: image.asset);
      expect(row, contains(image.licence.label), reason: image.asset);
    }
  });

  test('the licence page names author, source and licence of each', () {
    for (final image in FirstAidImage.values) {
      final start = credits.indexOf('\n${image.file}');
      expect(start, isNonNegative, reason: image.file);
      final end = credits.indexOf('\n\n', start + 1);
      final block = credits.substring(start, end < 0 ? null : end);
      expect(block, contains('Author: ${image.author}'), reason: image.file);
      expect(block, contains('Source: ${image.source}'), reason: image.file);
      expect(
        block,
        contains(
          'Licence: ${image.licence.label}'
          '${image.licence.url == null ? '' : ', ${image.licence.url}'}',
        ),
        reason: image.file,
      );
    }
    final entry = thirdPartyLicenses.singleWhere(
      (license) => license.packages.contains('Abbildungen Erste Hilfe'),
    );
    expect(entry.platforms, everyPlatform);
    expect(entry.assets.first, 'assets/licenses/first-aid-images.txt');
    // A share-alike licence travels in full with the pictures under it.
    final used = {for (final image in FirstAidImage.values) image.licence};
    if (used.contains(FirstAidImageLicence.ccBySa30)) {
      expect(entry.assets, contains('assets/licenses/cc-by-sa-3.0.txt'));
    }
    if (used.contains(FirstAidImageLicence.ccBySa40)) {
      expect(entry.assets, contains('assets/licenses/cc-by-sa-4.0.txt'));
    }
    expect(
      File('assets/licenses/cc-by-sa-3.0.txt').readAsStringSync(),
      contains('Attribution-ShareAlike 3.0 Unported'),
    );
    expect(
      File('assets/licenses/cc-by-sa-4.0.txt').readAsStringSync(),
      contains('Attribution-ShareAlike 4.0 International'),
    );
  });

  test('a share-alike picture is never drawn in the app\'s colours', () {
    for (final image in FirstAidImage.values) {
      if (image.licence.shareAlike) {
        expect(image.tintable, isFalse, reason: image.name);
      }
    }
    expect(FirstAidImage.burn.tintable, isTrue);
    expect(FirstAidImage.jellyfish.tintable, isFalse);
    expect(FirstAidImage.choking.tintable, isFalse);
  });

  test('the pictures that were looked at and left out stay out', () {
    // cpr-child: no free picture shows the two-thumb grip. severe-bleeding:
    // no free drawing of a tourniquet. shock: the one free picture lifts
    // the thighs upright, unsupported, where the guide raises the legs
    // about 30 cm. See SOURCES.md.
    for (final id in ['cpr-child', 'severe-bleeding', 'shock']) {
      expect(firstAidActionImagesFor(id), isEmpty, reason: id);
      expect(firstAidPictogramFor(id), isNull, reason: id);
    }
    // Nothing decorates the guides on mental distress.
    for (final guide in firstAidGuidesIn('de', FirstAidGroup.mentalDistress)) {
      expect(firstAidActionImagesFor(guide.id), isEmpty, reason: guide.id);
      expect(firstAidPictogramFor(guide.id), isNull, reason: guide.id);
    }
  });
}

/// The canvas size a WebP file declares, from its header.
(int, int) _webpSize(Uint8List bytes) {
  expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
  expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP');
  final data = ByteData.sublistView(bytes);
  switch (String.fromCharCodes(bytes.sublist(12, 16))) {
    case 'VP8X':
      int read24(int at) =>
          bytes[at] | bytes[at + 1] << 8 | bytes[at + 2] << 16;
      return (read24(24) + 1, read24(27) + 1);
    case 'VP8 ':
      return (
        data.getUint16(26, Endian.little) & 0x3fff,
        data.getUint16(28, Endian.little) & 0x3fff,
      );
    case 'VP8L':
      final bits = data.getUint32(21, Endian.little);
      return ((bits & 0x3fff) + 1, ((bits >> 14) & 0x3fff) + 1);
    case final other:
      fail('unknown WebP chunk $other');
  }
}
