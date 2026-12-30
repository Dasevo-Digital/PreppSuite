import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:preppsuite_flutter/core/app_database_providers.dart';
import 'package:preppsuite_flutter/core/settings_arrival.dart';
import 'package:preppsuite_flutter/core/theme_provider.dart';
import 'package:preppsuite_flutter/features/daylight/application/daylight_store.dart';
import 'package:preppsuite_flutter/features/home/application/check_in.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/household/application/review_here.dart';
import 'package:preppsuite_flutter/features/inventory/application/charge_reminder_provider.dart';
import 'package:preppsuite_flutter/features/inventory/application/expiry_reminder_planner.dart';
import 'package:preppsuite_flutter/features/inventory/application/expiry_reminder_provider.dart';
import 'package:preppsuite_flutter/features/inventory/application/photo_content_index.dart';
import 'package:preppsuite_flutter/features/knowledge/application/article_traces.dart';
import 'package:preppsuite_flutter/features/knowledge/application/article_viewer.dart';
import 'package:preppsuite_flutter/features/knowledge/application/personal_document_store.dart';
import 'package:preppsuite_flutter/features/maps/application/map_source_store.dart';
import 'package:preppsuite_flutter/features/maps/application/personal_place.dart';
import 'package:preppsuite_flutter/features/preparedness/application/preparedness_hub_store.dart';
import 'package:preppsuite_flutter/features/settings/presentation/reset_card.dart';
import 'package:preppsuite_flutter/features/sharing/application/carried_settings.dart';
import 'package:preppsuite_flutter/features/sharing/application/settings_sync_store.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_freshness.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_status_store.dart';
import 'package:preppsuite_flutter/features/warnings/application/weather_outlook_store.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:preppsuite_flutter/model/household_profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/energy/fake_alarm_channel.dart';

/// Every key the app keeps a value of the household under, or of what it
/// fetched for it. Deleting the household removes them all (#535).
const _goes = <String, Object>{
  'chargeReminderCountingSince': '2026-10-01T08:00:00.000Z',
  'chargeReminderLastChecked': '2026-10-01T08:00:00.000Z',
  'defibrillatorSearch.v1': 'x',
  'emergencyPointSearch.v1': 'x',
  'householdProfile':
      '{"id":"household-1","name":"Zuhause","countryCode":"DE"}',
  'knowledgeCheckLast': '2026-10-01T08:00:00.000Z',
  'knowledgeCheckPassed': ['a'],
  'knowledgePersonalDocuments': '[]',
  'lastBackupAt': '2026-10-01T08:00:00.000Z',
  'localEncryptionBackupVerifiedAt': '2026-10-01T08:00:00.000Z',
  'localEncryptionBackupWrittenAt.v1': '2026-10-01T08:00:00.000Z',
  'mapTilerApiKey': 'x',
  'photoContentHashes.v1': '{}',
  'shelterCache.v3': 'x',
  'sharedFolderLabel': 'x',
  'sharedFolderPath': '/nirgends',
  'carriedSettingStampsV1': '{}',
  // The places it had chosen, and what was last read there.
  'airQualityLastReading': '{}',
  'fireDangerLastForecast': '{}',
  'pegelLastReading': '{"stationName":"BRAUNSCHWEIG"}',
  'radiationLastReading': '{}',
  'warningCountryCode': 'DE',
  'warningExtraRegions': <String>[],
  'warningRegionKey': '03101',
  'weatherOutlook.v1': 'x',
  // When the warnings were fetched, which goes with the warnings.
  'warningPollLastAttempt': '2026-10-01T08:00:00.000Z',
  'warningPollLastBlocked': '2026-10-01T08:00:00.000Z',
  'warningPollOwnDistrict': '2026-10-01T08:00:00.000Z',
  'warningPollLastComplete': '2026-10-01T08:00:00.000Z',
};

/// The keys that stay: how this device is set up, and what it downloaded.
const _stays = <String, Object>{
  'appLockConfigured.v1': true,
  'appTourOfferAnswered': true,
  'archiveDownloadFolder': '/nirgends',
  'archiveDownloadFolderHandle': 'x',
  'articleTracesCleared': true,
  // How often to be reminded of a backup.
  'backupReminderDays': 30,
  'crisisModeGlobal': true,
  'knowledge.downloadSuggestions.dismissed.v1': <String>[],
  'knowledgeArchiveLabel': 'x',
  'knowledgeArchiveLocation': '/nirgends',
  'knowledgeArchives': '[]',
  'knowledgeSelectedArchive': 'x',
  'offlineMapArchiveLabel': 'x',
  'offlineMapArchivePath': '/nirgends',
  'portableTakeover.v1': 'x',
  'relinkLastVersion': 'x',
  'signalToneOn': true,
  // A random number, not a name.
  'syncDeviceId': 'x',
  'warningExtraLanguage': 'en',
};

/// Keys in the source that are no setting: the system's key store.
const _elsewhere = {
  'appLock.biometric.v1',
  'appLock.check.v1',
  'appLock.enabled.v1',
  'appLock.salt.v1',
  'map_tiler_api_key',
  'preppsuite.localDatabaseEncryption.key.v1',
  'preppsuite.localDatabaseEncryption.mode.v1',
  'preppsuite.localDatabaseEncryption.probe.v1',
};

/// The two resets in the settings, and what each leaves behind (#247).
void main() {
  const profile = HouseholdProfile(
    id: 'household-1',
    name: 'Zuhause',
    countryCode: 'DE',
  );
  late AppDatabase db;
  late ProviderContainer container;
  var enginesEmptied = 0;

  setUp(() {
    enginesEmptied = 0;
    SharedPreferences.setMockInitialValues({});
    // Without one the key store's channel never answers in a test.
    FlutterSecureStorage.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        articleTracesProvider.overrideWithValue(
          ArticleTraces(
            viewer: ArticleViewer.panel,
            emptyEngine: () async => enginesEmptied++,
          ),
        ),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> show(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(600, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ResetCard(
                profile: profile,
                l10n: AppLocalizations.of(context)!,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> reset(WidgetTester tester, String which) async {
    await tester.tap(find.text(which));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Zurücksetzen'));
    await tester.pumpAndSettle();
  }

  testWidgets('deleting the household leaves no alarm that would ring for '
      'it (#528)', (tester) async {
    final system = FakeAlarmChannel();
    system.alarms['a'] = DateTime.utc(2026, 12, 24, 2, 40);
    await show(tester);
    await reset(tester, 'Haushalt und lokale Daten löschen');
    // It comes last, behind files and plugins that answer in real time.
    for (var i = 0; i < 50 && system.alarms.isNotEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(system.alarms, isEmpty);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('deleting the household takes what it kept beside the '
      'database, and leaves how the device is set up', (tester) async {
    await const PreparednessHubStore().save(const PreparednessHubData());
    await const PersonalPlaceStore().save(const [
      PersonalPlace(id: 'p1', label: 'Treffpunkt', latitude: 52, longitude: 10),
    ]);
    await const CheckInContactStore().save(const [
      CheckInContact(name: 'Nachbarin', phone: '01712345678'),
    ]);
    await const DaylightStore().save(
      const DaylightPlace(latitude: 52.27, longitude: 10.52, name: 'Hier'),
    );
    await const PersonalDocumentStore().add(
      location: '/dokumente/reisepass.pdf',
      label: 'Reisepass.pdf',
    );
    await (await SharedPreferences.getInstance()).setString(
      'shelterCache.v1.52.20000:10.50000:52.30000:10.60000',
      '{"savedAt":0,"shelters":[]}',
    );
    await const WeatherOutlookStore().choose('Suedbayern');
    await const SettingsSyncStore().save({
      'chargeReminderDays': (value: 30, at: DateTime.utc(2026, 10, 1)),
    });
    await container
        .read(themeModeProvider.notifier)
        .setThemeMode(
          ThemeMode.dark,
        );
    expect(
      (await readCarriedSettings(forBackup: true)).keys,
      containsAll(['preparednessHubV1', 'personalMapPlaces.v1']),
    );

    await show(tester);
    await reset(tester, 'Haushalt und lokale Daten löschen');

    expect(await const PersonalPlaceStore().load(), isEmpty);
    expect(await const CheckInContactStore().load(), isEmpty);
    expect(await const DaylightStore().load(), isNull);
    expect(await const PersonalDocumentStore().load(), isEmpty);
    // Kept, the base would read every old value as deleted here at the
    // first exchange in another household, and send that on.
    expect(await const SettingsSyncStore().load(), isEmpty);
    // Where shelters were looked for (#255).
    expect(
      (await SharedPreferences.getInstance()).getKeys().where(
        (key) => key.startsWith('shelterCache.v1.'),
      ),
      isEmpty,
    );
    // Which articles were read, in the browser engine's files (#521).
    expect(enginesEmptied, 1);
    // Which state the weather outlook was for (#484).
    expect((await const WeatherOutlookStore().load()).chosen, isNull);

    final left = await readCarriedSettings(forBackup: true);
    expect(
      left.keys.where(
        (key) => carriedSettings[key]!.when != CarriedWhen.setupOnly,
      ),
      isEmpty,
      reason: 'nothing of the household outlives it on this device',
    );
    expect(left['themeModeOverride'], isNotNull);
  });

  /// The end of it comes behind files and plugins that answer in real
  /// time.
  Future<void> until(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 100 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(done(), isTrue, reason: 'the reset did not come to its end');
  }

  test('every setting the app keeps is named as going or staying (#535)', () {
    final declared = RegExp(
      r"const (?:String )?_?[a-zA-Z]*[kK]ey(?:Key)?\s*=\s*'([^'$]+)'",
    );
    final found = <String>{
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          if (file.readAsStringSync() case final source
              when source.contains('SharedPreferences') ||
                  source.contains('PrivatePreferences'))
            for (final match in declared.allMatches(source)) match.group(1)!,
    };
    expect(found.length, greaterThan(60), reason: 'the search finds them');
    expect(
      found.difference({
        ..._goes.keys,
        ..._stays.keys,
        ..._elsewhere,
        ...carriedSettings.keys,
      }),
      isEmpty,
      reason:
          'a new key: does it go when the household is deleted? Then remove '
          'it in reset_card.dart and name it in _goes, otherwise in _stays',
    );
  });

  testWidgets('deleting the household leaves nothing of what was fetched for '
      'it, under any key (#535)', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'map_tiler_api_key': 'mein'});
    const fingerprint = 'sharedFolderSettingsPublished.v1.household-1.x';
    SharedPreferences.setMockInitialValues({
      ..._goes,
      ..._stays,
      fingerprint: 'x',
      'warningPollLastComplete.bbk': '2026-10-01T08:00:00.000Z',
      'warningFeedStamp.germany': ['2026-10-01T08:00:00.000Z', 'x'],
      'shelterCache.v2.52.2:10.5': 'x',
      for (final MapEntry(:key, :value) in carriedSettings.entries)
        key: switch (value.kind) {
          CarriedKind.boolean => true,
          CarriedKind.integer => 30,
          CarriedKind.decimal => 52.2,
          CarriedKind.text => 'x',
          CarriedKind.textList => ['x'],
        },
    });
    final prefs = await SharedPreferences.getInstance();

    await show(tester);
    await reset(tester, 'Haushalt und lokale Daten löschen');
    await until(tester, () => !prefs.containsKey('mapTilerApiKey'));

    expect(prefs.getKeys(), {
      ..._stays.keys,
      for (final MapEntry(:key, :value) in carriedSettings.entries)
        if (value.when == CarriedWhen.setupOnly) key,
    });
    expect(await const MapSourceStore().apiKey(), isNull);
    // The first sync of a folder waits a moment after the start.
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('deleting the household takes the warnings, and does not call '
      'an empty list current (#535)', (tester) async {
    await db.upsertWarning(
      WarningsCompanion.insert(
        source: 'bbk',
        externalId: 'w-1',
        countryCode: 'DE',
        severity: 'severe',
        eventType: 'Hochwasser',
        headline: 'Hochwasserwarnung',
        effective: DateTime.utc(2026),
        sent: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ),
    );
    await const WarningPollStatusStore().record(
      complete: true,
      sourcesOk: {'bbk': true},
    );
    await const WarningPollStatusStore().saveFeedStamp('germany', 'x');
    expect(
      (await container.read(warningPollStatusProvider.future)).currentAt('DE'),
      isNotNull,
    );
    final prefs = await SharedPreferences.getInstance();

    await show(tester);
    await reset(tester, 'Haushalt und lokale Daten löschen');
    await until(tester, () => !prefs.containsKey('warningPollLastAttempt'));

    expect(await db.select(db.warnings).get(), isEmpty);
    expect(await const WarningPollStatusStore().feedStamp('germany'), isNull);
    // The running app as well, not only the next start.
    expect(
      (await container.read(warningPollStatusProvider.future)).currentAt('DE'),
      isNull,
    );
  });

  testWidgets('deleting the household leads back to the setup, says that it '
      'is done, and nothing counts for it any more (#535)', (tester) async {
    final arrivals = <Future<void>>[];
    // What the review's scheduler does whenever it finds no day to count
    // from, as long as there is a household.
    await const HouseholdProfileStore().save(profile);
    await container.read(householdProfileProvider.future);
    await const ReviewHereStore().startCounting(DateTime.utc(2026, 10));
    final scheduler = container.listen(settingsArrivalProvider, (_, _) {
      if (container.read(householdProfileProvider).value == null) return;
      arrivals.add(
        const ReviewHereStore().startCounting(DateTime.utc(2026, 12)),
      );
    });
    addTearDown(scheduler.close);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => Scaffold(
                      body: ResetCard(
                        profile: profile,
                        l10n: AppLocalizations.of(context)!,
                      ),
                    ),
                  ),
                ),
                child: const Text('Daten und Sicherheit'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Daten und Sicherheit'));
    await tester.pumpAndSettle();
    await reset(tester, 'Haushalt und lokale Daten löschen');
    await until(
      tester,
      () => find.text('Zurücksetzen abgeschlossen.').evaluate().isNotEmpty,
    );
    await tester.pumpAndSettle();

    expect(find.byType(ResetCard), findsNothing);
    expect(find.text('Daten und Sicherheit'), findsOneWidget);
    expect(arrivals, isNotEmpty, reason: 'it was asked while deleting');
    expect((await const ReviewHereStore().load()).since, isNull);
  });

  testWidgets('deleting the household empties what both maps kept (#535)', (
    tester,
  ) async {
    final temporary = Directory.systemTemp.createTempSync('reset-karten');
    addTearDown(() => temporary.deleteSync(recursive: true));
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      paths,
      (call) async => temporary.path,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        paths,
        null,
      ),
    );
    final caches = [
      for (final name in ['.vector_map', '.vector_map_online'])
        Directory(p.join(temporary.path, name))..createSync(),
    ];
    for (final cache in caches) {
      File(
        p.join(cache.path, '14_8658_5407_openmaptiles.pbf'),
      ).writeAsStringSync('x');
    }
    final other = File(p.join(temporary.path, 'karte.pmtiles'))
      ..writeAsStringSync('x');

    await show(tester);
    await reset(tester, 'Haushalt und lokale Daten löschen');
    await until(tester, () => !caches.any((cache) => cache.existsSync()));

    expect(other.existsSync(), isTrue);
  });

  testWidgets('resetting the settings takes the key for the map service out '
      'of the key store (#535)', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'map_tiler_api_key': 'mein'});
    expect(await const MapSourceStore().apiKey(), 'mein');

    await show(tester);
    await reset(tester, 'App-Einstellungen zurücksetzen');

    expect(await const MapSourceStore().apiKey(), isNull);
  });

  testWidgets('deleting the household forgets what its pictures held '
      '(#406)', (tester) async {
    // Every picture's name and hash, in the clear in the preferences.
    final index = PhotoContentIndex.instance;
    await index.remember(File('/fotos/a.jpg'), 'a' * 64);
    await index.flush();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('photoContentHashes.v1'), contains('a.jpg'));

    await show(tester);
    await reset(tester, 'Haushalt und lokale Daten löschen');

    expect(prefs.getString('photoContentHashes.v1'), isNull);
    // Nor does what was held in memory come back with the next picture.
    await index.remember(File('/fotos/b.jpg'), 'b' * 64);
    await index.flush();
    expect(
      (jsonDecode(prefs.getString('photoContentHashes.v1')!) as Map).keys,
      ['b.jpg'],
    );
  });

  testWidgets('resetting the settings reaches the running app, not only '
      'the next start', (tester) async {
    await container.read(expiryLeadDaysProvider.notifier).setLeadDays(const [
      14,
    ]);
    await container.read(chargeReminderDaysProvider.notifier).setDays(30);

    await show(tester);
    await reset(tester, 'App-Einstellungen zurücksetzen');

    expect(container.read(expiryLeadDaysProvider), defaultExpiryLeadDays);
    expect(
      container.read(chargeReminderDaysProvider),
      defaultChargeReminderDays,
    );
  });
}
