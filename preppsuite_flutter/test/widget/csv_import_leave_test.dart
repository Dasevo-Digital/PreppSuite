import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_controller.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_csv_import.dart';
import 'package:preppsuite_flutter/features/inventory/presentation/inventory_csv_import_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

base class _File extends PlatformFile {
  _File(this.bytes);
  final Uint8List bytes;
  @override
  String get name => 'stock.csv';
  @override
  Uri get uri => Uri.parse('file:///stock.csv');
  @override
  Never get xFile => throw UnimplementedError();
  @override
  int? lengthSync() => bytes.length;
  @override
  Future<int?> length() async => bytes.length;
  @override
  Future<Uint8List> readAsBytes() async => bytes;
  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

class _Picker extends Fake
    with MockPlatformInterfaceMixin
    implements FilePickerPlatform {
  _Picker(this.file);
  final PlatformFile file;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #pickFile) {
      return Future<PlatformFile?>.value(file);
    }
    return super.noSuchMethod(invocation);
  }
}

/// Holds the import open until the test lets it finish.
class _SlowController extends InventoryController {
  _SlowController(super.db, super.householdId);
  final release = Completer<void>();
  @override
  Future<void> addItemsBulk(List<ParsedInventoryRow> rows) => release.future;
}

void main() {
  // On an iPad the import screen was left with Back while the rows were
  // still being written; when the write finished, the screen popped
  // "itself" a second time -- and took the home screen with it. The app
  // was a black window until it was restarted.
  testWidgets('leaving during an import does not pop the screen below', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final controller = _SlowController(db, 'h');
    final previous = FilePickerPlatform.instance;
    addTearDown(() => FilePickerPlatform.instance = previous);
    FilePickerPlatform.instance = _Picker(
      _File(
        Uint8List.fromList(
          utf8.encode(
            'name,category,quantity,unit,storageLocation\nReis,food,1,kg,Keller\n',
          ),
        ),
      ),
    );
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          inventoryControllerProvider('h').overrideWith((ref) => controller),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<int>(
                      builder: (_) =>
                          const InventoryCsvImportScreen(householdId: 'h'),
                    ),
                  ),
                  child: const Text('home'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(InventoryCsvImportScreen)),
    )!;
    await tester.runAsync(() async {
      await tester.tap(find.text(l10n.csvImportPickFileButton));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.csvImportImportButton(1)));
    await tester.pump();
    // Back while the rows are still being written.
    await tester.pageBack();
    await tester.pump();
    controller.release.complete();
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.byType(InventoryCsvImportScreen), findsNothing);
  });
}
