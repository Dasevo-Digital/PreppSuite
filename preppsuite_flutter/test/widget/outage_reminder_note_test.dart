import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/notifications_provider.dart';
import 'package:preppsuite_flutter/features/energy/presentation/outage_reminder_note.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the blackout clock says who will announce it (#444).
void main() {
  Future<void> pump(
    WidgetTester tester, {
    required bool enabled,
    bool allowed = true,
  }) async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': enabled});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          systemNotificationsAllowedProvider.overrideWith((_) async => allowed),
        ],
        child: const MaterialApp(
          locale: Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: OutageReminderNote()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('switched on it says so, and on Android that it can be late', (
    tester,
  ) async {
    await pump(tester, enabled: true);
    expect(find.textContaining('Die App meldet sich, wenn'), findsOneWidget);
    expect(find.textContaining('Android stellt'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('switched off it says so and offers to switch it on', (
    tester,
  ) async {
    final asks = NotificationsEnabledController.askSystem;
    NotificationsEnabledController.askSystem = () async => true;
    addTearDown(() => NotificationsEnabledController.askSystem = asks);
    await pump(tester, enabled: false);
    expect(find.textContaining('meldet sich nicht'), findsOneWidget);
    await tester.tap(find.text('Mitteilungen einschalten'));
    await tester.pumpAndSettle();
    expect(find.textContaining('meldet sich nicht'), findsNothing);
    expect(find.textContaining('Die App meldet sich, wenn'), findsOneWidget);
  });

  testWidgets('refused by the system counts as off', (tester) async {
    await pump(tester, enabled: true, allowed: false);
    expect(find.textContaining('meldet sich nicht'), findsOneWidget);
  });

  testWidgets('where nothing can be planned it says that instead', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await pump(tester, enabled: true);
    expect(find.textContaining('keine Mitteilung vorausplanen'), findsOne);
    expect(find.byType(TextButton), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });
}
