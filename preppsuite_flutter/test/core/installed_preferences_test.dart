import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
// The plugin the app used to write with. Its own dependency, and what an
// earlier version of the app reads the file with.
// ignore: depend_on_referenced_packages
import 'package:path_provider_linux/path_provider_linux.dart';
import 'package:preppsuite_flutter/core/installed_preferences.dart';
import 'package:preppsuite_flutter/core/local_database_encryption.dart';
import 'package:preppsuite_flutter/core/portable_data.dart';
import 'package:preppsuite_flutter/core/settings_file_store.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_status_store.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:preppsuite_flutter/model/household_profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_linux/shared_preferences_linux.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

class _Paths extends PathProviderLinux {
  _Paths(this.folder);

  final Directory folder;

  @override
  Future<String?> getApplicationSupportPath() async => folder.path;
}

class _NoKeys implements LocalDatabaseKeyStorage {
  @override
  Future<void> delete(String key) async {}

  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> write(String key, String value) async {}
}

/// The installed app on Windows and Linux (#480): the plugin's file, in the
/// plugin's place, without the plugin's way of writing it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  late File file;
  late SharedPreferencesStorePlatform before;

  setUp(() {
    before = SharedPreferencesStorePlatform.instance;
    folder = Directory.systemTemp.createTempSync('installed');
    file = File('${folder.path}/shared_preferences.json');
  });
  tearDown(() {
    SharedPreferencesStorePlatform.instance = before;
    SharedPreferences.resetStatic();
    resetPortableData();
    folder.deleteSync(recursive: true);
  });

  /// The version before, with the plugin's own store.
  Future<SharedPreferences> startBefore() {
    SharedPreferences.resetStatic();
    final store = SharedPreferencesLinux();
    // ignore: invalid_use_of_visible_for_testing_member
    store.pathProvider = _Paths(folder);
    SharedPreferencesStorePlatform.instance = store;
    return SharedPreferences.getInstance();
  }

  Future<SharedPreferences> start() {
    SharedPreferences.resetStatic();
    useInstalledSettingsFile(needed: true, directory: () async => folder);
    return SharedPreferences.getInstance();
  }

  Future<void> fill(SharedPreferences prefs) async {
    await const HouseholdProfileStore().save(
      const HouseholdProfile(id: 'h-1', name: 'Wir', countryCode: 'DE'),
    );
    await prefs.setBool('notificationsEnabled', true);
    await prefs.setInt('expiryLeadDays', 30);
    await prefs.setDouble('daylightLatitude', 52.0);
    await prefs.setStringList('roads', ['A2', 'A39']);
  }

  Future<void> expectFilled(SharedPreferences prefs) async {
    expect((await const HouseholdProfileStore().load())?.id, 'h-1');
    expect(prefs.getBool('notificationsEnabled'), isTrue);
    expect(prefs.getInt('expiryLeadDays'), 30);
    expect(prefs.getDouble('daylightLatitude'), 52.0);
    expect(prefs.getStringList('roads'), ['A2', 'A39']);
  }

  test('an update finds the settings, and so does going back', () async {
    await fill(await startBefore());

    final updated = await start();
    await expectFilled(updated);
    await updated.setString('localeOverride', 'de');

    final back = await startBefore();
    await expectFilled(back);
    expect(back.getString('localeOverride'), 'de');
  });

  test('phones and macOS keep the system\'s store', () {
    useInstalledSettingsFile(needed: false);
    expect(SharedPreferencesStorePlatform.instance, same(before));
  });

  test('a file cut off by a power cut does not cost the household', () async {
    await fill(await start());
    for (final text in [
      '',
      file.readAsStringSync().substring(0, 60),
      '\u0000' * 200,
    ]) {
      file.writeAsStringSync(text);
      final prefs = await start();
      await expectFilled(prefs);
      // The setting that used to finish it off.
      await prefs.setString('localeOverride', 'de');
      await expectFilled(await start());
    }
  });

  test(
    'one the version before left cut off gives back what is whole',
    () async {
      await fill(await startBefore());
      final whole = file.readAsStringSync();
      file.writeAsStringSync(whole.substring(0, whole.length - 8));

      // The version before did not get past this at all.
      await expectLater(startBefore(), throwsFormatException);

      final prefs = await start();
      expect((await const HouseholdProfileStore().load())?.id, 'h-1');
      expect(prefs.getInt('expiryLeadDays'), 30);
    },
  );

  test('settings that cannot be read are an error, not a new app', () async {
    await fill(await start());
    final held = file.renameSync('${file.path}.held');
    final blocked = Directory(file.path)..createSync();

    await expectLater(start(), throwsA(isA<FileSystemException>()));
    await expectLater(
      const HouseholdProfileStore().load(),
      throwsA(isA<FileSystemException>()),
    );

    // "Try again", in the same run.
    blocked.deleteSync();
    held.renameSync(file.path);
    await expectFilled(await SharedPreferences.getInstance());
  });

  test('a folder that is not there yet is made', () async {
    folder.deleteSync();
    final prefs = await start();
    expect(await prefs.setString('localeOverride', 'de'), isTrue);
    expect(file.existsSync(), isTrue);
  });

  test('moving into a carried folder reads the settings through it', () async {
    await fill(await start());
    final whole = file.readAsStringSync();
    file.writeAsStringSync(whole.substring(0, 60));
    final stick = Directory('${folder.path}/stick')..createSync();

    SharedPreferences.resetStatic();
    useInstalledSettingsFile(needed: true, directory: () async => folder);
    await startPortableData(
      environment: {portableEnvironmentVariable: stick.path},
      installationDirectory: () async => folder,
      installationKeys: _NoKeys(),
    );

    expect(portableLocation.isPortable, isTrue);
    await expectFilled(await SharedPreferences.getInstance());
  });

  test('a warning poll writes its times once', () async {
    var writes = 0;
    SharedPreferences.resetStatic();
    SharedPreferencesStorePlatform.instance = SettingsFileStore(
      () async => file,
      rename: (from, to) async {
        if (to == file.path) writes++;
        await from.rename(to);
      },
    );
    await SharedPreferences.getInstance();

    await const WarningPollStatusStore().record(
      complete: true,
      sourcesOk: const {'bbk': true, 'meteoalarm': true},
    );

    expect(writes, 1);
    expect(jsonDecode(file.readAsStringSync()), hasLength(4));
    final status = await const WarningPollStatusStore().load();
    expect(status.lastAttempt, isNotNull);
    expect(status.lastComplete, status.lastAttempt);
    expect(status.sourceComplete.values, everyElement(status.lastAttempt));
  });
}
