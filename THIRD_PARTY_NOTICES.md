# Hinweise zu Komponenten, Daten und Diensten Dritter

Der PreppSuite-Projektcode steht unter der PolyForm Strict License 1.0.0;
siehe [LICENSE](LICENSE).
Bibliotheken, Schriften, Datenquellen und heruntergeladene Inhalte behalten
ihre jeweils eigenen Bedingungen.

## In der App

Unter „Einstellungen“ → „Über PreppSuite“ → „Lizenzen“ zeigt die App
Flutters Lizenzübersicht. Darin stehen zwei Arten von Einträgen:

- Die Dart- und Flutter-Pakete und die Teile der Flutter-Engine trägt
  Flutter selbst ein, jeweils mit der `LICENSE`-Datei des Pakets.
- Alles andere trägt die App beim Start ein
  (`preppsuite_flutter/lib/core/third_party_licenses.dart`), mit dem
  vollständigen Text aus `preppsuite_flutter/assets/licenses/`. Das sind
  die nativen Bibliotheken, die Schrift, die Abbildungen der Erste Hilfe
  und die Hinweise zu Daten. Ein
  Eintrag, der nur zu einer Plattform gehört, erscheint nur dort. Unten
  steht jeder unter dem Namen, unter dem die App ihn einträgt.

Jede Textdatei, die unten genannt ist, trägt die App ein, und jede, die
die App einträgt, ist unten genannt; ein Dateiname ohne Verzeichnis liegt
in `preppsuite_flutter/assets/licenses/`.
`preppsuite_flutter/test/core/third_party_licenses_test.dart` prüft beides.

## Mitgelieferte Komponenten

### In allen Paketen

- SQLite3 Multiple Ciphers 2.6.1 mit SQLite 3.54.0 (über den Build-Hook
  des Pakets `sqlite3`) — MIT, SQLite selbst gemeinfrei. Darin ChaCha20
  und Poly1305 aus libsodium (ISC), AEGIS (MIT), SHA-2 (BSD-3-Clause) und
  gemeinfreier oder CC0-Code: `preppsuite_flutter/assets/licenses/sqlite3mc.txt`
- PDFium chromium/7811 (über `pdfrx`/`pdfium_dart`) — BSD-3-Clause und
  Apache-2.0. Darin FreeType (FTL), HarfBuzz (MIT), ICU (Unicode),
  libjpeg-turbo (IJG, BSD-3-Clause, zlib), OpenJPEG (BSD-2-Clause), Little
  CMS (MIT), Anti-Grain Geometry 2.3, zlib, Abseil (Apache-2.0),
  fast_float (MIT) und unter Android cpu_features (Apache-2.0,
  BSD-2-Clause): `preppsuite_flutter/assets/licenses/pdfium.txt`. Herkunft
  geprüft gegen `tool/pdfium_provenance.txt`
- Noto Sans — OFL-1.1: `preppsuite_flutter/assets/fonts/OFL.txt`
- Zstandard (zstd) — BSD; über die Paketlizenz von `zstandard_native` und
  den Plattformpaketen in Flutters Übersicht
- Angepasste Kopie von `flutter_tts` — MIT, `third_party/flutter_tts/LICENSE`;
  angepasste Kopien von `zstandard_ios` und `zstandard_macos` — BSD,
  `third_party/zstandard_ios/LICENSE` und `third_party/zstandard_macos/LICENSE`;
  angepasste Kopie von `mobile_scanner` 7.5.1 — BSD-3-Clause,
  `third_party/mobile_scanner/LICENSE`. Alle vier als Pakete in Flutters
  Übersicht

### Übersetzer

Die Übersetzungs-Engine aus `mozilla/translations` (Verzeichnis
`inference/`) ist in den Paketen für macOS, Linux, Windows und Android
arm64 und in der iOS-App, statisch gebunden. Quelle
`github.com/mozilla/translations`; Commit und die sechs geänderten
Stellen in `preppsuite_flutter/native/translate/translate_source.sh`.
Die Texte liegen in `preppsuite_flutter/assets/licenses/`:

- Mozilla Translations, die Engine (bergamot-translator 0.6.0) — MPL-2.0:
  `mpl-2.0.txt`
- Marian 1.9.56 — MIT: `marian.txt`
- SentencePiece — Apache-2.0: `sentencepiece.txt` mit `apache-2.0.txt`;
  darin Protocol Buffers lite (BSD-3-Clause): `protobuf.txt`, Abseil
  (Apache-2.0): `abseil-sentencepiece.txt`, Darts-clone (BSD-2-Clause):
  `darts-clone.txt` und esaxx (MIT): `esaxx.txt`
- Ruy — Apache-2.0: `ruy.txt`; darin cpuinfo (BSD-2-Clause):
  `cpuinfo.txt` und clog (BSD-2-Clause): `clog.txt`
- intgemm (nur x86-64: macOS Intel, Linux, Windows) — MIT: `intgemm.txt`
- simd_utils (nur ARM) — BSD-2-Clause: `simd-utils.txt`
- ssplit-cpp — Apache-2.0: `ssplit-cpp.txt`. Die Präfixlisten unter
  LGPL-2.1 sind nicht im Paket
- PCRE2 10.39 mit JIT — BSD-3-Clause mit Ausnahme für Binärpakete:
  `pcre2.txt`
- In Marian enthalten: yaml-cpp (MIT): `yaml-cpp.txt`, zlib 1.2.11 (zlib):
  `zlib-marian.txt`, Teile von faiss (MIT): `faiss.txt`, Pathie
  (BSD-2-Clause): `pathie-cpp.txt`, phf (MIT): `phf.txt`, cnpy (MIT):
  `cnpy.txt`, spdlog mit fmt (MIT, BSD-2-Clause): `spdlog.txt`, CLI11
  (BSD-3-Clause): `cli11.txt`, half_float (BSD-3-Clause): `half-float.txt`,
  mio (MIT): `mio.txt`, zstr (MIT): `zstr.txt`, ThreadPool (zlib):
  `threadpool.txt`, sse_mathfun (zlib, nur x86-64): `sse-mathfun.txt` und
  ExceptionWithCallStack aus CNTK (MIT): `exception-with-call-stack.txt`

### Nur Android

- zxing-cpp für Android 2.3.0 (Strichcodes und QR-Codes) — Apache-2.0:
  `preppsuite_flutter/assets/licenses/zxing-cpp.txt`
- Tesseract OCR 5.5.1 — Apache-2.0:
  `preppsuite_flutter/assets/licenses/tesseract.txt`
- Tesseract4Android 4.9.0 — Apache-2.0:
  `preppsuite_flutter/assets/licenses/tesseract4android.txt`; darin
  Leptonica 1.85.0 (BSD-2-Clause):
  `preppsuite_flutter/assets/licenses/leptonica.txt`, libjpeg 9f der
  Independent JPEG Group: `preppsuite_flutter/assets/licenses/libjpeg.txt`
  und libpng 1.6.48 (PNG Reference Library License 2):
  `preppsuite_flutter/assets/licenses/libpng.txt`
- Tesseract-Sprachdaten `tessdata_fast` Deutsch und Englisch — Apache-2.0:
  `preppsuite_flutter/assets/licenses/tessdata-fast.txt`, auch
  `third_party/tessdata_fast/LICENSE`. Die Daten weiterer Sprachen sind
  nicht im Paket: die Android-App lädt sie auf Wunsch aus derselben
  Quelle, mit festgeschriebenen Prüfsummen (`third_party/tessdata_fast/README.md`)
- AndroidX (darunter CameraX, Glance, WorkManager, Room), die
  Kotlin-Standardbibliothek, kotlinx.coroutines, Dagger und Jakarta
  Dependency Injection — Apache-2.0:
  `preppsuite_flutter/assets/licenses/androidx.txt`. Glance enthält eine
  Kopie von Protocol Buffers (oben)
- Google Play services (location, base, basement, tasks), über das
  Ortungs-Plugin — Android Software Development Kit License:
  `preppsuite_flutter/assets/licenses/google-play-services.txt`

Für alle Apache-2.0-Komponenten steht der Lizenztext einmal in
`preppsuite_flutter/assets/licenses/apache-2.0.txt`; die App hängt ihn an
jeden dieser Einträge an.

### Nur Windows

- Visual-C++-Laufzeit (Microsoft Visual C++ Runtime: `vcruntime140*.dll`,
  `msvcp140*.dll`, `concrt140.dll`) neben der `PreppSuite.exe` — Microsoft Software License
  Terms für Visual Studio, verteilbarer Code:
  `preppsuite_flutter/assets/licenses/vc-runtime.txt`
- `WebView2Loader.dll` aus dem WebView2 SDK 1.0.4258.31 (über
  `desktop_webview_window`) — BSD-3-Clause:
  `preppsuite_flutter/assets/licenses/webview2.txt`
- Windows Implementation Libraries im selben Plugin — MIT:
  `preppsuite_flutter/assets/licenses/wil.txt`
- mingw-w64-Laufzeit und winpthreads, statisch in der Übersetzer-DLL —
  MIT, BSD und gemeinfrei: `preppsuite_flutter/assets/licenses/mingw-w64.txt`.
  libstdc++ und libgcc, ebenfalls statisch, stehen unter der GPL-3.0 mit
  der GCC Runtime Library Exception, die an das Programm keine Bedingungen
  knüpft

### Nur im Quellcode

- Testdaten der Stemmer (nicht in den Paketen):
  Auszüge aus Snowballs Testvokabular und erwarteter Ausgabe,
  `preppsuite_flutter/test/fixtures/stems/*_stems.csv` — BSD-3-Clause,
  Copyright (c) 2001 Dr Martin Porter, (c) 2004, 2005 Richard Boulton;
  Quelle `github.com/snowballstem/snowball-data`. Die Stemmer selbst sind
  eigene Übertragungen der Snowball-Algorithmen.

### Weitere Flutter- und Dart-Abhängigkeiten

Jeweilige Paketlizenz; Flutter trägt sie in seine Lizenzübersicht ein.

## Abbildungen Erste Hilfe

Die Erste-Hilfe-Anleitungen zeigen Bilder anderer Urheber unter freien
Lizenzen (#172), in allen Paketen. Jede Datei steht mit Original,
Urheber, Lizenz und Bearbeitung in
`preppsuite_flutter/assets/first_aid/SOURCES.md`. In der App stehen sie
unter „Abbildungen Erste Hilfe“: die Liste je Bild in
`first-aid-images.txt`, dazu die Lizenztexte `cc-by-sa-3.0.txt` und
`cc-by-sa-4.0.txt`.

- Herzdruckmassage und Defibrillator: Francesca Moretti, über Wikimedia
  Commons — CC0 1.0
- Lage der Defibrillator-Elektroden: Hariadhi, über Wikimedia Commons —
  CC BY-SA 4.0
- Stabile Seitenlage: Laboratoires Servier (Servier Medical Art), über
  Wikimedia Commons — CC BY-SA 3.0
- Ersticken, Nasenbluten, Herzinfarkt: TenarAiuola, über Wikimedia
  Commons — CC BY-SA 3.0
- Zecke entfernen: CDC, Vektorfassung von Pixelsquid nach Doc James, über
  Wikimedia Commons — gemeinfrei
- Schlaganfall: Another-anon-artist-234, über Wikimedia Commons — CC0 1.0
- 15 Piktogramme: Health Icons von Resolve to Save Lives — CC0 1.0
- Piktogramme Qualle und Rettungsring: OpenMoji – the open-source emoji
  and icon project — CC BY-SA 4.0

Die Bilder sind nur verkleinert und als WebP gespeichert, die SVG-Vorlagen
in ihren eigenen Maßen gerastert; nichts ist beschnitten, umgefärbt oder
beschriftet. Nur die einfarbigen, gemeinfreien Health-Icons-Piktogramme
färbt die App in ihre eigene Farbe.

## Karten und Datenbanken

Die App zeigt die Quelle jeweils dort, wo sie Daten anzeigt. In der
Lizenzübersicht stehen sie zusätzlich:

- OpenStreetMap-Daten, Overpass, Nominatim und Schutzraumdaten —
  ODbL-1.0: `preppsuite_flutter/assets/licenses/openstreetmap.txt`
- OpenMapTiles-Kartenstil — CC-BY-4.0, abgeleitet von OSM Liberty:
  `preppsuite_flutter/assets/licenses/openmaptiles.txt`
- OpenFreeMap und optional MapTiler — Bedingungen des jeweiligen
  Anbieters: `preppsuite_flutter/assets/licenses/openfreemap.txt`
- Open Food Facts — ODbL-1.0:
  `preppsuite_flutter/assets/licenses/open-food-facts.txt`
- BBK, MeteoAlarm, DWD (auch die mitgelieferte Warnzellenliste
  `assets/dwd_warncells.csv`), BfS-ODL-Messnetz (Datenlizenz Deutschland –
  Namensnennung – Version 2.0), Umweltbundesamt, PEGELONLINE, BKG,
  Autobahn GmbH, WWBOTA, die Notfalltreffpunkte der Schweiz (BABS,
  opendata.swiss) und die öffentlichen Schutzräume Norwegens (DSB, Norsk
  lisens for offentlige data, NLOD) — Bedingungen und Quellenhinweise des
  jeweiligen Herausgebers, in der App zusammen unter „Public data
  sources“:
  `preppsuite_flutter/assets/licenses/public-data-sources.txt`

## Heruntergeladene Inhalte

Kiwix-/ZIM-Archive, selbst zusammengestellte Erste-Hilfe-Pakete und die
Übersetzungsmodelle werden nicht als Teil des Projektcodes lizenziert und
liegen nicht im Paket. Jedes Archiv beziehungsweise jede Mediendatei
behält ihre eigene Lizenz.

- Kiwix-Archive; Wikipedia unter CC BY-SA:
  `preppsuite_flutter/assets/licenses/kiwix-wikipedia.txt`
- Die Übersetzungsmodelle sind die von Firefox (Firefox Translations
  models), MPL-2.0, und werden aus Mozillas Remote Settings geladen:
  `preppsuite_flutter/assets/licenses/firefox-translations-models.txt`
- Urheber, Quelle und Lizenz eines Erste-Hilfe-Videos müssen im
  Paketmanifest einzeln angegeben werden; die App zeigt sie unter dem
  Video.

## Eigene Inhalte

Nicht von Dritten und deshalb nicht in der Lizenzübersicht:

- Die Bilder des Kindercomics „Mila und Nuss“, ausgeschnitten aus den
  drei PDF-Fassungen (`tool/comic/cut_panels.py`); die Figuren sind die
  der App.
- Der Metronomton `assets/sounds/metronome_click.wav`, selbst erzeugt
  (`docs/erste-hilfe.md`), und die Strichzeichnungen der Erste Hilfe, die
  im Code gezeichnet werden. Die Bilder neben den Anleitungen sind nicht
  eigene Inhalte; sie stehen oben unter „Abbildungen Erste Hilfe“.

## Frühere Fassungen

Die Desktop-Pakete bis einschließlich 2.5.7 enthielten zusätzlich
xapian-core 1.4.32 (GPL-2.0-or-later), statisch gebunden in der
Volltext-Schicht `native/zim_xapian`. Seit 2.5.8 ist sie entfernt (#186).
