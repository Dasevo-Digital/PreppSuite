import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:preppsuite_flutter/core/local_database_encryption.dart';
import 'package:preppsuite_flutter/core/photo_vault.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_photo_service.dart';
import 'package:preppsuite_flutter/features/transfer/application/handover_photos.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryKeyStorage implements LocalDatabaseKeyStorage {
  final values = <String, String>{};

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

/// The pictures of the stock, crossing to a second device.
///
/// They are the one part of a household the snapshot never carried, for a
/// good reason — what is stored is a path into one machine's own folder —
/// and so a second device used to show an inventory of grey placeholders.
void main() {
  const household = 'home';
  late Directory here;
  late Directory there;

  setUp(() async {
    here = await Directory.systemTemp.createTemp('preppsuite-here');
    there = await Directory.systemTemp.createTemp('preppsuite-there');
  });

  tearDown(() async {
    await here.delete(recursive: true);
    await there.delete(recursive: true);
  });

  Future<AppDatabase> database() async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  /// A file with recognisable contents, so a test can tell one picture
  /// from another without decoding anything.
  Future<String> picture(Directory dir, String name, int fill) async {
    final file = File(p.join(dir.path, name));
    await file.writeAsBytes(Uint8List.fromList(List.filled(64, fill)));
    return file.path;
  }

  Future<void> addItem(
    AppDatabase db, {
    required String clientId,
    String? photoPath,
    String? secondPhotoPath,
    String? thirdPhotoPath,
  }) => db.upsertInventoryItem(
    InventoryItemsCompanion.insert(
      clientId: clientId,
      householdId: household,
      name: clientId,
      category: 'food',
      quantity: 1,
      unit: 'Stk',
      storageLocation: 'Keller',
      updatedAt: DateTime.utc(2026, 9, 20),
      photoPath: Value(photoPath),
      secondPhotoPath: Value(secondPhotoPath),
      thirdPhotoPath: Value(thirdPhotoPath),
    ),
  );

  Future<String?> photoOf(AppDatabase db, String clientId) async {
    final rows = await db.inventoryItemsForSync(household);
    return rows.firstWhere((row) => row.clientId == clientId).photoPath;
  }

  Future<InventoryItem> rowOf(AppDatabase db, String clientId) async {
    final rows = await db.inventoryItemsForSync(household);
    return rows.firstWhere((row) => row.clientId == clientId);
  }

  HandoverPhoto incoming(String name, int fill, {int slot = 0}) =>
      HandoverPhoto(
        owner: PhotoOwner.inventory,
        clientId: 'beans',
        name: name,
        bytes: Uint8List.fromList(List.filled(64, fill)),
        slot: slot,
      );

  group('a name that came off the wire', () {
    test('a plain file name is allowed through', () {
      expect(HandoverPhoto.safeName('a3f2.jpg'), 'a3f2.jpg');
    });

    test('anything that is a path is refused', () {
      // The name goes straight into a file path on the receiving device.
      // The other side held up a QR code; that proves it was in the room,
      // not that it is this app.
      for (final hostile in [
        '../../evil.jpg',
        '/etc/passwd',
        r'..\..\evil.jpg',
        r'C:\Windows\evil.jpg',
        'sub/dir.jpg',
        '..',
        '.',
        '',
      ]) {
        expect(HandoverPhoto.safeName(hostile), isNull, reason: hostile);
      }
    });

    test('a photo whose name is a path does not decode at all', () {
      expect(
        HandoverPhoto.fromJson({
          'owner': 'inventory',
          'clientId': 'beans',
          'name': '../escape.jpg',
          'bytes': 'AAAA',
        }),
        isNull,
      );
    });
  });

  test(
    'a picture crosses and the row on the other side points at it',
    () async {
      final sender = await database();
      await addItem(
        sender,
        clientId: 'beans',
        photoPath: await picture(here, 'a.jpg', 7),
      );

      final sent = await readHouseholdPhotos(sender, householdId: household);
      expect(sent, hasLength(1));
      expect(sent.single.clientId, 'beans');
      expect(sent.single.owner, PhotoOwner.inventory);

      // The other device: the same row, no picture.
      final receiver = await database();
      await addItem(receiver, clientId: 'beans');
      expect(
        await applyHouseholdPhotos(
          receiver,
          householdId: household,
          photos: sent,
          into: there,
        ),
        1,
      );

      final stored = await photoOf(receiver, 'beans');
      expect(stored, isNotNull);
      expect(p.dirname(stored!), there.path);
      expect(await File(stored).readAsBytes(), List.filled(64, 7));
    },
  );

  test(
    'the row is pointed at the picture without being marked dirty',
    () async {
      // The stored path belongs to this machine and to no other, so taking
      // a photo in must not look like an edit — or the row would be pushed
      // straight back out carrying a path that means nothing over there.
      final receiver = await database();
      await addItem(receiver, clientId: 'beans');
      final before = (await receiver.inventoryItemsForSync(household)).single;

      await applyHouseholdPhotos(
        receiver,
        householdId: household,
        photos: [
          HandoverPhoto(
            owner: PhotoOwner.inventory,
            clientId: 'beans',
            name: 'a.jpg',
            bytes: Uint8List.fromList(List.filled(64, 7)),
          ),
        ],
        into: there,
      );

      final after = (await receiver.inventoryItemsForSync(household)).single;
      expect(after.updatedAt, before.updatedAt);
      expect(after.dirty, before.dirty);
    },
  );

  test('a picture the other side already has is not sent again', () async {
    final sender = await database();
    await addItem(
      sender,
      clientId: 'beans',
      photoPath: await picture(here, 'a.jpg', 7),
    );
    await addItem(
      sender,
      clientId: 'rice',
      photoPath: await picture(here, 'b.jpg', 9),
    );

    final asked = await readHouseholdPhotos(
      sender,
      householdId: household,
      skip: {'a.jpg'},
    );

    expect(asked.map((photo) => photo.name), ['b.jpg']);
  });

  test('a picture already here is kept, not replaced', () async {
    // Whichever device spoke last must not win: a photo somebody replaced
    // on this device would come back on the next handover.
    final receiver = await database();
    final mine = await picture(there, 'mine.jpg', 3);
    await addItem(receiver, clientId: 'beans', photoPath: mine);

    final taken = await applyHouseholdPhotos(
      receiver,
      householdId: household,
      photos: [
        HandoverPhoto(
          owner: PhotoOwner.inventory,
          clientId: 'beans',
          name: 'theirs.jpg',
          bytes: Uint8List.fromList(List.filled(64, 9)),
        ),
      ],
      into: there,
    );

    expect(taken, 0);
    expect(await photoOf(receiver, 'beans'), mine);
  });

  test('a row whose file went missing gets the incoming picture', () async {
    final receiver = await database();
    await addItem(
      receiver,
      clientId: 'beans',
      photoPath: p.join(there.path, 'gone.jpg'),
    );

    expect(
      await applyHouseholdPhotos(
        receiver,
        householdId: household,
        photos: [
          HandoverPhoto(
            owner: PhotoOwner.inventory,
            clientId: 'beans',
            name: 'theirs.jpg',
            bytes: Uint8List.fromList(List.filled(64, 9)),
          ),
        ],
        into: there,
      ),
      1,
    );
  });

  test('the budget stops a large inventory rather than the handover', () async {
    final sender = await database();
    for (var i = 0; i < 4; i++) {
      await addItem(
        sender,
        clientId: 'item-$i',
        photoPath: await picture(here, 'p$i.jpg', i),
      );
    }

    // Room for two of the four 64-byte pictures.
    final sent = await readHouseholdPhotos(
      sender,
      householdId: household,
      budgetBytes: 140,
    );

    expect(sent, hasLength(2));
    // In name order, so the next handover — which will ask for what is
    // still missing — carries on rather than starting again.
    expect(sent.map((photo) => photo.name), ['p0.jpg', 'p1.jpg']);
  });

  test('what this device holds is what it asks not to be sent', () async {
    final db = await database();
    await addItem(
      db,
      clientId: 'beans',
      photoPath: await picture(here, 'a.jpg', 7),
    );
    await addItem(
      db,
      clientId: 'gone',
      photoPath: p.join(here.path, 'missing.jpg'),
    );

    // Only the one that is really on disk: a row pointing at nothing is
    // exactly the case a handover is meant to repair.
    expect(await localPhotoNames(db, householdId: household), {'a.jpg'});
  });

  group('up to three pictures of one item (#211)', () {
    test('each crosses into the place it had', () async {
      final sender = await database();
      await addItem(
        sender,
        clientId: 'beans',
        photoPath: await picture(here, 'a.jpg', 1),
        secondPhotoPath: await picture(here, 'b.jpg', 2),
        thirdPhotoPath: await picture(here, 'c.jpg', 3),
      );

      final sent = await readHouseholdPhotos(sender, householdId: household);
      expect(
        {for (final photo in sent) photo.name: photo.slot},
        {
          'a.jpg': 0,
          'b.jpg': 1,
          'c.jpg': 2,
        },
      );

      final receiver = await database();
      await addItem(receiver, clientId: 'beans');
      expect(
        await applyHouseholdPhotos(
          receiver,
          householdId: household,
          photos: sent,
          into: there,
        ),
        3,
      );

      final row = await rowOf(receiver, 'beans');
      expect(await File(row.photoPath!).readAsBytes(), List.filled(64, 1));
      expect(
        await File(row.secondPhotoPath!).readAsBytes(),
        List.filled(64, 2),
      );
      expect(await File(row.thirdPhotoPath!).readAsBytes(), List.filled(64, 3));
      expect(row.dirty, isTrue, reason: 'unchanged from the insert');
    });

    test('a third that arrives without the second keeps its place', () async {
      // The budget or an earlier handover can leave the second behind.
      // Moved up into the empty place, the third would be in the way when
      // the second comes next time.
      final receiver = await database();
      await addItem(receiver, clientId: 'beans');

      await applyHouseholdPhotos(
        receiver,
        householdId: household,
        photos: [incoming('c.jpg', 3, slot: 2)],
        into: there,
      );

      final row = await rowOf(receiver, 'beans');
      expect(row.photoPath, isNull);
      expect(row.secondPhotoPath, isNull);
      expect(p.basename(row.thirdPhotoPath!), 'c.jpg');
    });

    test('a place already holding a picture here keeps it', () async {
      final receiver = await database();
      final mine = await picture(there, 'mine.jpg', 5);
      await addItem(receiver, clientId: 'beans', secondPhotoPath: mine);

      final taken = await applyHouseholdPhotos(
        receiver,
        householdId: household,
        photos: [incoming('a.jpg', 1), incoming('b.jpg', 2, slot: 1)],
        into: there,
      );

      expect(taken, 1);
      final row = await rowOf(receiver, 'beans');
      expect(p.basename(row.photoPath!), 'a.jpg');
      expect(row.secondPhotoPath, mine);
    });

    test('a picture the row shows in another place is not doubled', () async {
      // Somebody here put the second photo first. A restored backup does
      // not ask for anything to be left out, and would bring it back into
      // the second place as well.
      final receiver = await database();
      await addItem(
        receiver,
        clientId: 'beans',
        photoPath: await picture(there, 'b.jpg', 2),
      );

      final taken = await applyHouseholdPhotos(
        receiver,
        householdId: household,
        photos: [incoming('b.jpg', 2, slot: 1)],
        into: there,
      );

      expect(taken, 0);
      expect((await rowOf(receiver, 'beans')).secondPhotoPath, isNull);
    });

    test('first pictures go before any second or third', () async {
      final sender = await database();
      await addItem(
        sender,
        clientId: 'beans',
        photoPath: await picture(here, 'z.jpg', 1),
        secondPhotoPath: await picture(here, 'a.jpg', 2),
      );
      await addItem(
        sender,
        clientId: 'rice',
        photoPath: await picture(here, 'y.jpg', 3),
      );

      // Room for two: the two the list shows, not a second photo whose
      // name happens to sort first.
      final sent = await readHouseholdPhotos(
        sender,
        householdId: household,
        budgetBytes: 140,
      );

      expect(sent.map((photo) => photo.name), ['y.jpg', 'z.jpg']);
    });

    test('the place survives the wire, and a missing one is the first', () {
      final photo = incoming('b.jpg', 2, slot: 1);
      final back = HandoverPhoto.fromJson(photo.toJson())!;
      expect(back.slot, 1);

      // What a copy from before #211 sends.
      final old = HandoverPhoto.fromJson({
        'owner': 'inventory',
        'clientId': 'beans',
        'name': 'a.jpg',
        'bytes': 'AAAA',
      });
      expect(old?.slot, 0);
      expect(incoming('a.jpg', 1).toJson().containsKey('slot'), isFalse);
    });

    test('a place the row does not have is refused', () {
      Object? decode(String owner, Object? slot) => HandoverPhoto.fromJson({
        'owner': owner,
        'clientId': 'beans',
        'name': 'a.jpg',
        'bytes': 'AAAA',
        'slot': slot,
      });

      expect(decode('inventory', 3), isNull);
      expect(decode('inventory', -1), isNull);
      expect(decode('inventory', '1'), isNull);
      // A possession keeps its one photo.
      expect(decode('possession', 1), isNull);
      expect(decode('possession', 0), isNotNull);
    });

    test('every place is listed as held', () async {
      final db = await database();
      await addItem(
        db,
        clientId: 'beans',
        photoPath: await picture(here, 'a.jpg', 1),
        thirdPhotoPath: await picture(here, 'c.jpg', 3),
      );

      expect(await localPhotoNames(db, householdId: household), {
        'a.jpg',
        'c.jpg',
      });
    });
  });

  // A deleted row kept its pictures, and every handover and backup carried
  // them, inside the handover's budget, for a row no screen shows (#341).
  group('the pictures of deleted rows', () {
    Future<void> delete(AppDatabase db, String clientId) =>
        (db.update(
          db.inventoryItems,
        )..where((t) => t.clientId.equals(clientId))).write(
          InventoryItemsCompanion(deletedAt: Value(DateTime.utc(2026, 11))),
        );

    test('are neither sent, nor listed as held, nor backed up', () async {
      final db = await database();
      await addItem(
        db,
        clientId: 'beans',
        photoPath: await picture(here, 'a.jpg', 1),
      );
      await addItem(
        db,
        clientId: 'rice',
        photoPath: await picture(here, 'b.jpg', 2),
      );
      await delete(db, 'rice');

      final sent = await readHouseholdPhotos(db, householdId: household);
      expect([for (final photo in sent) photo.name], ['a.jpg']);
      expect(await localPhotoNames(db, householdId: household), {'a.jpg'});
      expect(
        [
          for (final photo in await householdPhotoFiles(
            db,
            householdId: household,
          ))
            p.basename(photo.file.path),
        ],
        ['a.jpg'],
      );
    });

    test('a picture arriving for a row deleted here is not taken', () async {
      final db = await database();
      await addItem(db, clientId: 'beans');
      await delete(db, 'beans');

      final taken = await applyHouseholdPhotos(
        db,
        householdId: household,
        photos: [incoming('a.jpg', 1)],
        into: there,
      );

      expect(taken, 0);
      expect((await rowOf(db, 'beans')).photoPath, isNull);
      expect(File(p.join(there.path, 'a.jpg')).existsSync(), isFalse);
    });

    test('are removed at start, all but what a live row still shows', () async {
      final db = await database();
      final gone = await picture(here, 'gone.jpg', 1);
      final shared = await picture(here, 'shared.jpg', 2);
      final kept = await picture(here, 'kept.jpg', 3);
      await addItem(
        db,
        clientId: 'beans',
        photoPath: gone,
        thirdPhotoPath: shared,
      );
      await addItem(
        db,
        clientId: 'rice',
        photoPath: shared,
        secondPhotoPath: kept,
      );
      await delete(db, 'beans');
      await db.upsertPossession(
        PossessionsCompanion.insert(
          clientId: 'radio',
          householdId: household,
          name: 'Radio',
          photoPath: Value(await picture(here, 'radio.jpg', 4)),
          updatedAt: DateTime.utc(2026, 9, 20),
          deletedAt: Value(DateTime.utc(2026, 11)),
        ),
      );
      final before = await rowOf(db, 'beans');

      expect(await deletePhotosOfDeletedRows(db), 2);

      expect(File(gone).existsSync(), isFalse);
      expect(File(p.join(here.path, 'radio.jpg')).existsSync(), isFalse);
      expect(File(shared).existsSync(), isTrue, reason: 'rice shows it');
      expect(File(kept).existsSync(), isTrue);
      final beans = await rowOf(db, 'beans');
      expect([beans.photoPath, beans.thirdPhotoPath], [null, null]);
      // Not an edit: nothing to send for it.
      expect(beans.updatedAt, before.updatedAt);
      expect(beans.dirty, before.dirty);
      expect((await rowOf(db, 'rice')).photoPaths, [shared, kept]);
      expect(
        (await db.possessionsForSync(household)).single.photoPath,
        isNull,
      );
      expect(await deletePhotosOfDeletedRows(db), 0);
    });

    test('the clean-up waits for picture work under way, and holds back '
        'what starts while it runs', () async {
      final events = <String>[];
      final handover = Completer<void>();
      final first = PhotoFileWork.share(() async {
        events.add('handover begins');
        await handover.future;
        events.add('handover ends');
      });
      final sweeping = Completer<void>();
      final sweep = PhotoFileWork.alone(() async {
        events.add('clean-up begins');
        await sweeping.future;
        events.add('clean-up ends');
      });
      await Future<void>.delayed(Duration.zero);
      expect(events, ['handover begins']);

      handover.complete();
      await first;
      await Future<void>.delayed(Duration.zero);
      expect(events.last, 'clean-up begins');

      final second = PhotoFileWork.share(() async {
        events.add('folder');
      });
      await Future<void>.delayed(Duration.zero);
      expect(events.last, 'clean-up begins');

      sweeping.complete();
      await Future.wait([sweep, second]);
      expect(events, [
        'handover begins',
        'handover ends',
        'clean-up begins',
        'clean-up ends',
        'folder',
      ]);
    });

    test(
      'work that starts while the clean-up only waits is not held back',
      () async {
        // A folder run can take minutes on a slow cloud; a handover must not
        // queue behind it because a clean-up is waiting for its turn.
        final folderRun = Completer<void>();
        final first = PhotoFileWork.share(() => folderRun.future);
        final sweep = PhotoFileWork.alone(() async {});
        var handoverRan = false;
        await PhotoFileWork.share(() async => handoverRan = true);
        expect(handoverRan, isTrue);
        folderRun.complete();
        await Future.wait([first, sweep]);
      },
    );
  });

  // After a lost key and "Neu einrichten" the pictures stay behind, sealed
  // under the old one. A restore brings each back under its own name: it
  // was skipped as already there, counted as restored, and the row pointed
  // at a file that never opened again; the next backup no longer had it
  // (#315).
  group('a picture left behind under a lost key', () {
    late LocalDatabaseEncryption original;
    late Directory keys;

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      original = LocalDatabaseEncryption.instance;
      keys = await Directory.systemTemp.createTemp('preppsuite-keys');
    });

    tearDown(() async {
      LocalDatabaseEncryption.instance = original;
      PhotoVault.forgetDerivedKey();
      await keys.delete(recursive: true);
    });

    Future<LocalDatabaseEncryption> keyIn(String name) async {
      final directory = Directory(p.join(keys.path, name))..createSync();
      final encryption = LocalDatabaseEncryption(storage: _MemoryKeyStorage());
      await encryption.initialize(directory: directory);
      return encryption;
    }

    Uint8List jpeg(int fill) =>
        Uint8List.fromList([0xff, 0xd8, 0xff, ...List.filled(61, fill)]);

    /// `a.jpg` as "Neu einrichten" leaves it in [directory]: sealed under
    /// the key before, with a new key in use since.
    Future<File> leftBehind(Directory directory) async {
      final file = File(p.join(directory.path, 'a.jpg'));
      await PhotoVault(await keyIn('before')).write(file, jpeg(1));
      PhotoVault.forgetDerivedKey();
      LocalDatabaseEncryption.instance = await keyIn('now');
      expect(await const PhotoVault().read(file), isNull);
      return file;
    }

    HandoverPhoto restored() => HandoverPhoto(
      owner: PhotoOwner.inventory,
      clientId: 'beans',
      name: 'a.jpg',
      bytes: jpeg(2),
    );

    test('a restored picture of the same name is written over it', () async {
      final db = await database();
      await addItem(db, clientId: 'beans');
      final file = await leftBehind(there);

      final taken = await applyHouseholdPhotos(
        db,
        householdId: household,
        photos: [restored()],
        into: there,
      );

      expect(taken, 1);
      expect(await const PhotoVault().read(file), jpeg(2));
      expect(await photoOf(db, 'beans'), file.path);
    });

    test('a row that points at it takes the picture that arrives', () async {
      final db = await database();
      final file = await leftBehind(there);
      await addItem(db, clientId: 'beans', photoPath: file.path);

      final taken = await applyHouseholdPhotos(
        db,
        householdId: household,
        photos: [restored()],
        into: there,
      );

      expect(taken, 1);
      expect(await const PhotoVault().read(file), jpeg(2));
    });

    test('is not named as held, so the other side sends it', () async {
      final db = await database();
      final file = await leftBehind(here);
      await addItem(db, clientId: 'beans', photoPath: file.path);
      await addItem(
        db,
        clientId: 'rice',
        photoPath: await picture(here, 'b.jpg', 3),
      );

      expect(await localPhotoNames(db, householdId: household), {'b.jpg'});
    });
  });

  test('many pictures at once each end up in their own place (#501)', () async {
    final db = await database();
    for (var item = 0; item < 8; item++) {
      await addItem(db, clientId: 'item-$item');
    }
    // A folder of that name: this one cannot be written.
    Directory(p.join(there.path, '3-0.jpg')).createSync();

    final taken = await applyHouseholdPhotos(
      db,
      householdId: household,
      photos: [
        for (var slot = 0; slot < 2; slot++)
          for (var item = 0; item < 8; item++)
            HandoverPhoto(
              owner: PhotoOwner.inventory,
              clientId: 'item-$item',
              name: '$item-$slot.jpg',
              bytes: Uint8List.fromList(List.filled(64, 10 * slot + item)),
              slot: slot,
            ),
        // The same picture for the same row again, right behind it.
        HandoverPhoto(
          owner: PhotoOwner.inventory,
          clientId: 'item-7',
          name: '7-1.jpg',
          bytes: Uint8List.fromList(List.filled(64, 99)),
          slot: 2,
        ),
      ],
      into: there,
    );

    expect(taken, 15);
    for (var item = 0; item < 8; item++) {
      final row = await rowOf(db, 'item-$item');
      final places = [row.photoPath, row.secondPhotoPath];
      for (var slot = 0; slot < 2; slot++) {
        if (item == 3 && slot == 0) {
          expect(places[slot], isNull);
          continue;
        }
        final file = File(places[slot]!);
        expect(p.basename(file.path), '$item-$slot.jpg');
        expect(file.readAsBytesSync(), everyElement(10 * slot + item));
      }
      expect(row.thirdPhotoPath, isNull);
    }
    expect(
      there.listSync().map((entry) => p.extension(entry.path)),
      everyElement('.jpg'),
      reason: 'nothing half written',
    );
  });
}
