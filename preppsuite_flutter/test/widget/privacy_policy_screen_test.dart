import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/app_destinations.dart';
import 'package:preppsuite_flutter/features/settings/application/privacy_policy.dart';
import 'package:preppsuite_flutter/features/settings/presentation/privacy_policy_screen.dart';
import 'package:preppsuite_flutter/features/settings/presentation/settings_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

/// "Datenschutz" under "Über PreppSuite" (#425): App Store review wants the
/// privacy policy inside the app, and this app has to show it offline.
void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    String language = 'de',
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    );
  }

  /// The asset is read through the platform channel, which a widget test
  /// answers outside its fake clock.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  Finder text(String part) => find.textContaining(part, findRichText: true);

  test('every build has it, store builds included', () {
    expect(
      aboutCards(store: true).whereType<PrivacyPolicyCard>(),
      hasLength(1),
    );
    expect(
      aboutCards(store: false).whereType<PrivacyPolicyCard>(),
      hasLength(1),
    );
    // And the search finds it under its German and English name.
    final privacy = appDestinations().where((d) => d.id == 'privacy');
    expect(privacy, hasLength(1));
    expect(privacy.single.aliases, containsAll(['datenschutz', 'privacy']));
  });

  testWidgets('the entry opens the German notes, without a network', (
    tester,
  ) async {
    await pump(tester, const PrivacyPolicyCard(address: ''));
    expect(find.text('Datenschutz'), findsOneWidget);

    await tester.tap(find.text('Datenschutz'));
    await settle(tester);

    expect(text('Datenschutzhinweise für PreppSuite'), findsOneWidget);
    expect(text('Kurzfassung'), findsOneWidget);
    expect(text('Fassung im Netz:'), findsNothing);
  });

  testWidgets('English and Spanish get their own text', (tester) async {
    await pump(
      tester,
      const PrivacyPolicyScreen(address: ''),
      language: 'en',
    );
    await settle(tester);
    expect(text('Privacy notes for PreppSuite'), findsOneWidget);

    await pump(
      tester,
      const PrivacyPolicyScreen(address: ''),
      language: 'es',
    );
    await settle(tester);
    expect(text('Información sobre privacidad de PreppSuite'), findsOneWidget);
  });

  testWidgets('a build without PREPPSUITE_PRIVACY_URL shows no link', (
    tester,
  ) async {
    await pump(tester, const PrivacyPolicyScreen());
    await settle(tester);

    expect(text('Datenschutzhinweise für PreppSuite'), findsOneWidget);
    // What was built here; a run given the define shows its link.
    expect(
      text('Fassung im Netz:'),
      privacyPolicyAddress.isEmpty ? findsNothing : findsOneWidget,
    );
  });

  testWidgets('with an address it names it and opens exactly that page', (
    tester,
  ) async {
    final opened = <Uri>[];
    await pump(
      tester,
      PrivacyPolicyScreen(
        address: 'https://example.org/preppsuite/datenschutz',
        launch: (uri) async {
          opened.add(uri);
          return true;
        },
      ),
    );
    await settle(tester);

    final link = find.text(
      'Fassung im Netz: example.org/preppsuite/datenschutz',
    );
    expect(link, findsOneWidget);
    expect(opened, isEmpty, reason: 'nothing opens before the tap');

    await tester.tap(link);
    await tester.pump();

    expect(opened, [Uri.parse('https://example.org/preppsuite/datenschutz')]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('an address that is not https is no link', (tester) async {
    await pump(
      tester,
      const PrivacyPolicyScreen(address: 'http://example.org/datenschutz'),
    );
    await settle(tester);

    expect(text('Datenschutzhinweise für PreppSuite'), findsOneWidget);
    expect(text('Fassung im Netz:'), findsNothing);
  });

  testWidgets('says where the page is when no browser opens', (tester) async {
    await pump(
      tester,
      PrivacyPolicyScreen(
        address: 'https://example.org/datenschutz',
        launch: (uri) async => false,
      ),
    );
    await settle(tester);

    await tester.tap(find.text('Fassung im Netz: example.org/datenschutz'));
    await tester.pump();

    expect(
      find.text(
        'Der Browser ließ sich nicht öffnen. '
        'Die Adresse lautet example.org/datenschutz.',
      ),
      findsOneWidget,
    );
  });
}
