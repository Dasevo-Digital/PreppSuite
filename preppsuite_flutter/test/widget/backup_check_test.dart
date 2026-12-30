import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:preppsuite_flutter/core/app_database_providers.dart';
import 'package:preppsuite_flutter/core/platform_storage.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_container.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_files.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_service.dart';
import 'package:preppsuite_flutter/features/settings/application/local_encryption_readiness_store.dart';
import 'package:preppsuite_flutter/features/settings/presentation/backup_card.dart';
import 'package:preppsuite_flutter/features/settings/presentation/backup_check_flow.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'accessibility.dart';

class _Picker extends Fake
    with MockPlatformInterfaceMixin
    implements FilePickerPlatform {
  _Picker(this.file);
  final PlatformFile file;
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.memberName == #pickFile
      ? Future<PlatformFile?>.value(file)
      : super.noSuchMethod(invocation);
}

base class _Picked extends PlatformFile {
  _Picked(this.file);
  final File file;
  @override
  String get name => 'sicherung.preppsuite';
  @override
  Uri get uri => file.uri;
  @override
  Never get xFile => throw UnimplementedError();
  @override
  int? lengthSync() => file.lengthSync();
  @override
  Future<int?> length() => file.length();
  @override
  Future<Uint8List> readAsBytes() => file.readAsBytes();
  @override
  Stream<Uint8List> readAsByteStream() => file.openRead().cast();
}

/// "Sicherung prüfen" from the settings, and what it says (#543).
void main() {
  Widget app(Widget child, {Locale locale = const Locale('de')}) => MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );

  group('from the card', () {
    late Directory temp;
    late AppDatabase db;
    late File file;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      temp = Directory.systemTemp.createTempSync('backup-check');
      file = File('${temp.path}/sicherung.preppsuite');
      db = AppDatabase.forTesting(NativeDatabase.memory());
      final previous = FilePickerPlatform.instance;
      // Linux and Windows pick through the package, macOS through its own
      // panel: the tests run on all three.
      FilePickerPlatform.instance = _Picker(_Picked(file));
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        nativeStorageChannel,
        (call) async => call.method == 'pickFile'
            ? {'uri': file.path, 'label': 'sicherung.preppsuite'}
            : null,
      );
      addTearDown(() async {
        FilePickerPlatform.instance = previous;
        messenger.setMockMethodCallHandler(nativeStorageChannel, null);
        await db.close();
        temp.deleteSync(recursive: true);
      });
    });

    Future<void> write() async {
      await db.upsertInventoryItem(
        InventoryItemsCompanion.insert(
          clientId: 'water',
          householdId: 'home',
          name: 'Trinkwasser',
          category: 'water',
          quantity: 12,
          unit: 'l',
          storageLocation: 'Keller',
          updatedAt: DateTime.utc(2026, 12, 28),
          dirty: const Value(true),
        ),
      );
      final photo = Uint8List.fromList(List.generate(5000, (i) => i % 251));
      final out = await file.open(mode: FileMode.write);
      await BackupService(db).writeBackup(
        out: out,
        householdId: 'home',
        passphrase: 'ein-langes-kennwort',
        files: [
          BackupCandidate(
            entry: BackupFileEntry(
              index: 0,
              kind: BackupFileKind.photo,
              label: 'b3f0.jpg',
              size: photo.length,
              meta: const {'owner': 'inventory', 'clientId': 'water'},
            ),
            open: () async => MemoryByteRangeSource(photo),
          ),
        ],
      );
      await out.close();
    }

    /// Taps through the check until its result is on the screen.
    Future<void> check(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: app(
            Builder(
              builder: (context) => BackupCard(
                householdId: 'home',
                l10n: AppLocalizations.of(context)!,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sicherung prüfen'));
      await _until(tester, find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'ein-langes-kennwort');
      await tester.pump();
      await tester.tap(find.byType(FilledButton).last);
      await _until(tester, find.byType(BackupCheckDialog));
    }

    testWidgets('a whole backup counts as read back', (tester) async {
      await tester.runAsync(write);
      await check(tester);
      expect(find.text('Sicherung in Ordnung'), findsOneWidget);
      expect(
        find.textContaining('Lesbar: 1 Datensätze, 1 Dateien.'),
        findsOneWidget,
      );
      expect(
        await const LocalEncryptionReadinessStore().lastVerified(),
        isNotNull,
      );
    });

    testWidgets('one with a photo gone bad does not', (tester) async {
      await tester.runAsync(() async {
        await write();
        final bytes = await file.readAsBytes();
        // Past the photo's first byte and well before its trailer.
        bytes[bytes.length - 2000] ^= 0x01;
        await file.writeAsBytes(bytes);
      });
      await check(tester);
      expect(find.text('Sicherung beschädigt'), findsOneWidget);
      expect(
        find.text('Beschädigt oder nicht mehr enthalten: Fotos (1)'),
        findsOneWidget,
      );
      expect(
        await const LocalEncryptionReadinessStore().lastVerified(),
        isNull,
      );
    });
  });

  group('the result', () {
    final writtenAt = DateTime.utc(2026, 12, 28, 9);
    BackupFileEntry entry(int index, BackupFileKind kind, String label) =>
        BackupFileEntry(index: index, kind: kind, label: label);

    testWidgets('names what is damaged and what was never in it', (
      tester,
    ) async {
      final check = BackupCheck(
        rows: 41,
        writtenAt: writtenAt,
        planUnreadable: true,
        settingsUnreadable: true,
        files: BackupFilesCheck(
          readable: 3,
          brokenOff: true,
          damaged: [
            entry(0, BackupFileKind.photo, 'a.jpg'),
            entry(1, BackupFileKind.photo, 'b.jpg'),
            entry(2, BackupFileKind.document, 'police.pdf'),
          ],
          missing: [entry(3, BackupFileKind.map, 'karte.pmtiles')],
        ),
      );
      await tester.pumpWidget(app(BackupCheckDialog(check: check)));
      await tester.pumpAndSettle();
      expect(find.text('Sicherung beschädigt'), findsOneWidget);
      expect(
        find.text(
          'Beschädigt oder nicht mehr enthalten: Fotos (2), police.pdf',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Nicht in der Sicherung, weil nicht lesbar: karte.pmtiles'),
        findsOneWidget,
      );
      for (final part in [
        'nicht weiterlesen',
        'Der Notfallplan darin',
        'Haushaltsprofil und Einstellungen',
        'Erstelle eine neue Datensicherung',
      ]) {
        expect(find.textContaining(part), findsOneWidget, reason: part);
      }
      await expectAccessible(tester);
    });

    testWidgets('names contents that no list knows (#552)', (tester) async {
      final check = BackupCheck(
        rows: 41,
        writtenAt: writtenAt,
        files: const BackupFilesCheck(readable: 3, unlisted: true),
      );
      await tester.pumpWidget(app(BackupCheckDialog(check: check)));
      await tester.pumpAndSettle();
      expect(find.text('Sicherung beschädigt'), findsOneWidget);
      expect(
        find.textContaining('nicht in ihrer Liste steht'),
        findsOneWidget,
      );
    });

    testWidgets('says why a whole one is not enough to encrypt on', (
      tester,
    ) async {
      final check = BackupCheck(rows: 41, writtenAt: writtenAt);
      await tester.pumpWidget(
        app(
          BackupCheckDialog(check: check, tooOld: true),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('The backup is complete'), findsOneWidget);
      expect(find.textContaining('at most a day old'), findsOneWidget);
    });

    test('keeps a long list of names short', () {
      final l10n = lookupAppLocalizations(const Locale('es'));
      final names = backupFileNames(l10n, [
        for (var i = 0; i < 12; i++)
          entry(i, BackupFileKind.document, '$i.pdf'),
      ], most: 2);
      expect(names, '0.pdf, 1.pdf, y 10 más');
    });
  });
}

/// The key derivation and the reading run on isolates and on the disk, so
/// both clocks have to move.
Future<void> _until(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 400 && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 25));
  }
  expect(finder, findsOneWidget);
}
