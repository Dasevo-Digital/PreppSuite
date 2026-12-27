import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:preppsuite_flutter/features/maps/application/offline_map_providers.dart';
import 'package:preppsuite_flutter/features/maps/application/personal_place.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:preppsuite_flutter/features/maps/presentation/paper_map_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:printing/printing.dart' show LayoutCallback;

import '../features/maps/paper_map_tile.dart';
import '../features/maps/pmtiles_fixture.dart';
import 'accessibility.dart';

class _FixedMap extends OfflineMapController {
  _FixedMap(this.fixed);

  final OfflineMapState fixed;

  @override
  Future<OfflineMapState> build() async => fixed;
}

class _Places extends PersonalPlaceStore {
  const _Places(this.places);

  final List<PersonalPlace> places;

  @override
  Future<List<PersonalPlace>> load() async => places;
}

/// The middle of tile 14/8634/5383, in Hannover.
const _near = PersonalPlace(
  id: 'meetingPoint.near',
  label: 'Treffpunkt in der Nähe',
  latitude: 52.3757,
  longitude: 9.7229,
);
const _own = PersonalPlace(
  id: 'own',
  label: 'Garten',
  latitude: 52.3800,
  longitude: 9.7300,
);
const _faraway = PersonalPlace(
  id: 'faraway',
  label: 'Tante in Lissabon',
  latitude: 38.72,
  longitude: -9.14,
);

void main() {
  late Directory workspace;
  setUp(() => workspace = Directory.systemTemp.createTempSync('paper'));
  tearDown(() => workspace.deleteSync(recursive: true));

  Future<void> turn(WidgetTester tester, [int turns = 8]) async {
    for (var turn = 0; turn < turns; turn++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Until [done], for work whose reads and pictures each take a turn.
  Future<void> turnUntil(WidgetTester tester, bool Function() done) async {
    for (var tries = 0; tries < 100 && !done(); tries++) {
      await turn(tester, 4);
    }
  }

  /// Shows the screen over an archive with the tiles around Hannover's
  /// centre; [columns] fewer than all is a map that ends on the sheet.
  Future<List<({LayoutCallback build, String title})>> show(
    WidgetTester tester, {
    bool withMap = true,
    int columns = 7,
    LatLng? centre,
    List<PersonalPlace> places = const [_near, _own, _faraway],
    double textScale = 1,
    MapCredit credit = MapCredit.openFreeMap,
  }) async {
    PmTilesArchive? archive;
    if (withMap) {
      await tester.runAsync(() async {
        final tile = paperMapTile(water: true);
        final file = File('${workspace.path}/area.pmtiles')
          ..writeAsBytesSync(
            buildBinaryArchive(
              tiles: {
                for (var x = 0; x < columns; x++)
                  for (var y = 5379; y < 5389; y++) (14, 8631 + x, y): tile,
              },
              bounds: (9.6, 52.3, 9.9, 52.5),
            ),
          );
        archive = await PmTilesArchive.open(
          await FileByteRangeSource.open(file),
        );
      });
      addTearDown(() => unawaited(archive?.close() ?? Future<void>.value()));
    }

    final printed = <({LayoutCallback build, String title})>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          offlineMapProvider.overrideWith(
            () => _FixedMap(
              archive == null
                  ? const OfflineMapState()
                  : OfflineMapState(
                      label: 'Hannover',
                      archive: archive,
                      credit: credit,
                    ),
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: PaperMapScreen(
            centre: centre,
            places: _Places(places),
            printSheet: (build, title) async =>
                printed.add((build: build, title: title)),
          ),
        ),
      ),
    );
    await turn(tester);
    return printed;
  }

  void useTallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  bool ticked(WidgetTester tester, String label) => tester
      .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, label))
      .value!;

  FilledButton button(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton));

  testWidgets('without an offline map it says what is missing', (tester) async {
    useTallScreen(tester);
    await show(tester, withMap: false);

    expect(find.textContaining('auf diesem Gerät ist noch keine'), findsOne);
    expect(find.text('Karte herunterladen'), findsOne);
    expect(find.text('Drucken oder als PDF sichern'), findsNothing);
  });

  testWidgets('a map from MapTiler is not printed, and it says why', (
    tester,
  ) async {
    useTallScreen(tester);
    await show(tester, credit: MapCredit.mapTiler);

    expect(find.textContaining('nur in bezahlten Tarifen'), findsOne);
    expect(find.text('Karte herunterladen'), findsOne);
    expect(find.text('Drucken oder als PDF sichern'), findsNothing);
  });

  testWidgets('prints the sheet around the meeting point, and own places '
      'only when asked to', (tester) async {
    useTallScreen(tester);
    final printed = await show(tester);

    expect(ticked(tester, 'Treffpunkt in der Nähe'), isTrue);
    expect(ticked(tester, 'Garten'), isFalse);
    // Before printing, not after it.
    expect(find.textContaining('Wer das Blatt in die Hand'), findsOne);

    await tester.tap(find.widgetWithText(CheckboxListTile, 'Garten'));
    await tester.pump();
    expect(ticked(tester, 'Garten'), isTrue);

    await tester.tap(find.text('Drucken oder als PDF sichern'));
    await tester.pump();
    expect(find.text('Karte wird gezeichnet …'), findsOne);
    expect(button(tester).onPressed, isNull);
    await turnUntil(tester, () => printed.isNotEmpty);
    await tester.pump();

    expect(printed, hasLength(1));
    // The name of the print job is no place of the household's.
    expect(printed.single.title, 'Umgebungskarte');
    late Uint8List pdf;
    await tester.runAsync(
      () async => pdf = await printed.single.build(PdfPageFormat.a4),
    );
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
    expect(pdf.length, greaterThan(10000));
    expect(button(tester).onPressed, isNotNull);
  });

  testWidgets('says that the map ends before the sheet does', (tester) async {
    useTallScreen(tester);
    await show(tester, columns: 4);

    final partly = find.textContaining('nur zum Teil ab');
    await turnUntil(tester, () => partly.evaluate().isNotEmpty);
    expect(partly, findsOne);
    expect(button(tester).onPressed, isNotNull);
  });

  testWidgets('prints nothing of a place the map does not reach', (
    tester,
  ) async {
    useTallScreen(tester);
    await show(tester, places: const [_faraway]);

    final missing = find.textContaining('nicht bis zu diesem Ort');
    await turnUntil(tester, () => missing.evaluate().isNotEmpty);
    expect(missing, findsOne);
    expect(find.text('Karte herunterladen'), findsOne);
    expect(button(tester).onPressed, isNull);
  });

  testWidgets('opened from the map it takes the map centre', (tester) async {
    useTallScreen(tester);
    await show(tester, centre: const LatLng(52.3757, 9.7229));
    expect(find.text('Kartenmitte'), findsOne);
    expect(button(tester).onPressed, isNotNull);

    // Another scale is another piece of the world.
    expect(find.textContaining('4,8 × 5,'), findsOne);
    await tester.tap(find.textContaining('1:10.000'));
    await tester.pump();
    expect(find.textContaining('1,9 × 2,'), findsOne);
  });

  testWidgets('with no place at all it asks for one', (tester) async {
    useTallScreen(tester);
    await show(tester, places: const []);

    expect(find.textContaining('Noch keine Orte'), findsOne);
    expect(find.textContaining('Wähle zuerst einen Ort'), findsOne);
    expect(button(tester).onPressed, isNull);
  });

  testWidgets('holds on a narrow phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.byType(FilledButton), 200);
    expect(tester.takeException(), isNull);
    await expectAccessible(tester);
  });
}
