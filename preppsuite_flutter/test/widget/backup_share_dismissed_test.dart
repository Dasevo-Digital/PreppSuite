import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:preppsuite_flutter/core/app_database_providers.dart';
import 'package:preppsuite_flutter/core/temporary_files.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_reminder.dart';
import 'package:preppsuite_flutter/features/settings/presentation/backup_card.dart';
import 'package:preppsuite_flutter/features/settings/presentation/backup_flow.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Closing the share sheet without choosing anything made no backup, and
/// must not count as one (#495): the card said "last backup: today", the
/// readiness overview was satisfied and the reminder moved on by a month.
void main() {
  const channel = MethodChannel('dev.fluttercommunity.plus/share');

  /// What the native side answers when the sheet was closed: iOS, Android
  /// and macOS alike.
  const dismissed = '';

  /// What it answers when something was chosen.
  const chosen = 'com.apple.CloudDocsUI.AddToiCloudDrive';

  /// What Windows answers, which cannot tell.
  const unavailable = 'dev.fluttercommunity.plus/share/unavailable';

  late Directory root;
  late int shares;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    root = Directory.systemTemp.createTempSync('backup-share');
    ShareStaging.cacheFolder = () async => root;
    ShareStaging.temporaryFolder = () async => root;
    shares = 0;
  });

  tearDown(() => root.deleteSync(recursive: true));

  void answer(String result) {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      shares++;
      return result;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  /// Taps "share the backup" on the real card and waits for the sheet to
  /// have answered. Answers what the card holds afterwards.
  Future<BackupStatus> share(WidgetTester tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: SingleChildScrollView(
                child: BackupCard(
                  householdId: 'home',
                  l10n: AppLocalizations.of(context)!,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Datensicherung teilen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'ein-langes-kennwort');
    await tester.enterText(find.byType(TextField).at(1), 'ein-langes-kennwort');
    await tester.tap(find.byType(FilledButton));
    for (var i = 0; i < 300 && shares == 0; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(shares, 1);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    return container.read(backupStatusProvider);
  }

  testWidgets('a share sheet closed without choosing is no backup', (
    tester,
  ) async {
    answer(dismissed);

    final status = await share(tester);

    expect(status.lastBackup, isNull);
    expect(status.isCurrent(), isFalse);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('lastBackupAt'), isNull);
    expect(
      find.text('Abgebrochen. Es wurde keine Datensicherung gespeichert.'),
      findsOneWidget,
    );
    expect(find.textContaining('(heute)'), findsNothing);
  });

  testWidgets('a backup handed to an app is one', (tester) async {
    answer(chosen);

    final status = await share(tester);

    expect(status.isCurrent(), isTrue);
    expect(find.textContaining('(heute)'), findsOneWidget);
  });

  testWidgets('and so is one where the system cannot say', (tester) async {
    answer(unavailable);

    final status = await share(tester);

    expect(status.isCurrent(), isTrue);
  });

  group('a backup too large for the save dialog', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    Future<bool> save(File file) => saveOrShareBackup(
      file,
      dialogTitle: 'Datensicherung erstellen',
      subject: 'PreppSuite-Datensicherung',
      pickerWrites: true,
      pickerLimit: 3,
    );

    test('is not reported as created when the sheet is closed', () async {
      answer(dismissed);
      final file = File(p.join(root.path, 'gross.preppsuite'))
        ..writeAsStringSync('mehr als drei Byte');

      expect(await save(file), isFalse);
      expect(shares, 1);
      expect(file.existsSync(), isFalse);
    });

    test('is reported as created when something took it', () async {
      answer(chosen);
      final file = File(p.join(root.path, 'gross.preppsuite'))
        ..writeAsStringSync('mehr als drei Byte');

      expect(await save(file), isTrue);
    });
  });
}
