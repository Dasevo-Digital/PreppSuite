import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/app_database_providers.dart';
import 'package:preppsuite_flutter/core/emergency_access.dart';
import 'package:preppsuite_flutter/core/error_log.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/household/presentation/household_gate.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/features/settings/presentation/error_log_card.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';

class _Broken extends HouseholdProfileController {
  static var builds = 0;

  @override
  Future<HouseholdProfile?> build() {
    builds++;
    return Future.error(const FileSystemException('disk went away'));
  }
}

/// A database that does not open is not a dead end (#136).
void main() {
  testWidgets('says what happened, offers a retry and the emergency help', (
    tester,
  ) async {
    _Broken.builds = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [householdProfileProvider.overrideWith(_Broken.new)],
        child: const MaterialApp(
          locale: Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HouseholdGate(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Der Haushalt lässt sich gerade nicht laden'),
      findsOneWidget,
    );
    expect(find.byType(EmergencyAccessButton), findsOneWidget);

    // Riverpod retries a failed provider by itself as well; the button is
    // one more try now, not after the next back-off.
    final before = _Broken.builds;
    await tester.tap(find.text('Erneut versuchen'));
    await tester.pump();
    expect(_Broken.builds, greaterThan(before));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(EmergencyAccessButton));
    await tester.pumpAndSettle();
    expect(find.byType(EmergencyAccessScreen), findsOneWidget);
  });
  testWidgets('says why, in the error log it offers right there (#210)', (
    tester,
  ) async {
    // On a phone after the update to 2.6.3 this screen said only "an
    // unexpected error", and the why reached no log: the settings with
    // the log sit behind this very screen.
    await tester.runAsync(ErrorLog.instance.clear);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [householdProfileProvider.overrideWith(_Unknown.new)],
        child: const MaterialApp(
          locale: Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HouseholdGate(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The sentence stays plain on purpose ...
    expect(find.textContaining('unerwarteter Fehler'), findsOneWidget);
    // ... and what failed is in the log, once, under what it was doing.
    final log = (await tester.runAsync(ErrorLog.instance.read))!;
    expect(log, contains('Haushalt laden'));
    expect(log, contains('ArgumentError'));
    expect('=== '.allMatches(log), hasLength(1));
    expect(find.byType(ErrorLogCard), findsOneWidget);
    await tester.runAsync(ErrorLog.instance.clear);
  });

  testWidgets('a database that does not open stops at this screen, even '
      'with the profile in order (#316)', (tester) async {
    // The profile is in the preferences, the household in the database:
    // a damaged database never failed the profile, and the day's copy
    // was offered only for broken preferences.
    final folder = Directory.systemTemp.createTempSync('gate_db');
    addTearDown(() => folder.deleteSync(recursive: true));
    final junk = File('${folder.path}/preppsuite.sqlite')
      ..writeAsBytesSync(List.filled(8192, 3));
    var databases = 0;
    await tester.runAsync(ErrorLog.instance.clear);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          householdProfileProvider.overrideWith(_Loaded.new),
          appDatabaseProvider.overrideWith((ref) {
            databases++;
            final db = AppDatabase.forTesting(NativeDatabase(junk));
            ref.onDispose(db.close);
            return db;
          }),
        ],
        child: const MaterialApp(
          locale: Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HouseholdGate(),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    expect(
      find.text('Der Haushalt lässt sich gerade nicht laden'),
      findsOneWidget,
    );
    expect(find.byType(EmergencyAccessButton), findsOneWidget);
    final log = (await tester.runAsync(ErrorLog.instance.read))!;
    expect(log, contains('Haushalt laden'));

    // "Try again" opens a new connection rather than asking the failed one.
    await tester.tap(find.text('Erneut versuchen'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(databases, 2);
    await tester.runAsync(ErrorLog.instance.clear);
  });

  group('without a profile (#480)', () {
    Future<void> pumpGate(WidgetTester tester, AppDatabase db) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            householdProfileProvider.overrideWith(_None.new),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: const MaterialApp(
            locale: Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: HouseholdGate(),
          ),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();
      }
    }

    testWidgets('the setup offers the household the database holds', (
      tester,
    ) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(() => tester.runAsync(db.close));
      await tester.runAsync(
        () => db.upsertInventoryItem(
          InventoryItemsCompanion.insert(
            clientId: 'rice',
            householdId: 'left',
            name: 'Reis',
            category: 'food',
            quantity: 2,
            unit: 'kg',
            storageLocation: 'Keller',
            updatedAt: DateTime.utc(2026, 5),
          ),
        ),
      );

      await pumpGate(tester, db);

      expect(find.textContaining('noch 1 Eintrag'), findsOneWidget);
      expect(find.text('Neuen Haushalt anlegen'), findsOneWidget);
    });

    testWidgets('a database that does not open comes before the setup', (
      tester,
    ) async {
      // Set up over it, the household would have another id than the day's
      // copy that is put back afterwards.
      final folder = Directory.systemTemp.createTempSync('gate_db');
      addTearDown(() => folder.deleteSync(recursive: true));
      await tester.runAsync(ErrorLog.instance.clear);
      final db = AppDatabase.forTesting(
        NativeDatabase(
          File('${folder.path}/preppsuite.sqlite')
            ..writeAsBytesSync(List.filled(8192, 3)),
        ),
      );
      addTearDown(() => tester.runAsync(db.close));

      await pumpGate(tester, db);

      expect(
        find.text('Der Haushalt lässt sich gerade nicht laden'),
        findsOneWidget,
      );
      expect(find.text('Neuen Haushalt anlegen'), findsNothing);
      await tester.runAsync(ErrorLog.instance.clear);
    });
  });
}

class _None extends HouseholdProfileController {
  @override
  Future<HouseholdProfile?> build() async => null;
}

class _Unknown extends HouseholdProfileController {
  @override
  Future<HouseholdProfile?> build() =>
      Future.error(ArgumentError.value('Instance of JObject'));
}

class _Loaded extends HouseholdProfileController {
  @override
  Future<HouseholdProfile?> build() async =>
      const HouseholdProfile(id: 'home', name: 'Zuhause', countryCode: 'DE');
}
