import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:preppsuite_flutter/core/portable_data.dart';
import 'package:preppsuite_flutter/core/temporary_files.dart';
import 'package:preppsuite_flutter/core/throwaway_folder.dart';
import 'package:preppsuite_flutter/features/household/application/lock_screen_card_file.dart';
import 'package:preppsuite_flutter/features/maps/application/vector_tile_disk_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

/// A carried copy leaves nothing on the computer it was used on (#539), and
/// an installation on Linux nothing where other accounts can read (#540).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory root;
  late Directory computer;
  late Directory stick;
  late SharedPreferencesStorePlatform platformStore;

  setUp(() {
    root = Directory.systemTemp.createTempSync('unterwegs');
    computer = Directory(p.join(root.path, 'rechner'))..createSync();
    stick = Directory(p.join(root.path, 'stick'))..createSync();
    messenger.setMockMethodCallHandler(paths, (call) async {
      final folder = switch (call.method) {
        'getTemporaryDirectory' => 'tmp',
        'getApplicationCacheDirectory' => 'cache',
        _ => 'daten',
      };
      return (Directory(
        p.join(computer.path, folder),
      )..createSync(recursive: true)).path;
    });
    ShareStaging.cacheFolder = throwawayCacheDirectory;
    ShareStaging.computerCacheFolder = getApplicationCacheDirectory;
    ShareStaging.temporaryFolder = getTemporaryDirectory;
    SharedPreferences.setMockInitialValues({});
    platformStore = SharedPreferencesStorePlatform.instance;
    resetPortableData();
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(paths, null);
    SharedPreferencesStorePlatform.instance = platformStore;
    resetPortableData();
    root.deleteSync(recursive: true);
  });

  Future<void> carry() async {
    await startPortableData(
      environment: {portableEnvironmentVariable: stick.path},
    );
    expect(portableSupportDirectory?.path, stick.path);
  }

  /// Every file under [folder], as paths below it.
  List<String> filesIn(Directory folder) => [
    for (final entity in folder.listSync(recursive: true))
      if (entity is File)
        p.posix.joinAll(p.split(p.relative(entity.path, from: folder.path))),
  ]..sort();

  /// What a look at both maps, a shared list of places and a lock-screen
  /// card write.
  Future<void> use() async {
    for (final folder in [
      await offlineVectorTileCacheFolder(),
      await onlineVectorTileCacheFolder(),
    ]) {
      File(p.join(folder.path, '14_8658_5407_openmaptiles.pbf'))
        ..createSync(recursive: true)
        ..writeAsStringSync('x');
    }
    final places = await const ShareStaging().file('preppsuite-orte.gpx');
    await places.writeAsString('x');
    await (await lockScreenCardFile('karte')).writeAsString('x');
  }

  test('what may be lost goes onto the carried disk', () async {
    await carry();
    await use();

    expect(filesIn(computer), isEmpty);
    expect(
      filesIn(stick).where((file) => file.startsWith('zwischenspeicher/')),
      [
        'zwischenspeicher/.vector_map/14_8658_5407_openmaptiles.pbf',
        'zwischenspeicher/.vector_map_online/14_8658_5407_openmaptiles.pbf',
        'zwischenspeicher/lock-screen-card/karte.png',
        'zwischenspeicher/share/preppsuite-orte.gpx',
      ],
    );
  });

  test('an installation keeps it where the system wants it', () async {
    await use();

    expect(filesIn(computer), [
      'cache/share/preppsuite-orte.gpx',
      'tmp/.vector_map/14_8658_5407_openmaptiles.pbf',
      'tmp/.vector_map_online/14_8658_5407_openmaptiles.pbf',
      'tmp/lock-screen-card/karte.png',
    ]);
    expect(filesIn(stick), isEmpty);
  });

  test('what an earlier version left on the computer goes, and what is on '
      'the disk stays', () async {
    // Up to 3.3.0 a carried copy wrote where an installation does.
    await use();
    final foreign = File(p.join(computer.path, 'tmp', 'fremd.txt'))
      ..writeAsStringSync('x');
    await carry();
    await use();
    final onStick = filesIn(stick);

    await clearTilesInTemporaryFolder();
    await deleteLockScreenCardsInTemporaryFolder();
    await const ShareStaging().sweep(
      now: DateTime.now().add(const Duration(minutes: 30)),
    );
    // Young enough that the app it was given to may still be reading it.
    expect(filesIn(computer), [
      'cache/share/preppsuite-orte.gpx',
      'tmp/fremd.txt',
    ]);
    expect(filesIn(stick), onStick);

    await const ShareStaging().sweep(
      now: DateTime.now().add(const Duration(hours: 2)),
    );
    expect(filesIn(computer), ['tmp/fremd.txt']);
    expect(foreign.existsSync(), isTrue);
  });

  test('on Linux nothing goes into the folder all accounts share, and what '
      'an earlier version left there goes (#540)', () async {
    // As an earlier version did, on Linux as well.
    await use();
    await const ShareStaging().clear();
    final foreign = File(p.join(computer.path, 'tmp', 'fremd.txt'))
      ..writeAsStringSync('x');
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await use();

    await clearTilesInTemporaryFolder();
    await deleteLockScreenCardsInTemporaryFolder();

    expect(filesIn(computer), [
      'cache/.vector_map/14_8658_5407_openmaptiles.pbf',
      'cache/.vector_map_online/14_8658_5407_openmaptiles.pbf',
      'cache/lock-screen-card/karte.png',
      'cache/share/preppsuite-orte.gpx',
      'tmp/fremd.txt',
    ]);

    // And with the household everything goes, in both places.
    await clearAllVectorTileDiskCaches();
    await deleteLockScreenCardFiles();
    await const ShareStaging().clear();
    expect(filesIn(computer), ['tmp/fremd.txt']);
    expect(foreign.existsSync(), isTrue);
  });

  test('a link in the shared folder does not lead the clean-up elsewhere '
      '(#540)', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final letters = File(p.join(root.path, 'briefe', 'brief.txt'))
      ..createSync(recursive: true)
      ..writeAsStringSync('x');
    final temporary = await getTemporaryDirectory();
    for (final name in ['.vector_map', '.vector_map_online']) {
      Link(p.join(temporary.path, name)).createSync(letters.parent.path);
    }
    Link(
      p.join(temporary.path, 'lock-screen-card'),
    ).createSync(letters.parent.path);

    await clearTilesInTemporaryFolder();
    await deleteLockScreenCardsInTemporaryFolder();

    expect(temporary.listSync(followLinks: false), isEmpty);
    expect(letters.existsSync(), isTrue);
  });

  test('a carried copy on Linux keeps to its disk too', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await carry();
    await use();

    expect(filesIn(computer), isEmpty);
  });

  test('an installation does not take its own tiles for leftovers', () async {
    await use();
    final before = filesIn(computer);

    await clearTilesInTemporaryFolder();
    await deleteLockScreenCardsInTemporaryFolder();

    expect(filesIn(computer), before);
  });

  test('deleting the household empties both places', () async {
    await use();
    await carry();
    await use();

    await clearAllVectorTileDiskCaches();
    await deleteLockScreenCardFiles();
    await const ShareStaging().clear();

    expect(filesIn(computer), isEmpty);
    expect(
      filesIn(stick).where((file) => file.startsWith('zwischenspeicher/')),
      isEmpty,
    );
  });

  test('nothing else is written beside the household without a reason', () {
    // A new use of the computer's own folders is a new thing that can stay
    // on somebody else's computer. Either it takes `throwawayDirectory`, or
    // it is named here with why it does not have to.
    const reasons = {
      'lib/core/throwaway_folder.dart': 'where the choice is made',
      'lib/core/temporary_files.dart': 'clears what earlier versions left',
      'lib/core/notifications_provider.dart':
          'an empty marker, about this computer on purpose',
      'lib/features/home/presentation/signal_tone_player.dart':
          'a tone, deleted when the player goes',
      'lib/features/knowledge/application/text_recognition.dart':
          'deleted before the call returns',
      'lib/features/settings/presentation/leftover_sweeper.dart':
          'clears what the system put there',
    };
    final uses = RegExp(
      r'getTemporaryDirectory|getApplicationCacheDirectory'
      r'|Directory\.systemTemp',
    );
    final found = {
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            file.readAsLinesSync().any(
              (line) =>
                  !line.trimLeft().startsWith('//') && uses.hasMatch(line),
            ))
          p.posix.joinAll(p.split(file.path)),
    };
    expect(found, reasons.keys.toSet());
  });

  test('another archive empties the offline tiles on the disk only', () async {
    await carry();
    await use();

    await clearVectorTileDiskCache();

    expect((await offlineVectorTileCacheFolder()).existsSync(), isFalse);
    expect((await onlineVectorTileCacheFolder()).existsSync(), isTrue);
  });
}
