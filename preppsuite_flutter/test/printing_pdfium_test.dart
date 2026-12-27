import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The desktop packages carry one PDFium, the one that is checked (#513).
///
/// `printing` brings a second, from 2022, and 3.2.0 shipped it. Windows
/// prints through it and gets the app's own build instead; the Linux
/// package goes without, because only `Printing.raster` would load it
/// there. What the packages really hold is looked at by
/// `tool/pdfium_provenance.sh` in every release.
void main() {
  test('nothing in the app draws pages through the printing plugin', () {
    // PdfPreview draws its pages with raster. pdfrx does both here.
    final raster = RegExp(r'Printing\s*\.\s*raster|\bPdfPreview|\bPdfRaster');
    final users = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            raster.hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(users, isEmpty, reason: 'fails under Linux: no PDFium for it there');
  });

  test('both desktops build printing against the checked PDFium', () {
    for (final platform in ['linux', 'windows']) {
      final cmake = File('$platform/CMakeLists.txt').readAsStringSync();
      final set = cmake.indexOf(
        r'preppsuite_printing_pdfium("${FLUTTER_TARGET_PLATFORM}")',
      );
      expect(set, isNonNegative, reason: platform);
      expect(
        set,
        lessThan(cmake.indexOf('\ninclude(flutter/generated_plugins.cmake)')),
        reason: '$platform: before the plugin is added',
      );
    }
    final linux = File('linux/CMakeLists.txt').readAsStringSync();
    expect(linux, contains('list(FILTER PLUGIN_BUNDLED_LIBRARIES EXCLUDE'));
  });
}
