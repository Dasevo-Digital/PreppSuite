import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/app_ui.dart';

import 'accessibility.dart';

/// The numbers in front of first aid, hazardous release and burglary
/// steps (#344).
void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('at $scale times the font size the number fits its circle', (
      tester,
    ) async {
      useLargeText(tester, scale: scale);
      final font = FontLoader('NotoSans')
        ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
      await tester.runAsync(font.load);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'NotoSans'),
          home: Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StepNumberBadge(12),
                StepNumberBadge(
                  12,
                  size: 32,
                  style: ThemeData().textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final badges = find.byType(StepNumberBadge);
      final numbers = find.text('12');
      for (var i = 0; i < 2; i++) {
        final circle = tester.getRect(badges.at(i));
        final number = tester.getRect(numbers.at(i));
        expect(circle.width, greaterThanOrEqualTo(number.width));
        expect(circle.height, greaterThanOrEqualTo(number.height));
      }
      // Grows with the font, so the step text still lines up.
      expect(tester.getSize(badges.first).width, 28 * scale);
    });
  }
}
