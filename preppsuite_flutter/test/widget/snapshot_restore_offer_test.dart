import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/app_database_providers.dart';
import 'package:preppsuite_flutter/core/database_snapshots.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/household/presentation/snapshot_restore_offer.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';

/// One copy, put back when asked.
class _OneCopy extends DatabaseSnapshots {
  _OneCopy(this.copy) : super(File('${copy.parent.parent.path}/app.sqlite'));

  final File copy;
  File? restored;

  @override
  Future<List<File>> list() async => [copy];

  @override
  DateTime? takenAt(File file) => DateTime.utc(2026, 12, 3, 7);

  @override
  Future<void> restore(File snapshot, {DateTime? now}) async =>
      restored = snapshot;
}

/// A database that takes until the test says so to close.
class _SlowToClose extends AppDatabase {
  _SlowToClose() : super.forTesting(NativeDatabase.memory());

  final release = Completer<void>();

  @override
  Future<void> close() async {
    await release.future;
    await super.close();
  }
}

class _Profile extends HouseholdProfileController {
  static var builds = 0;

  @override
  Future<HouseholdProfile?> build() async {
    builds++;
    return null;
  }
}

/// The day's copy is put back even when the screen that offered it is
/// rebuilt while the database closes (#436). The offer stands right
/// below "try again"; through its closed `ref` the restore threw before
/// the copy was put back, and the catch kept quiet about it.
void main() {
  testWidgets('a copy asked for is put back after its offer has gone', (
    tester,
  ) async {
    final folder = Directory.systemTemp.createTempSync('snapshot_offer');
    addTearDown(() => folder.deleteSync(recursive: true));
    // Empty, which SQLite opens as an empty database that checks clean.
    final copy = File('${folder.path}/snapshots/app-20261203.sqlite')
      ..createSync(recursive: true);
    final snapshots = _OneCopy(copy);
    final db = _SlowToClose();
    var databases = 0;
    _Profile.builds = 0;
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWith((ref) {
          databases++;
          return db;
        }),
        householdProfileProvider.overrideWith(_Profile.new),
      ],
    );
    addTearDown(container.dispose);
    container.read(householdProfileProvider);
    expect(_Profile.builds, 1);

    final offered = ValueNotifier(true);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: offered,
              builder: (_, on, _) => on
                  ? SnapshotRestoreOffer(snapshots: snapshots)
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zurückholen'));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    // The screen is rebuilt without the offer while the database closes.
    offered.value = false;
    await tester.pump();
    expect(find.byType(SnapshotRestoreOffer), findsNothing);
    db.release.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(snapshots.restored, copy);
    container.read(appDatabaseProvider);
    expect(databases, 2, reason: 'opened anew after the copy went back');
    container.read(householdProfileProvider);
    expect(_Profile.builds, 2, reason: 'the household is loaded again');
  });
}
