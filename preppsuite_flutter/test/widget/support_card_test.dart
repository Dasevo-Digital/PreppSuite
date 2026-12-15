import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/store_build.dart';
import 'package:preppsuite_flutter/features/settings/presentation/settings_screen.dart';
import 'package:preppsuite_flutter/features/settings/presentation/support_card.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

void main() {
  Future<void> pumpCard(
    WidgetTester tester,
    Future<bool> Function(Uri uri) launch,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SupportCard(launch: launch)),
      ),
    );
  }

  testWidgets('names the address and opens exactly that page', (
    tester,
  ) async {
    final opened = <Uri>[];
    await pumpCard(tester, (uri) async {
      opened.add(uri);
      return true;
    });

    expect(find.text('PreppSuite unterstützen'), findsOneWidget);
    // The literal, not SupportCard.address: a changed link should make
    // this test say so.
    await tester.tap(find.text('ko-fi.com/superkuh86'));
    await tester.pump();

    expect(opened, [Uri.parse('https://ko-fi.com/superkuh86')]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('says where the page is when no browser opens', (tester) async {
    await pumpCard(tester, (uri) async => throw StateError('no browser'));

    await tester.tap(find.text('ko-fi.com/superkuh86'));
    await tester.pump();

    expect(
      find.text(
        'Der Browser ließ sich nicht öffnen. '
        'Die Adresse lautet ko-fi.com/superkuh86.',
      ),
      findsOneWidget,
    );
  });

  test('an app-store build leaves the link out, these packages keep it', () {
    // #197: Apple and Google allow tips only through their own payment.
    expect(aboutCards(store: true).whereType<SupportCard>(), isEmpty);
    expect(aboutCards(store: false).whereType<SupportCard>(), hasLength(1));
    // What was built here, without --dart-define=PREPPSUITE_STORE=true.
    expect(
      aboutCards().whereType<SupportCard>(),
      storeBuild ? isEmpty : hasLength(1),
    );
  });

  test('the line under "Über PreppSuite" names only what is there (#464)', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      final store = aboutSubtitle(l10n, store: true);
      final direct = aboutSubtitle(l10n, store: false);
      expect(store, isNot(direct), reason: locale.languageCode);
      // Both name the privacy page, which is in every build (#425).
      expect(
        store.toLowerCase(),
        contains(l10n.privacyPolicyTitle.toLowerCase()),
        reason: locale.languageCode,
      );
      expect(
        direct.toLowerCase(),
        contains(l10n.privacyPolicyTitle.toLowerCase()),
        reason: locale.languageCode,
      );
    }
    final de = lookupAppLocalizations(const Locale('de'));
    expect(aboutSubtitle(de, store: true), isNot(contains('Unterstützung')));
    expect(aboutSubtitle(de, store: false), contains('Unterstützung'));
  });
}
