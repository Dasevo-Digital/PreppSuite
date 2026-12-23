import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/platform_storage.dart';
import 'package:preppsuite_flutter/features/sharing/application/shared_folder_sync_service.dart';
import 'package:preppsuite_flutter/features/sharing/application/sharing_providers.dart';
import 'package:preppsuite_flutter/features/sharing/application/snapshot_exchange.dart';
import 'package:preppsuite_flutter/features/sharing/presentation/folder_encryption_section.dart';
import 'package:preppsuite_flutter/features/sharing/presentation/shared_folder_card.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';

/// A controller that only reports a run that has already happened.
class _Reported extends SharedFolderController {
  _Reported(this.result);

  final SharedFolderSyncResult result;

  /// How often the card asked for the plain-text files to go.
  static int removals = 0;

  @override
  Future<SharedFolderState> build() async => SharedFolderState(
    folder: const PickedStorage(value: '/nirgends', label: 'Ordner'),
    lastResult: result,
  );

  @override
  Future<int> removePlainDeviceFiles() async {
    removals++;
    return result.plainDevices.length;
  }
}

/// What the sharing card says about the last run.
void main() {
  const profile = HouseholdProfile(
    id: 'home',
    name: 'Familie',
    countryCode: 'DE',
  );

  Future<void> show(
    WidgetTester tester,
    SharedFolderSyncResult result, {
    bool? encrypted,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedFolderProvider.overrideWith(() => _Reported(result)),
          folderEncryptedProvider.overrideWith((ref) async => encrypted),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: SingleChildScrollView(
                child: SharedFolderCard(
                  profile: profile,
                  l10n: AppLocalizations.of(context)!,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // A row from an older version that cannot travel stopped every publish,
  // and the card said only that the next attempt runs on its own (#397).
  testWidgets(
    'a row that cannot travel is named, and retrying is not promised',
    (
      tester,
    ) async {
      await show(
        tester,
        const SharedFolderSyncResult(
          error: SharedFolderSyncError.invalidRows,
          cause: InventoryNeedsCorrection(['Reis']),
        ),
      );

      expect(find.textContaining('Reis'), findsOneWidget);
      expect(find.textContaining('nicht in den Ordner'), findsOneWidget);
      expect(find.textContaining('läuft von allein'), findsNothing);
    },
  );

  // Health data (#428) and exact places (#498) go into a sealed folder
  // only, and the card is where somebody missing a card on the other
  // device looks.
  testWidgets('a folder in the clear says the cards, the medicines in use '
      'and the exact places stay out, and offers to seal it', (tester) async {
    await show(tester, const SharedFolderSyncResult(), encrypted: false);

    expect(
      find.textContaining(
        'Notfallkarten, Medikamente in Gebrauch, das Ergebnis der Prüfung '
        'auf Starkregen und Hochwasser und der Ort für das Tageslicht nicht '
        'mit',
      ),
      findsOneWidget,
    );
    expect(find.text('Verschlüsselung einschalten'), findsOneWidget);
  });

  // "Only sealed files" was said while the file of a device that no longer
  // took part lay in the folder in plain text (#342).
  group('a sealed folder', () {
    testWidgets('says it holds only sealed files when it does', (
      tester,
    ) async {
      await show(tester, const SharedFolderSyncResult(), encrypted: true);

      expect(find.textContaining('nur versiegelte Dateien'), findsOneWidget);
      expect(
        find.textContaining(
          'Notfallkarten, Medikamente in Gebrauch, das Ergebnis der Prüfung '
          'auf Starkregen und Hochwasser und der Ort für das Tageslicht '
          'reisen versiegelt mit',
        ),
        findsOneWidget,
      );
      expect(find.text('Klartextdateien löschen'), findsNothing);
    });

    testWidgets('counts the files left in plain text and deletes them after '
        'asking', (tester) async {
      _Reported.removals = 0;
      await show(
        tester,
        const SharedFolderSyncResult(plainDevices: ['old-phone', 'tablet']),
        encrypted: true,
      );

      expect(find.textContaining('nur versiegelte Dateien'), findsNothing);
      expect(
        find.textContaining('noch 2 Gerätedateien im Klartext'),
        findsOneWidget,
      );

      await tester.tap(find.text('Klartextdateien löschen'));
      await tester.pumpAndSettle();
      expect(_Reported.removals, 0, reason: 'asked first');
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(_Reported.removals, 0);

      await tester.tap(find.text('Klartextdateien löschen'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
      await tester.pumpAndSettle();

      expect(_Reported.removals, 1);
      expect(find.text('2 Klartextdateien gelöscht.'), findsOneWidget);
    });
  });
}
