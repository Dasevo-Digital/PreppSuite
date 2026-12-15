import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/phone_call.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

import 'accessibility.dart';

/// A call button that does nothing is the worst kind (#135).
void main() {
  Future<List<Uri>> press(
    WidgetTester tester,
    String number,
    Future<bool> Function(Uri uri) launch, {
    ThemeData? theme,
  }) async {
    final asked = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        theme: theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => callNumber(
                context,
                number,
                launch: (uri) {
                  asked.add(uri);
                  return launch(uri);
                },
              ),
              child: const Text('anrufen'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('anrufen'));
    await tester.pumpAndSettle();
    return asked;
  }

  testWidgets('a phone calls, and nothing else happens', (tester) async {
    final asked = await press(tester, '112', (_) async => true);
    expect(asked.single.toString(), 'tel:112');
    expect(find.byType(CannotCallDialog), findsNothing);
  });

  testWidgets('a device without a dialler says so, with the number', (
    tester,
  ) async {
    await press(tester, '112', (_) async => false);
    expect(find.text('Dieses Gerät kann nicht anrufen'), findsOneWidget);
    expect(find.text('112'), findsOneWidget);
  });

  testWidgets('a launcher that throws counts as no call', (tester) async {
    await press(tester, '0531 4700', (_) async => throw StateError('none'));
    expect(find.byType(CannotCallDialog), findsOneWidget);
    // Shown as it was written, dialled as digits.
    expect(find.text('0531 4700'), findsOneWidget);
  });

  testWidgets('at twice the font size on a small phone the number is '
      'first and nothing runs off (#344)', (tester) async {
    useLargeText(tester);
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // A real typeface: the test font draws every digit a full em wide.
    final font = FontLoader('NotoSans')
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
    await tester.runAsync(font.load);
    await press(
      tester,
      '0531 4700',
      (_) async => false,
      theme: ThemeData(fontFamily: 'NotoSans'),
    );

    final number = tester.getRect(find.text('0531 4700'));
    expect(number.top, greaterThanOrEqualTo(0));
    expect(number.bottom, lessThanOrEqualTo(640));
    expect(
      number.top,
      lessThan(
        tester
            .getTopLeft(
              find.textContaining('auf einem Telefon wählen'),
            )
            .dy,
      ),
    );
  });

  test('what goes into the link', () {
    expect(dialableNumber('112'), '112');
    expect(dialableNumber(' 0531 / 47-00 '), '05314700');
    expect(dialableNumber('+49 531 4700'), '+495314700');
    expect(dialableNumber('kein Anschluss'), '');
  });

  // The way a German number is written with its country code (#251).
  test('the bracketed zero after a country code is not dialled', () {
    expect(dialableNumber('+49 (0)171 2345678'), '+491712345678');
    expect(dialableNumber('+49 (0) 531 / 47-00'), '+495314700');
    expect(dialableNumber('0049 (0)531 4700'), '00495314700');
    // Without a country code the brackets are an area code, kept whole.
    expect(dialableNumber('(0531) 4700'), '05314700');
    expect(dialableNumber('0531 (0) 4700'), '053104700');
  });
}
