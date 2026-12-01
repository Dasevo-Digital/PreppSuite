import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What PreppSuite carries or shows that is somebody else's, and that
/// Flutter's own licence list does not name (#354).
///
/// Flutter lists every Dart and Flutter package by the `LICENSE` file at
/// its root, and its engine's own parts. It cannot see what a build hook
/// downloads (SQLite3 Multiple Ciphers, PDFium), what
/// `native/translate` builds, what Gradle puts into the APK, what CMake
/// puts beside the Windows executable, or the data the app reads. Those
/// are listed here, each with its full licence text as an asset under
/// `assets/licenses/`, and `THIRD_PARTY_NOTICES.md` names the same files:
/// `third_party_licenses_test.dart` holds the two to each other.
///
/// Where the texts come from, so that a new version can be checked
/// against its own: the translator's from the sources
/// `native/translate/translate_source.sh` fetches (the engine's
/// `LICENSE`, `marian-fork/`, `3rd_party/ssplit-cpp/` and PCRE2's
/// `LICENCE`); PDFium's from the branch named in `pdfium.txt` and the
/// revisions its `DEPS` pins, the selection being the one
/// `bblanchon/pdfium-binaries` ships beside the library; SQLite3 Multiple
/// Ciphers' from its tag and the headers of the cipher code inside;
/// Tesseract4Android's from its tag, which names the versions of
/// Leptonica, libjpeg and libpng; the WebView2 SDK's from its NuGet
/// package; the Creative Commons licences from the `legalcode.txt` beside
/// each licence on creativecommons.org. The notes on data and on the
/// Android and Windows runtimes, and the list of first aid pictures, are
/// this project's own wording and say only what the repository documents
/// or the packages show.
@immutable
class ThirdPartyLicense {
  const ThirdPartyLicense(
    this.packages,
    this.assets, {
    this.platforms = everyPlatform,
  });

  /// The names the licence page lists it under.
  final List<String> packages;

  /// Asset paths, read and joined in this order. A component under the
  /// Apache License carries a short notice of its own and the shared
  /// [apacheLicense] after it.
  final List<String> assets;

  /// Where it is in the package. Elsewhere it is not shown.
  final Set<TargetPlatform> platforms;
}

/// The platforms a release goes to.
const everyPlatform = {
  TargetPlatform.android,
  TargetPlatform.iOS,
  TargetPlatform.macOS,
  TargetPlatform.linux,
  TargetPlatform.windows,
};

/// The translator's int8 products and its SSE maths on x86-64: the Intel
/// half of the macOS package, Linux and Windows.
const _x86 = {
  TargetPlatform.macOS,
  TargetPlatform.linux,
  TargetPlatform.windows,
};

/// The translator's SSE emulation on ARM.
const _arm = {TargetPlatform.macOS, TargetPlatform.iOS, TargetPlatform.android};

const _android = {TargetPlatform.android};
const _windows = {TargetPlatform.windows};

const _dir = 'assets/licenses';
const apacheLicense = '$_dir/apache-2.0.txt';

const thirdPartyLicenses = <ThirdPartyLicense>[
  // In every package.
  ThirdPartyLicense(['SQLite3 Multiple Ciphers'], ['$_dir/sqlite3mc.txt']),
  ThirdPartyLicense(['PDFium'], ['$_dir/pdfium.txt']),
  ThirdPartyLicense(['Noto Sans'], ['assets/fonts/OFL.txt']),
  // The pictures beside the first aid guides (#172): each one with its
  // author, source and licence, then the two share-alike licences in
  // full. The list is held to features/first_aid/application/
  // first_aid_images.dart by first_aid_images_test.dart.
  ThirdPartyLicense(
    ['Abbildungen Erste Hilfe'],
    [
      '$_dir/first-aid-images.txt',
      '$_dir/cc-by-sa-3.0.txt',
      '$_dir/cc-by-sa-4.0.txt',
    ],
  ),

  // The offline translator, native/translate.
  ThirdPartyLicense(['Mozilla Translations'], ['$_dir/mpl-2.0.txt']),
  ThirdPartyLicense(['Marian'], ['$_dir/marian.txt']),
  ThirdPartyLicense(
    ['SentencePiece'],
    ['$_dir/sentencepiece.txt', apacheLicense],
  ),
  ThirdPartyLicense(['Protocol Buffers'], ['$_dir/protobuf.txt']),
  ThirdPartyLicense(
    ['Abseil (SentencePiece)'],
    ['$_dir/abseil-sentencepiece.txt', apacheLicense],
  ),
  ThirdPartyLicense(['Darts-clone'], ['$_dir/darts-clone.txt']),
  ThirdPartyLicense(['esaxx'], ['$_dir/esaxx.txt']),
  ThirdPartyLicense(['Ruy'], ['$_dir/ruy.txt', apacheLicense]),
  ThirdPartyLicense(['cpuinfo'], ['$_dir/cpuinfo.txt']),
  ThirdPartyLicense(['clog'], ['$_dir/clog.txt']),
  ThirdPartyLicense(['intgemm'], ['$_dir/intgemm.txt'], platforms: _x86),
  ThirdPartyLicense(['simd_utils'], ['$_dir/simd-utils.txt'], platforms: _arm),
  ThirdPartyLicense(['ssplit-cpp'], ['$_dir/ssplit-cpp.txt', apacheLicense]),
  ThirdPartyLicense(['PCRE2'], ['$_dir/pcre2.txt']),
  ThirdPartyLicense(['yaml-cpp'], ['$_dir/yaml-cpp.txt']),
  ThirdPartyLicense(['zlib 1.2.11 (Marian)'], ['$_dir/zlib-marian.txt']),
  ThirdPartyLicense(['faiss'], ['$_dir/faiss.txt']),
  ThirdPartyLicense(['Pathie'], ['$_dir/pathie-cpp.txt']),
  ThirdPartyLicense(['phf'], ['$_dir/phf.txt']),
  ThirdPartyLicense(['cnpy'], ['$_dir/cnpy.txt']),
  ThirdPartyLicense(['spdlog'], ['$_dir/spdlog.txt']),
  ThirdPartyLicense(['CLI11'], ['$_dir/cli11.txt']),
  ThirdPartyLicense(['half_float'], ['$_dir/half-float.txt']),
  ThirdPartyLicense(['mio'], ['$_dir/mio.txt']),
  ThirdPartyLicense(['zstr'], ['$_dir/zstr.txt']),
  ThirdPartyLicense(['ThreadPool'], ['$_dir/threadpool.txt']),
  ThirdPartyLicense(
    ['sse_mathfun'],
    ['$_dir/sse-mathfun.txt'],
    platforms: _x86,
  ),
  ThirdPartyLicense(
    ['ExceptionWithCallStack (CNTK)'],
    ['$_dir/exception-with-call-stack.txt'],
  ),

  // Android only: Gradle and the scanner and OCR libraries.
  ThirdPartyLicense(
    ['zxing-cpp'],
    ['$_dir/zxing-cpp.txt', apacheLicense],
    platforms: _android,
  ),
  ThirdPartyLicense(
    ['Tesseract OCR'],
    ['$_dir/tesseract.txt', apacheLicense],
    platforms: _android,
  ),
  ThirdPartyLicense(
    ['Tesseract4Android'],
    ['$_dir/tesseract4android.txt', apacheLicense],
    platforms: _android,
  ),
  ThirdPartyLicense(
    ['Leptonica'],
    ['$_dir/leptonica.txt'],
    platforms: _android,
  ),
  ThirdPartyLicense(
    ['libjpeg (IJG)'],
    ['$_dir/libjpeg.txt'],
    platforms: _android,
  ),
  ThirdPartyLicense(
    ['libpng (Tesseract4Android)'],
    ['$_dir/libpng.txt'],
    platforms: _android,
  ),
  ThirdPartyLicense(
    ['tessdata_fast'],
    ['$_dir/tessdata-fast.txt', apacheLicense],
    platforms: _android,
  ),
  ThirdPartyLicense(
    [
      'AndroidX',
      'Kotlin',
      'kotlinx.coroutines',
      'Dagger',
      'Jakarta Dependency Injection',
    ],
    ['$_dir/androidx.txt', apacheLicense],
    platforms: _android,
  ),
  ThirdPartyLicense(
    ['Google Play services'],
    ['$_dir/google-play-services.txt'],
    platforms: _android,
  ),

  // Windows only: beside the executable or inside a DLL.
  ThirdPartyLicense(
    ['Microsoft Visual C++ Runtime'],
    ['$_dir/vc-runtime.txt'],
    platforms: _windows,
  ),
  ThirdPartyLicense(
    ['WebView2 SDK'],
    ['$_dir/webview2.txt'],
    platforms: _windows,
  ),
  ThirdPartyLicense(
    ['Windows Implementation Libraries'],
    ['$_dir/wil.txt'],
    platforms: _windows,
  ),
  ThirdPartyLicense(
    ['mingw-w64'],
    ['$_dir/mingw-w64.txt'],
    platforms: _windows,
  ),

  // Data the app reads and content the person downloads. Not code, and
  // not in the package, but named where the licences are.
  ThirdPartyLicense(['OpenStreetMap'], ['$_dir/openstreetmap.txt']),
  ThirdPartyLicense(['OpenMapTiles'], ['$_dir/openmaptiles.txt']),
  ThirdPartyLicense(['OpenFreeMap', 'MapTiler'], ['$_dir/openfreemap.txt']),
  ThirdPartyLicense(['Open Food Facts'], ['$_dir/open-food-facts.txt']),
  ThirdPartyLicense(['Kiwix', 'Wikipedia'], ['$_dir/kiwix-wikipedia.txt']),
  ThirdPartyLicense(
    ['Firefox Translations models'],
    ['$_dir/firefox-translations-models.txt'],
  ),
  ThirdPartyLicense(
    ['Public data sources'],
    ['$_dir/public-data-sources.txt'],
  ),
];

var _registered = false;

/// Adds [thirdPartyLicenses] to Flutter's licence list, once per run.
///
/// Called at start. It costs nothing there: the registry asks for the
/// entries only when the licence page opens, and that is when the texts
/// are read.
void registerThirdPartyLicenses() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(
    () => thirdPartyLicenseEntries(defaultTargetPlatform),
  );
}

/// The entries for [platform], with their texts read from [bundle].
Stream<LicenseEntry> thirdPartyLicenseEntries(
  TargetPlatform platform, {
  AssetBundle? bundle,
}) async* {
  final assets = bundle ?? rootBundle;
  for (final license in thirdPartyLicenses) {
    if (!license.platforms.contains(platform)) continue;
    final texts = [
      for (final path in license.assets) await assets.loadString(path),
    ];
    yield LicenseEntryWithLineBreaks(license.packages, texts.join('\n\n'));
  }
}
