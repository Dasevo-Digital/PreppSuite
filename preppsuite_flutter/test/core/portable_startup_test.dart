import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/app_database_directory.dart';
import 'package:preppsuite_flutter/core/portable_data.dart';
import 'package:preppsuite_flutter/core/portable_preferences.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:preppsuite_flutter/model/household_profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

/// The whole way in: what `main` does before anything else runs.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory workspace;
  late SharedPreferencesStorePlatform platformStore;

  setUp(() {
    workspace = Directory.systemTemp.createTempSync('startup');
    SharedPreferences.setMockInitialValues({});
    platformStore = SharedPreferencesStorePlatform.instance;
  });
  tearDown(() {
    SharedPreferencesStorePlatform.instance = platformStore;
    resetPortableData();
    workspace.deleteSync(recursive: true);
  });

  test('a named folder becomes the place everything is written', () async {
    final location = await startPortableData(
      environment: {portableEnvironmentVariable: workspace.path},
    );

    expect(location.isPortable, isTrue);
    expect(portableSupportDirectory!.path, workspace.path);
    expect(await appSupportDirectory(), isA<Directory>());
    expect((await appSupportDirectory()).path, workspace.path);

    // And a setting saved from anywhere in the app lands in it.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('daylightPlaceName', 'Braunschweig');

    final file = File(
      '${workspace.path}/${PortablePreferencesStore.fileName}',
    );
    expect(file.existsSync(), isTrue);
    expect(file.readAsStringSync(), contains('Braunschweig'));
  });

  test('no folder leaves everything exactly where it was', () async {
    final location = await startPortableData(environment: const {});

    expect(location.isPortable, isFalse);
    expect(portableSupportDirectory, isNull);
    // Whatever store was in place is still in place: an installed copy
    // must behave precisely as it did before any of this existed.
    expect(
      SharedPreferencesStorePlatform.instance,
      isNot(isA<PortablePreferencesStore>()),
    );
  });

  test('a folder that goes away mid-start is not fatal', () async {
    final vanishing = Directory('${workspace.path}/weg')..createSync();
    vanishing.deleteSync();

    final location = await startPortableData(
      environment: {portableEnvironmentVariable: vanishing.path},
    );

    expect(location.isPortable, isFalse);
  });

  group('a carried household is not lost over its settings (#496)', () {
    late Directory installation;
    late File settings;

    setUp(() async {
      installation = Directory('${workspace.path}/rechner')..createSync();
      final folder = Directory('${workspace.path}/stick')..createSync();
      settings = File('${folder.path}/${PortablePreferencesStore.fileName}');
    });

    Future<PortableLocation> start() async {
      SharedPreferences.resetStatic();
      SharedPreferencesStorePlatform.instance = platformStore;
      final location = await startPortableData(
        environment: {portableEnvironmentVariable: settings.parent.path},
        installationDirectory: () async => installation,
      );
      return location;
    }

    /// The first run on the stick, left with a household in it.
    Future<void> use() async {
      await start();
      await const HouseholdProfileStore().save(
        const HouseholdProfile(id: 'h-1', name: 'Wir', countryCode: 'DE'),
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('preparednessHubV1', '{"plan":"Krisenplan"}');
    }

    Future<String?> household() async =>
        (await const HouseholdProfileStore().load())?.id;

    test('with a character too many in the file', () async {
      await use();
      settings.writeAsStringSync('${settings.readAsStringSync()}}');

      expect((await start()).isPortable, isTrue);
      expect(await household(), 'h-1');
      // And it stays, once anything has been written.
      await (await SharedPreferences.getInstance()).setString('n', 'x');
      await start();
      expect(await household(), 'h-1');
      expect(
        (await SharedPreferences.getInstance()).getString('preparednessHubV1'),
        contains('Krisenplan'),
      );
    });

    test('with only the write there that had not got its name', () async {
      await use();
      settings.renameSync('${settings.path}.neu');

      expect((await start()).isPortable, isTrue);
      expect(await household(), 'h-1');
    });

    test('with settings that cannot be read right now', () async {
      await use();
      final held = settings.renameSync('${settings.path}.held');
      // A folder of that name: it is there, and reading it fails.
      final blocked = Directory(settings.path)..createSync();

      // Not an empty household on the stick, but none, and the app says
      // which folder is out of reach.
      final location = await start();
      expect(location.isPortable, isFalse);
      expect(location.missingChoice, settings.parent.path);
      await (await SharedPreferences.getInstance()).setString('n', 'x');

      blocked.deleteSync();
      held.renameSync(settings.path);
      expect((await start()).isPortable, isTrue);
      expect(await household(), 'h-1');
    });
  });
}
