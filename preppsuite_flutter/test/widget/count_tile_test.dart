import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/household/presentation/count_tile.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

import 'accessibility.dart';

/// The head counts at the font sizes people actually set (#344).
void main() {
  Future<void> pump(WidgetTester tester, {required double scale}) async {
    useLargeText(tester, scale: scale);
    // A real typeface: the test font draws every letter a full em wide,
    // twice what a word takes on a telephone.
    final font = FontLoader('NotoSans')
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
    await tester.runAsync(font.load);
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        theme: ThemeData(fontFamily: 'NotoSans'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ListView(
            children: [
              CountTile(
                icon: Icons.person_outline,
                label: 'Erwachsene',
                value: 12,
                minimum: 1,
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Whether the label is on one line: a word broken in the middle
  /// takes two.
  bool oneLine(WidgetTester tester) {
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text('Erwachsene'),
    );
    return paragraph
            .getBoxesForSelection(
              const TextSelection(baseOffset: 0, extentOffset: 10),
            )
            .map((box) => box.top)
            .toSet()
            .length ==
        1;
  }

  testWidgets('at the usual size the buttons sit beside the label', (
    tester,
  ) async {
    await pump(tester, scale: 1);
    expect(oneLine(tester), isTrue);
    final label = tester.getCenter(find.text('Erwachsene'));
    final minus = tester.getCenter(find.byTooltip('Einer weniger: Erwachsene'));
    expect((label.dy - minus.dy).abs(), lessThan(4));
  });

  testWidgets('at twice the size the word stays whole and the buttons '
      'go beneath it', (tester) async {
    await pump(tester, scale: 2);
    expect(oneLine(tester), isTrue);
    expect(
      tester.getTopLeft(find.byTooltip('Einer weniger: Erwachsene')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.text('Erwachsene')).dy),
    );
    expect(find.byTooltip('Einer mehr: Erwachsene'), findsOneWidget);
    await expectAccessible(tester);
  });
}
