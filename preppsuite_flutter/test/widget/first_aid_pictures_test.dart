import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/first_aid/application/first_aid_guides_de.dart';
import 'package:preppsuite_flutter/features/first_aid/application/first_aid_images.dart';
import 'package:preppsuite_flutter/features/first_aid/application/first_aid_providers.dart';
import 'package:preppsuite_flutter/features/first_aid/presentation/first_aid_drawings.dart';
import 'package:preppsuite_flutter/features/first_aid/presentation/first_aid_guide_screen.dart';
import 'package:preppsuite_flutter/features/first_aid/presentation/first_aid_pictures.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

import 'accessibility.dart';

/// #172: the guides show free-licensed pictures where the drawn charts
/// were -- in both languages, since they carry no words -- and say what
/// each one shows to somebody who cannot see it.
void main() {
  Future<void> show(
    WidgetTester tester,
    String guideId, {
    Locale locale = const Locale('de'),
    double width = 420,
  }) async {
    tester.view.physicalSize = Size(width, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          installedFirstAidPackProvider.overrideWith(
            (ref) async => InstalledFirstAidPack.none,
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: FirstAidGuideScreen(guideId: guideId),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder pictureOf(FirstAidImage image) => find.byWidgetPredicate(
    (widget) =>
        widget is Image &&
        widget.image is ResizeImage &&
        (widget.image as ResizeImage).imageProvider is AssetImage &&
        ((widget.image as ResizeImage).imageProvider as AssetImage).assetName ==
            image.asset,
  );

  testWidgets('a guide shows its pictures in the drawing\'s place, each '
      'described', (tester) async {
    await show(tester, 'cpr-adult');

    expect(find.byType(FirstAidImageStrip), findsOneWidget);
    expect(find.byType(FirstAidDrawingView), findsNothing);
    expect(pictureOf(FirstAidImage.cprCompressions), findsOneWidget);
    expect(pictureOf(FirstAidImage.cprHandPosition), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Herzdruckmassage von der Seite: Arme gestreckt, die Hände '
        'übereinander auf der Mitte des Brustkorbs.',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'Die Hände von oben gesehen: Finger verschränkt, auf der Mitte des '
        'Brustkorbs.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('two pictures share one row on a telephone', (tester) async {
    await show(tester, 'aed', width: 360);

    final first = tester.getRect(pictureOf(FirstAidImage.aedDevice));
    final second = tester.getRect(pictureOf(FirstAidImage.aedElectrodes));
    expect(first.top, second.top);
    expect(first.height, second.height);
    expect(second.right, lessThanOrEqualTo(360 - 16));
  });

  testWidgets('the English guide shows the same picture, described in '
      'English', (tester) async {
    await show(tester, 'choking', locale: const Locale('en'));

    expect(pictureOf(FirstAidImage.choking), findsOneWidget);
    expect(find.byType(FirstAidDrawingView), findsNothing);
    expect(
      find.bySemanticsLabel(
        'Two pictures: blows between the shoulder blades with the upper body '
        'bent forward, then abdominal thrusts from behind.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('in Spanish the guide is German and the description Spanish', (
    tester,
  ) async {
    await show(tester, 'nosebleed', locale: const Locale('es'));

    expect(find.text('Nasenbluten'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'La cabeza inclinada hacia delante y las aletas de la nariz apretadas.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a picture opens full size, with whose it is', (tester) async {
    await show(tester, 'heart-attack');

    await tester.tap(pictureOf(FirstAidImage.heartAttack));
    await tester.pumpAndSettle();

    expect(find.byType(FirstAidImageScreen), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('Herzinfarkt'), findsOneWidget);
    expect(find.text('Bild: TenarAiuola, CC BY-SA 3.0'), findsOneWidget);
  });

  testWidgets('a pictogram stands beside the opening line, described', (
    tester,
  ) async {
    await show(tester, 'burns');

    expect(find.byType(FirstAidPictogramView), findsOneWidget);
    expect(find.byType(FirstAidImageStrip), findsNothing);
    expect(find.bySemanticsLabel('Symbol: Hand mit Flamme'), findsOneWidget);
  });

  testWidgets('a share-alike pictogram keeps its own colours', (
    tester,
  ) async {
    await show(tester, 'jellyfish');
    final jellyfish = tester.widget<Image>(
      find.descendant(
        of: find.byType(FirstAidPictogramView),
        matching: find.byType(Image),
      ),
    );
    expect(jellyfish.color, isNull);

    await show(tester, 'poisoning');
    final poison = tester.widget<Image>(
      find.descendant(
        of: find.byType(FirstAidPictogramView),
        matching: find.byType(Image),
      ),
    );
    expect(poison.color, isNotNull);
  });

  testWidgets('a guide without a picture keeps its drawing', (tester) async {
    await show(tester, 'severe-bleeding');

    expect(find.byType(FirstAidImageStrip), findsNothing);
    expect(find.byType(FirstAidPictogramView), findsNothing);
    expect(find.byType(FirstAidDrawingView), findsOneWidget);
  });

  testWidgets('every guide opens in both languages with what it is given', (
    tester,
  ) async {
    for (final guide in firstAidGuidesDe) {
      for (final locale in const [Locale('de'), Locale('en')]) {
        await show(tester, guide.id, locale: locale);
        final images = firstAidActionImagesFor(guide.id);
        expect(
          find.byType(FirstAidImageStrip),
          images.isEmpty ? findsNothing : findsOneWidget,
          reason: '${guide.id} $locale',
        );
        for (final image in images) {
          expect(pictureOf(image), findsOneWidget, reason: image.name);
        }
        expect(
          find.byType(FirstAidPictogramView),
          firstAidPictogramFor(guide.id) == null
              ? findsNothing
              : findsOneWidget,
          reason: '${guide.id} $locale',
        );
        expect(tester.takeException(), isNull, reason: guide.id);
      }
    }
  });

  testWidgets('a guide with pictures meets the accessibility guidelines', (
    tester,
  ) async {
    await show(tester, 'cpr-adult');
    await expectAccessible(tester);
  });

  testWidgets('a guide with a pictogram meets the accessibility guidelines', (
    tester,
  ) async {
    await show(tester, 'snakebite');
    await expectAccessible(tester);
  });
}
