import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/durable_files.dart';
import 'package:preppsuite_flutter/core/settings_file_store.dart';

/// The settings file against everything that happens to files (#480, #496):
/// each way a write can be cut off, each way the file can be damaged, and a
/// second window writing the same file.
void main() {
  late Directory folder;
  late File file;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('settings');
    file = File('${folder.path}/einstellungen.json');
  });
  tearDown(() => folder.deleteSync(recursive: true));

  File beside(String suffix) => File('${file.path}$suffix');

  /// The app started anew. No waiting for files that do not answer.
  SettingsFileStore start({
    Future<List<int>> Function(File file)? readBytes,
    Future<void> Function(File from, String to)? rename,
    int retries = 0,
  }) => SettingsFileStore(
    () async => file,
    waits: List.filled(retries, Duration.zero),
    readBytes: readBytes ?? (file) => file.readAsBytes(),
    rename: rename ?? renameOver,
  );

  Future<bool> set(SettingsFileStore store, String key, Object value) =>
      store.setValue('String', 'flutter.$key', value);

  Map<String, Object?> onDisk() =>
      (jsonDecode(file.readAsStringSync()) as Map).cast();

  List<File> damagedFiles() => [
    for (final entry in folder.listSync().whereType<File>())
      if (entry.path.contains(SettingsFileStore.damagedSuffix)) entry,
  ];

  /// A household's settings as the app leaves them.
  Future<String> used() async {
    final store = start();
    await set(store, 'householdProfile', '{"id":"haushalt-1"}');
    await set(store, 'preparednessHubV1', '{"plan":"Krisenplan"}');
    await store.setValue('StringList', 'flutter.roads', <String>['A2', 'A39']);
    await store.setValue('Double', 'flutter.radius', 2.5);
    return file.readAsStringSync();
  }

  const household = {
    'flutter.householdProfile': '{"id":"haushalt-1"}',
    'flutter.preparednessHubV1': '{"plan":"Krisenplan"}',
    'flutter.roads': ['A2', 'A39'],
    'flutter.radius': 2.5,
  };

  /// Starts, looks, writes one more setting and starts again.
  Future<void> expectKept({Map<String, Object> values = household}) async {
    final store = start();
    expect(await store.getAll(), values);
    expect(await set(store, 'localeOverride', 'de'), isTrue);
    final after = {...values, 'flutter.localeOverride': 'de'};
    expect(await start().getAll(), after);
    expect(onDisk(), after);
    expect(jsonDecode(beside('.vorher').readAsStringSync()), after);
    expect(beside('.neu').existsSync(), isFalse);
  }

  group('a write cut off', () {
    test('while the next version is being written', () async {
      final whole = await used();
      beside('.neu').writeAsStringSync(whole.substring(0, 40));
      await expectKept();
    });

    test('with the next version written and not yet named', () async {
      await used();
      beside('.neu').writeAsStringSync('{"flutter.householdProfile":"neuer"}');
      // The settings themselves are whole, and count.
      await expectKept();
    });

    test('with only the next version there', () async {
      await used();
      file.renameSync(beside('.neu').path);
      beside('.vorher').deleteSync();
      await expectKept();
    });

    test('with only the last good copy there', () async {
      await used();
      file.deleteSync();
      await expectKept();
    });

    test('while the last good copy is being written', () async {
      final whole = await used();
      beside('.vorher').deleteSync();
      beside('.vorher.neu').writeAsStringSync(whole.substring(0, 40));
      await expectKept();
      expect(beside('.vorher.neu').existsSync(), isFalse);
    });

    test('at every rename: the next start has the old or the new', () async {
      await used();
      file.writeAsStringSync('{"flutter.householdProfile":"{\\"id');
      // Damaged file aside, settings into place, copy into place.
      for (var allowed = 0; allowed < 3; allowed++) {
        var renames = 0;
        final store = start(
          rename: (from, to) async {
            if (renames++ == allowed) {
              throw FileSystemException('cut off', to);
            }
            await from.rename(to);
          },
        );
        await set(store, 'n', '$allowed');
        final next = await start().getAll();
        for (final MapEntry(:key, :value) in household.entries) {
          expect(next[key], value, reason: '$key after $allowed renames');
        }
      }
    });

    test('and tried again in the same run', () async {
      await used();
      var full = true;
      final store = start(
        rename: (from, to) async {
          if (full) throw FileSystemException('no space', to);
          await from.rename(to);
        },
      );
      expect(await set(store, 'localeOverride', 'de'), isFalse);
      expect(onDisk(), household);
      // The session goes on with it, and the next write takes it along.
      expect((await store.getAll())['flutter.localeOverride'], 'de');
      full = false;
      expect(await set(store, 'theme', 'dark'), isTrue);
      expect(onDisk(), {
        ...household,
        'flutter.localeOverride': 'de',
        'flutter.theme': 'dark',
      });
    });

    test('because nothing can be written beside', () async {
      await used();
      // A folder under that name: writing the file fails, as on a full disk.
      final blocked = Directory(beside('.neu').path)..createSync();
      final store = start();
      expect(await set(store, 'localeOverride', 'de'), isFalse);
      expect(onDisk(), household);
      expect(await start().getAll(), household);
      blocked.deleteSync();
      expect(await store.remove('flutter.radius'), isTrue);
      expect(onDisk().keys, contains('flutter.localeOverride'));
      expect(onDisk().keys, isNot(contains('flutter.radius')));
    });

    test('of the copy alone does not count as a failed write', () async {
      await used();
      Directory(beside('.vorher.neu').path).createSync();
      final store = start();
      expect(await set(store, 'localeOverride', 'de'), isTrue);
      expect(onDisk()['flutter.localeOverride'], 'de');
      expect(jsonDecode(beside('.vorher').readAsStringSync()), household);
    });
  });

  group('a damaged file', () {
    final damage = <String, List<int> Function(String whole)>{
      'cut off': (whole) => utf8.encode(whole.substring(0, 70)),
      'with a character too many': (whole) => utf8.encode('$whole}'),
      'of zeros': (whole) => List.filled(whole.length, 0),
      'that is no text': (whole) => [...utf8.encode(whole), 0xC3, 0x28],
      'with something else in it': (_) => utf8.encode('[1, 2]'),
    };
    for (final MapEntry(key: name, value: damaged) in damage.entries) {
      test('$name gives way to the last good copy and is kept', () async {
        final contents = damaged(await used());
        file.writeAsBytesSync(contents);

        // Looking changes nothing.
        await start().getAll();
        expect(file.readAsBytesSync(), contents);
        expect(damagedFiles(), isEmpty);

        await expectKept();
        expect(damagedFiles().single.readAsBytesSync(), contents);
      });
    }

    test('and empty gives way to the last good copy', () async {
      await used();
      file.writeAsStringSync('');
      await expectKept();
      // Nothing in it, nothing to keep.
      expect(damagedFiles(), isEmpty);
    });

    test('without a copy keeps every setting that is still whole', () async {
      final whole = await used();
      beside('.vorher').deleteSync();
      file.writeAsStringSync('$whole}');
      await expectKept();

      beside('.vorher').deleteSync();
      // Cut off inside the second setting.
      file.writeAsStringSync(whole.substring(0, whole.indexOf('Krisen')));
      await expectKept(
        values: {'flutter.householdProfile': '{"id":"haushalt-1"}'},
      );
      expect(damagedFiles(), hasLength(2));
    });

    test('is noticed when it happens while the app runs', () async {
      await used();
      final store = start();
      await store.getAll();
      file.writeAsStringSync('{"flutter.ho');
      expect(await store.getAll(), household);
      expect(await set(store, 'localeOverride', 'de'), isTrue);
      expect(onDisk(), {...household, 'flutter.localeOverride': 'de'});
      expect(damagedFiles().single.readAsStringSync(), '{"flutter.ho');
    });

    test('is kept three times and no more', () async {
      for (var i = 0; i < 5; i++) {
        file.writeAsStringSync('damaged $i');
        await set(start(), 'n', '$i');
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      final contents = [
        for (final damaged in damagedFiles()) damaged.readAsStringSync(),
      ]..sort();
      expect(contents, ['damaged 2', 'damaged 3', 'damaged 4']);
    });

    test('goes with a household that is deleted', () async {
      await used();
      file.writeAsStringSync('{"flutter.householdProfile":"{');
      final store = start();
      await set(store, 'localeOverride', 'de');
      await store.clear();
      await store.forgetDamaged();

      expect(damagedFiles(), isEmpty);
      for (final entry in folder.listSync().whereType<File>()) {
        expect(entry.readAsStringSync(), isNot(contains('haushalt-1')));
      }
    });

    test('goes with it even where the copy could not follow', () async {
      await used();
      final store = start(
        rename: (from, to) async {
          if (to.endsWith('.vorher')) throw FileSystemException('held', to);
          await from.rename(to);
        },
      );
      await store.clear();
      await store.forgetDamaged();
      expect(beside('.vorher').existsSync(), isFalse);
      expect(onDisk(), isEmpty);
    });
  });

  group('a file that is there and cannot be read', () {
    test('is asked again', () async {
      await used();
      var held = 3;
      final store = start(
        retries: 3,
        readBytes: (file) async {
          if (held-- > 0) throw FileSystemException('held', file.path);
          return file.readAsBytes();
        },
      );
      expect(await store.getAll(), household);
    });

    test('is not empty, and nothing is written over it', () async {
      await used();
      var held = true;
      final store = start(
        retries: 2,
        readBytes: (file) async {
          if (held) throw FileSystemException('held', file.path);
          return file.readAsBytes();
        },
      );
      await expectLater(store.getAll(), throwsA(isA<FileSystemException>()));
      expect(await set(store, 'localeOverride', 'de'), isFalse);
      expect(onDisk(), household);

      // Once it answers, everything is there, the setting included.
      held = false;
      expect(await store.getAll(), {
        ...household,
        'flutter.localeOverride': 'de',
      });
      expect(await set(store, 'theme', 'dark'), isTrue);
      expect(onDisk().keys, hasLength(household.length + 2));
    });

    test('nor while the app runs', () async {
      await used();
      var held = false;
      final store = start(
        readBytes: (file) async {
          if (held) throw FileSystemException('held', file.path);
          return file.readAsBytes();
        },
      );
      await store.getAll();
      held = true;
      expect(await store.getAll(), household);
      expect(await set(store, 'localeOverride', 'de'), isFalse);
      expect(onDisk(), household);
    });
  });

  group('two windows', () {
    test('keep what the other one wrote', () async {
      await used();
      final first = start();
      final second = start();
      await first.getAll();
      await second.getAll();

      await set(first, 'a', 'one');
      await set(second, 'b', 'two');
      await first.remove('flutter.radius');

      final both = {...household, 'flutter.a': 'one', 'flutter.b': 'two'}
        ..remove('flutter.radius');
      expect(onDisk(), both);
      // Read again, not remembered.
      expect(await first.getAll(), both);
      expect(await second.getAll(), both);
    });

    /// Another process with the lock, until it is told to let go.
    Future<Process> holdLock() async {
      final process = await Process.start('python3', [
        '-c',
        'import fcntl, sys\n'
            'f = open(sys.argv[1], "a")\n'
            'fcntl.lockf(f, fcntl.LOCK_EX)\n'
            'print("held", flush=True)\n'
            'sys.stdin.readline()\n',
        '${folder.path}/.einstellungen.json.sperre',
      ]);
      addTearDown(process.kill);
      await process.stdout.first;
      return process;
    }

    test('write one after the other', () async {
      await used();
      final other = await holdLock();
      final store = start();
      var saved = false;
      final writing = set(
        store,
        'localeOverride',
        'de',
      ).whenComplete(() => saved = true);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(saved, isFalse);

      // What the other window writes before it lets go is kept.
      file.writeAsStringSync(jsonEncode({...onDisk(), 'flutter.b': 'two'}));
      other.stdin.writeln();
      expect(await writing, isTrue);
      expect(onDisk(), {
        ...household,
        'flutter.b': 'two',
        'flutter.localeOverride': 'de',
      });
    }, skip: _noPython);

    test('do not wait for one that hangs', () async {
      await used();
      await holdLock();
      expect(await set(start(), 'localeOverride', 'de'), isTrue);
      expect(onDisk()['flutter.localeOverride'], 'de');
    }, skip: _noPython);
  });

  test('a crowd of settings is written together', () async {
    var written = 0;
    final store = start(
      rename: (from, to) async {
        if (to == file.path) written++;
        await from.rename(to);
      },
    );
    expect(
      await Future.wait([
        for (var i = 0; i < 40; i++) set(store, 'key$i', '$i'),
      ]),
      everyElement(isTrue),
    );
    expect(onDisk(), hasLength(40));
    expect(written, lessThanOrEqualTo(2));
  });

  test('the same value again does not touch the disk', () async {
    var renames = 0;
    final store = start(
      rename: (from, to) async {
        renames++;
        await from.rename(to);
      },
    );
    await set(store, 'a', 'one');
    renames = 0;
    expect(await set(store, 'a', 'one'), isTrue);
    expect(renames, 0);
  });

  test('a number JSON has no word for does not spoil the file', () async {
    await used();
    final store = start();
    expect(await set(store, 'radius', double.nan), isFalse);
    expect(await set(store, 'localeOverride', 'de'), isTrue);
    expect(onDisk()['flutter.radius'], 2.5);
  });

  test('a value cut off is no value', () {
    expect(salvageSettings('{"flutter.days":12'), isEmpty);
    expect(salvageSettings('{"flutter.days":12,"flutter.x":"a'), {
      'flutter.days': 12,
    });
    expect(
      salvageSettings(
        r'{"flutter.a":"sagt \",\"flutter.b\":1\"","flutter.c":3}}',
      ),
      {'flutter.a': 'sagt ","flutter.b":1"', 'flutter.c': 3},
    );
  });
}

/// The lock is held by processes, not by stores, so a second one is needed
/// to see it.
final Object _noPython = () {
  if (Platform.isWindows) return 'no fcntl on Windows';
  try {
    return Process.runSync('python3', ['--version']).exitCode == 0
        ? false
        : 'python3 is not here';
  } on ProcessException {
    return 'python3 is not here';
  }
}();
