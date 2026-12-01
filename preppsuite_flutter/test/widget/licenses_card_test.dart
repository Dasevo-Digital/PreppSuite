import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:preppsuite_flutter/features/settings/presentation/licenses_card.dart';
import 'package:preppsuite_flutter/features/settings/presentation/settings_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

/// #354: "Über PreppSuite" opens Flutter's licence page, which lists the
/// packages and what `registerThirdPartyLicenses` adds.
void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'PreppSuite',
      packageName: 'de.dasevo.preppsuite',
      version: '1.2.3',
      buildNumber: '18',
      buildSignature: '',
    );
  });

  Future<void> pumpAbout(WidgetTester tester, {required bool store}) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ListView(children: aboutCards(store: store)),
        ),
      ),
    );
    await tester.pump();
  }

  test('every build has it, an app-store build too', () {
    expect(aboutCards(store: true).whereType<LicensesCard>(), hasLength(1));
    expect(aboutCards(store: false).whereType<LicensesCard>(), hasLength(1));
  });

  testWidgets('opens the licence page with the version and the notice', (
    tester,
  ) async {
    await pumpAbout(tester, store: true);

    expect(find.text('Lizenzen'), findsOneWidget);
    await tester.tap(find.text('Lizenzen'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(LicensePage), findsOneWidget);
    // The header is drawn while the texts are still being read.
    expect(find.text('PreppSuite'), findsOneWidget);
    expect(find.text('1.2.3 · Build 18'), findsOneWidget);
    expect(
      find.textContaining('PolyForm Strict License 1.0.0'),
      findsOneWidget,
    );
  });

  testWidgets('opens without a version when none can be read', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: LicensesCard(
            packageInfo: Future<PackageInfo>.error(StateError('none'))
              ..ignore(),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Licences'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.text('PreppSuite'), findsOneWidget);
  });
}
