import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:preppsuite_flutter/core/platform_storage.dart';
import 'package:preppsuite_flutter/core/resource_limits.dart';
import 'package:preppsuite_flutter/features/incoming_files/application/incoming_file.dart';
import 'package:preppsuite_flutter/features/incoming_files/application/incoming_file_store.dart';
import 'package:preppsuite_flutter/features/incoming_files/application/incoming_files.dart';
import 'package:preppsuite_flutter/features/knowledge/application/personal_document_store.dart';
import 'package:preppsuite_flutter/features/maps/application/pmtiles_archive.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the app makes of a file another app hands it (#533): which import
/// it goes to, what is turned away, and what becomes of the file.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    folder = Directory.systemTemp.createTempSync('preppsuite-incoming');
  });
  tearDown(() => folder.deleteSync(recursive: true));

  Future<IncomingFileCheck> check(String name, Object content) {
    final bytes = content is String
        ? utf8.encode(content)
        : content as List<int>;
    return checkIncomingFile(
      IncomingFile(location: 'x', name: name),
      open: (_) async => _Bytes(bytes),
    );
  }

  group('the content decides where it has a signature', () {
    for (final (name, content, kind, called) in [
      (
        't.gpx',
        '<?xml version="1.0"?>\n<gpx>',
        IncomingFileKind.places,
        't.gpx',
      ),
      ('t.kml', '<kml xmlns="x">', IncomingFileKind.places, 't.kml'),
      ('t.xml', '<gpx version="1.1">', IncomingFileKind.places, 't.xml'),
      ('plan.pdf', '%PDF-1.7\n', IncomingFileKind.document, 'plan.pdf'),
      ('buch.epub', 'PK\x03\x04…', IncomingFileKind.document, 'buch.epub'),
      ('wiki.zim', 'ZIM\x04\x06\x00', IncomingFileKind.archive, 'wiki.zim'),
      ('karte.pmtiles', 'PMTiles\x03', IncomingFileKind.map, 'karte.pmtiles'),
      (
        'b.preppsuite',
        'PSBACKUP\x03\x00',
        IncomingFileKind.backup,
        'b.preppsuite',
      ),
      (
        'alt.json',
        '{"preppsuiteBackup":2,"salt":"x"}',
        IncomingFileKind.backup,
        'alt.json',
      ),
      // As a messenger passes them on: no extension, or a wrong one.
      ('document', '%PDF-1.4', IncomingFileKind.document, 'document.pdf'),
      ('file.bin', '<gpx>', IncomingFileKind.places, 'file.bin.gpx'),
      ('datei', 'PSBACKUP\x03', IncomingFileKind.backup, 'datei.preppsuite'),
      (
        'buch',
        'PK\x03\x04mimetypeapplication/epub+zip',
        IncomingFileKind.document,
        'buch.epub',
      ),
      // A program that says it is a document stays one with a document's
      // name, which is what the library stores.
      ('Plan.bat', '%PDF-1.4', IncomingFileKind.document, 'Plan.bat.pdf'),
    ]) {
      test('$name goes to $kind', () async {
        final found = await check(name, content);
        expect(found.kind, kind);
        expect(found.name, called);
      });
    }

    test('texts without one are known by their name', () async {
      expect(
        (await check('vorrat.csv', 'Name;Menge\nReis;2')).kind,
        IncomingFileKind.inventory,
      );
      expect(
        (await check('Notiz.MD', '# Plan')).kind,
        IncomingFileKind.document,
      );
      // A spreadsheet writes UTF-16, which is full of zero bytes.
      final utf16 = [
        0xFF,
        0xFE,
        for (final c in 'Name'.codeUnits) ...[c, 0],
      ];
      expect((await check('a.csv', utf16)).kind, IncomingFileKind.inventory);
    });
  });

  group('what is turned away', () {
    test('a file the app has no use for', () async {
      for (final (name, content) in [
        ('foto.jpg', '\xFF\xD8\xFF\xE0'),
        ('brief.docx', 'PK\x03\x04[Content_Types].xml'),
        ('route.kmz', 'PK\x03\x04doc.kml'),
        ('notiz.txt', 'Milch kaufen'),
        ('daten.json', '{"a":1}'),
        ('app', ''),
      ]) {
        final found = await check(name, content);
        expect(found.kind, isNull, reason: name);
        expect(found.refusal, IncomingFileRefusal.unknown, reason: name);
      }
    });

    test('a file that is not what its name says', () async {
      for (final (name, content) in [
        ('karte.pmtiles', 'ZIP'),
        ('wiki.zim', '<html>404'),
        ('plan.pdf', '<html>Bitte anmelden'),
        ('treffpunkt.gpx', ''),
        ('vorrat.csv', '\x00\x01\x02'),
        ('sicherung.preppsuite', 'halb'),
      ]) {
        expect(
          (await check(name, content)).refusal,
          IncomingFileRefusal.damaged,
          reason: name,
        );
      }
    });

    test('a file above the limit of its import, unread', () async {
      final source = _Endless('<gpx>');
      final found = await checkIncomingFile(
        const IncomingFile(location: 'x', name: 'riesig.gpx'),
        open: (_) async => source,
      );
      expect(found.refusal, IncomingFileRefusal.tooLarge);
      expect(found.maxBytes, maxImportBytes);
      expect(source.served, lessThan(10000), reason: 'only looked at');
      expect(source.closed, isTrue);

      // An archive is read in pieces, and gigabytes are what it is made of.
      final archive = _Endless('ZIM\x04');
      expect(
        (await checkIncomingFile(
          const IncomingFile(location: 'x', name: 'wiki.zim'),
          open: (_) async => archive,
        )).kind,
        IncomingFileKind.archive,
      );
    });

    test('a file that is gone', () async {
      final found = await checkIncomingFile(
        IncomingFile(location: '${folder.path}/weg.gpx', name: 'weg.gpx'),
      );
      expect(found.refusal, IncomingFileRefusal.unreadable);
    });
  });

  test('a name cannot hide what it says or lead elsewhere', () {
    expect(safeIncomingName('../../etc/passwd'), '_.._etc_passwd');
    expect(safeIncomingName('Plan\u202Efdp.exe'), 'Planfdp.exe');
    expect(safeIncomingName('Zeile\neins.pdf'), 'Zeileeins.pdf');
    expect(safeIncomingName('.versteckt.pdf'), 'versteckt.pdf');
    expect(safeIncomingName('C:\\x.pdf'), 'C__x.pdf');
    expect(safeIncomingName(' \u200B '), 'PreppSuite');
    expect(safeIncomingName('Übersicht Vorräte.csv'), 'Übersicht Vorräte.csv');
    final long = safeIncomingName('${'a' * 300}.pdf');
    expect(long, hasLength(120));
    expect(long, endsWith('.pdf'));
  });

  group('what becomes of the file', () {
    test('a copy made for the app moves, and is not written twice', () async {
      final inbox = Directory(p.join(folder.path, 'Inbox'))..createSync();
      final copy = File(p.join(inbox.path, 'a.zim'))..writeAsStringSync('neu');
      final kept = Directory(p.join(folder.path, 'kept'))..createSync();
      File(p.join(kept.path, 'a.zim')).writeAsStringSync('alt');
      final file = IncomingFile(
        location: copy.path,
        name: 'a.zim',
        isCopy: true,
      );

      final result = await keepIncomingFile(file, name: 'a.zim', folder: kept);
      expect(result.isOwnFile, isTrue);
      expect(copy.existsSync(), isFalse);
      expect(File(p.join(kept.path, 'a.zim')).readAsStringSync(), 'alt');
      expect(File(p.join(kept.path, 'a (2).zim')).readAsStringSync(), 'neu');
    });

    test('an original stays where it is, whatever happens', () async {
      final original = File(p.join(folder.path, 'plan.pdf'))
        ..writeAsStringSync('%PDF');
      final file = IncomingFile(location: original.path, name: 'plan.pdf');
      final kept = await keepIncomingFile(file, name: 'plan.pdf');
      expect(kept.isOwnFile, isFalse);
      await discardKeptFile(kept);
      await releaseIncomingFile(file);
      expect(original.existsSync(), isTrue);
    });

    test('a copy nobody wanted is deleted', () async {
      final copy = File(p.join(folder.path, 'plan.pdf'))
        ..writeAsStringSync('%PDF');
      await releaseIncomingFile(
        IncomingFile(location: copy.path, name: 'plan.pdf', isCopy: true),
      );
      expect(copy.existsSync(), isFalse);
    });

    group('on Android', () {
      const uri = 'content://messenger/1';
      final contents = Uint8List.fromList(
        List.generate(3000000, (i) => i % 251),
      );
      late bool lasting;
      late List<String> released;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

      setUp(() {
        lasting = false;
        released = [];
        messenger
          ..setMockMethodCallHandler(
            IncomingFiles.channel,
            (call) async => call.method == 'keep' ? lasting : null,
          )
          ..setMockMethodCallHandler(nativeStorageChannel, (call) async {
            final arguments = call.arguments as Map;
            switch (call.method) {
              case 'openFile':
                return true;
              case 'release':
                released.add(arguments['uri'] as String);
                return true;
              case 'readRange':
                final from = arguments['offset'] as int;
                final to = from + (arguments['length'] as int);
                return contents.sublist(
                  from.clamp(0, contents.length),
                  to.clamp(0, contents.length),
                );
            }
            return null;
          });
      });
      tearDown(() {
        messenger
          ..setMockMethodCallHandler(IncomingFiles.channel, null)
          ..setMockMethodCallHandler(nativeStorageChannel, null);
      });

      const file = IncomingFile(location: uri, name: 'plan.pdf');

      test('a file the app may keep is not copied', () async {
        lasting = true;
        final kept = await keepIncomingFile(
          file,
          name: 'plan.pdf',
          folder: folder,
        );
        expect(kept, (location: uri, isOwnFile: false));
        expect(folder.listSync(), isEmpty);
      });

      test('one it may read only now is copied, piece by piece', () async {
        final pieces = <int>[];
        final kept = await keepIncomingFile(
          file,
          name: 'plan.pdf',
          folder: folder,
          onBytes: pieces.add,
        );
        final copy = File(p.join(folder.path, 'plan.pdf'));
        expect(copy.readAsBytesSync(), contents);
        expect(pieces, hasLength(3));
        expect(kept.isOwnFile, isTrue);
        expect(folder.listSync(), hasLength(1), reason: 'no part is left');
      });

      test(
        'the permission goes back unless something keeps the file',
        () async {
          await releaseIncomingFile(file);
          expect(released, [uri]);

          released.clear();
          await const PersonalDocumentStore().add(
            location: uri,
            label: 'p.pdf',
          );
          await releaseIncomingFile(file);
          expect(released, isEmpty);
        },
      );
    });

    test('forgotten copies go after a day, a new one does not', () async {
      final inbox = Directory(p.join(folder.path, 'Inbox'))..createSync();
      final copy = File(p.join(inbox.path, 'a.gpx'))..writeAsStringSync('x');
      // The date of the original, which the system keeps on the copy.
      copy.setLastModifiedSync(DateTime(2020));
      await sweepIncomingCopies(inbox);
      expect(copy.existsSync(), isTrue);
      await sweepIncomingCopies(
        inbox,
        now: DateTime.now().add(const Duration(days: 2)),
      );
      expect(copy.existsSync(), isFalse);
      await sweepIncomingCopies(Directory('${folder.path}/fehlt'));
    });
  });

  test('files that came before anybody asked are fetched', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      IncomingFiles.channel,
      (call) async => [
        {'location': '/a/eins.gpx', 'name': 'eins.gpx', 'copy': true},
        {'location': '/a/zwei.csv', 'name': 'zwei.csv'},
        {'name': 'ohne Ort'},
      ],
    );
    addTearDown(
      () => messenger.setMockMethodCallHandler(IncomingFiles.channel, null),
    );
    final files = IncomingFiles()..listen();
    await pumpEventQueue();
    expect(files.length, 2);
    final first = files.take();
    expect((first.name, first.isCopy), ('eins.gpx', true));
    expect(files.take().isCopy, isFalse);
  });

  test('not more wait than anybody would answer', () {
    final files = IncomingFiles()
      ..add([
        for (var i = 0; i < 100; i++) IncomingFile(location: '$i', name: '$i'),
      ]);
    expect(files.length, IncomingFiles.most);
  });
}

class _Bytes implements ByteRangeSource {
  _Bytes(List<int> bytes) : _bytes = Uint8List.fromList(bytes);

  final Uint8List _bytes;

  @override
  Future<Uint8List> read(int offset, int length) async => _bytes.sublist(
    offset.clamp(0, _bytes.length),
    (offset + length).clamp(0, _bytes.length),
  );

  @override
  Future<void> close() async {}
}

/// A file with no end in sight, that counts what was read of it.
class _Endless implements ByteRangeSource {
  _Endless(this._begin);

  final String _begin;
  int served = 0;
  bool closed = false;

  @override
  Future<Uint8List> read(int offset, int length) async {
    served += length;
    final bytes = Uint8List(length)..fillRange(0, length, 0x20);
    if (offset == 0) bytes.setAll(0, latin1.encode(_begin));
    return bytes;
  }

  @override
  Future<void> close() async => closed = true;
}
