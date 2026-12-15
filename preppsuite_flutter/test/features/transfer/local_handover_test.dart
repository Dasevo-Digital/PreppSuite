import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:preppsuite_flutter/features/sharing/application/carried_settings.dart';
import 'package:preppsuite_flutter/features/sharing/application/folder_crypto.dart';
import 'package:preppsuite_flutter/features/sharing/application/settings_sync_store.dart';
import 'package:preppsuite_flutter/features/sharing/application/snapshot_exchange.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:preppsuite_flutter/features/transfer/application/handover_payload.dart';
import 'package:preppsuite_flutter/features/transfer/application/handover_photos.dart';
import 'package:preppsuite_flutter/features/transfer/application/local_handover.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Two devices, a real socket between them.
///
/// Nothing is mocked here on purpose: the host binds a port, the guest
/// opens a connection to it, and the bodies really are encrypted and
/// decrypted. A handover that works against a fake and not against a
/// socket is the only kind of failure that matters in this file.
void main() {
  for (final declared in [true, false]) {
    test(
      'oversized ${declared ? "declared" : "chunked"} response is stopped before applying data',
      () async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((request) async {
          await request.drain<void>();
          if (declared) request.response.contentLength = 100000;
          request.response.bufferOutput = false;
          request.response.add(List.filled(33, 32));
          try {
            await request.response.flush();
            if (!declared) await request.response.close();
          } on Object {
            return;
          }
          // Leave the response open: rejection must not wait for EOF.
        });
        await expectLater(
          joinLocalHandover(
            db: db,
            deviceId: 'guest',
            householdId: 'home',
            maxResponseBytes: 32,
            exchangeTimeout: const Duration(seconds: 2),
            invitation: LocalHandoverInvitation(
              addresses: ['127.0.0.1'],
              port: server.port,
              householdId: 'home',
              key: FolderKey(Uint8List(32)),
            ),
          ),
          throwsA(
            isA<LocalHandoverException>().having(
              (e) => e.reason,
              'reason',
              LocalHandoverFailure.tooLarge,
            ),
          ),
        );
        expect(await db.inventoryItemsForSync('home'), isEmpty);
      },
    );
  }

  test(
    'a stalled unauthenticated POST does not block another connection',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final host = await LocalHandoverHost.start(
        db: db,
        deviceId: 'host',
        householdId: 'home',
        addresses: ['127.0.0.1'],
      );
      addTearDown(host.stop);
      final slow = await Socket.connect('127.0.0.1', host.invitation.port);
      addTearDown(slow.destroy);
      slow.write(
        'POST /handover HTTP/1.1\r\nHost: localhost\r\nContent-Length: 100\r\n\r\na',
      );
      await slow.flush();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      final next = await client.get(
        '127.0.0.1',
        host.invitation.port,
        '/probe',
      );
      expect(
        (await next.close().timeout(const Duration(seconds: 2))).statusCode,
        404,
      );
    },
  );

  for (final trickle in [false, true]) {
    test('an unauthenticated body expires (trickle: $trickle)', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final host = await LocalHandoverHost.start(
        db: db,
        deviceId: 'host',
        householdId: 'home',
        addresses: ['127.0.0.1'],
        requestIdleTimeout: const Duration(milliseconds: 100),
        requestBodyTimeout: const Duration(milliseconds: 300),
      );
      addTearDown(host.stop);
      final slow = await Socket.connect('127.0.0.1', host.invitation.port);
      addTearDown(slow.destroy);
      // A peer still uploading may receive a TCP reset after the bounded
      // error response. Both release the slot without an unhandled sink error.
      unawaited(slow.done.then<void>((_) {}, onError: (Object _) {}));
      final answer = utf8.decoder
          .bind(slow)
          .join()
          .then<String>(
            (text) => text,
            onError: (Object error) {
              if (error is SocketException) return 'closed';
              throw error;
            },
          );
      slow.write(
        'POST /handover HTTP/1.1\r\nHost: localhost\r\nContent-Length: 10000\r\n\r\na',
      );
      await slow.flush();
      final timer = trickle
          ? Timer.periodic(
              const Duration(milliseconds: 25),
              (_) => slow.write('a'),
            )
          : null;
      addTearDown(() => timer?.cancel());
      final response = await answer.timeout(const Duration(seconds: 2));
      expect(response == 'closed' || response.contains('408'), isTrue);
      timer?.cancel();
    });
  }

  test(
    'busy slots are bounded and released when their connections close',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final host = await LocalHandoverHost.start(
        db: db,
        deviceId: 'host',
        householdId: 'home',
        addresses: ['127.0.0.1'],
      );
      addTearDown(host.stop);
      final sockets = <Socket>[];
      addTearDown(() {
        for (final socket in sockets) {
          socket.destroy();
        }
      });
      for (var i = 0; i < 2; i++) {
        final socket = await Socket.connect('127.0.0.1', host.invitation.port);
        sockets.add(socket);
        socket.write(
          'POST /handover HTTP/1.1\r\nHost: localhost\r\nContent-Length: 100\r\n\r\na',
        );
        await socket.flush();
      }
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      Future<int> status() async {
        final request = await client.get(
          '127.0.0.1',
          host.invitation.port,
          '/probe',
        );
        final response = await request.close().timeout(
          const Duration(seconds: 2),
        );
        await response.drain<void>();
        return response.statusCode;
      }

      expect(await status(), 503);
      final guest = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(guest.close);
      await expectLater(
        joinLocalHandover(
          db: guest,
          deviceId: 'guest',
          householdId: 'home',
          invitation: host.invitation,
        ),
        throwsA(
          isA<LocalHandoverException>().having(
            (error) => error.reason,
            'reason',
            LocalHandoverFailure.interrupted,
          ),
        ),
      );
      for (final socket in sockets) {
        socket.destroy();
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(await status(), 404);
    },
  );
  const householdId = 'household-1';

  AppDatabase open() {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  Future<void> putItem(
    AppDatabase db, {
    required String id,
    required String name,
    required double quantity,
    required DateTime updatedAt,
    String household = householdId,
  }) {
    return db.upsertInventoryItem(
      InventoryItemsCompanion.insert(
        clientId: id,
        householdId: household,
        name: name,
        category: 'Lebensmittel',
        quantity: quantity,
        unit: 'kg',
        storageLocation: 'Keller',
        updatedAt: updatedAt,
      ),
    );
  }

  /// A host bound to loopback. Only in a test does that address make
  /// sense — a real guest could never reach it, which is why
  /// `localAddresses` leaves it out.
  Future<LocalHandoverHost> hostOn(
    AppDatabase db, {
    String? household,
    int? maxRequestBytes,
    CarriedHousehold offering = const CarriedHousehold(),
  }) async {
    final host = await LocalHandoverHost.start(
      db: db,
      deviceId: 'device-a',
      householdId: household ?? householdId,
      addresses: const ['127.0.0.1'],
      maxRequestBytes: maxRequestBytes ?? localHandoverMaxRequestBytes,
      offering: offering,
    );
    addTearDown(host.stop);
    return host;
  }

  /// A directory that stands in for one device's photo folder.
  Future<Directory> folder(String name) async {
    final dir = await Directory.systemTemp.createTemp('preppsuite-$name');
    addTearDown(() => dir.delete(recursive: true));
    return dir;
  }

  test('both sides come out agreeing, not one copied onto the other', () async {
    final a = open();
    final b = open();

    await putItem(
      a,
      id: 'item-a',
      name: 'Haferflocken',
      quantity: 2,
      updatedAt: DateTime.utc(2026, 9, 13, 10),
    );
    await putItem(
      b,
      id: 'item-b',
      name: 'Passierte Tomaten',
      quantity: 6,
      updatedAt: DateTime.utc(2026, 9, 13, 11),
    );

    final host = await hostOn(a);
    final result = await joinLocalHandover(
      db: b,
      deviceId: 'device-b',
      householdId: householdId,
      invitation: host.invitation,
    );

    expect(result.received, 1, reason: 'the guest learned the host\'s row');

    Future<List<String>> namesIn(AppDatabase db) async => [
      for (final item in await db.watchInventoryItems(householdId).first)
        item.name,
    ];

    expect(await namesIn(a), ['Haferflocken', 'Passierte Tomaten']);
    expect(await namesIn(b), ['Haferflocken', 'Passierte Tomaten']);
  });

  test('the host is told what happened', () async {
    final a = open();
    final b = open();
    await putItem(
      b,
      id: 'item-b',
      name: 'Linsen',
      quantity: 3,
      updatedAt: DateTime.utc(2026, 9, 13, 11),
    );

    final host = await hostOn(a);
    final seen = host.handovers.first;

    await joinLocalHandover(
      db: b,
      deviceId: 'device-b',
      householdId: householdId,
      invitation: host.invitation,
    );

    expect((await seen).received, 1);
  });

  test('doing it twice changes nothing the second time', () async {
    final a = open();
    final b = open();
    await putItem(
      a,
      id: 'item-a',
      name: 'Haferflocken',
      quantity: 2,
      updatedAt: DateTime.utc(2026, 9, 13, 10),
    );

    final host = await hostOn(a);
    Future<LocalHandoverResult> run() => joinLocalHandover(
      db: b,
      deviceId: 'device-b',
      householdId: householdId,
      invitation: host.invitation,
    );

    expect((await run()).received, 1);
    expect((await run()).received, 0);
  });

  test('refuses an oversized handover before buffering it', () async {
    final host = await hostOn(open(), maxRequestBytes: 32);
    final client = HttpClient();
    addTearDown(client.close);

    final request = await client.post(
      '127.0.0.1',
      host.invitation.port,
      '/handover',
    );
    request.add(List<int>.filled(33, 0x61));
    final response = await request.close();

    expect(response.statusCode, HttpStatus.requestEntityTooLarge);
    await response.drain();
  });

  group('a host that cannot finish (#352)', () {
    test('turns the guest away before taking anything, and says why', () async {
      final a = open();
      final b = open();
      // A row from an older version holding a number nothing may send.
      await putItem(
        a,
        id: 'item-a',
        name: 'Reis',
        quantity: -2,
        updatedAt: DateTime.utc(2026, 9, 13, 10),
      );
      await putItem(
        b,
        id: 'item-b',
        name: 'Linsen',
        quantity: 3,
        updatedAt: DateTime.utc(2026, 9, 13, 11),
      );

      final host = await hostOn(a);
      final failure = host.failures.first;

      await expectLater(
        joinLocalHandover(
          db: b,
          deviceId: 'device-b',
          householdId: householdId,
          invitation: host.invitation,
        ),
        throwsA(
          isA<LocalHandoverException>().having(
            (error) => error.reason,
            'reason',
            LocalHandoverFailure.hostFailed,
          ),
        ),
      );
      expect(
        await failure,
        isA<InventoryNeedsCorrection>().having(
          (error) => error.names,
          'names',
          ['Reis'],
        ),
      );
      expect(
        [
          for (final item in await a.inventoryItemsForSync(householdId))
            item.name,
        ],
        ['Reis'],
        reason: 'nothing of the guest was taken for a handover that failed',
      );
    });

    test('a refused size is reported as one, not as unreadable', () async {
      final host = await hostOn(open(), maxRequestBytes: 100);
      final guest = open();
      await putItem(
        guest,
        id: 'item-b',
        name: 'Linsen',
        quantity: 3,
        updatedAt: DateTime.utc(2026, 9, 13, 11),
      );

      await expectLater(
        joinLocalHandover(
          db: guest,
          deviceId: 'device-b',
          householdId: householdId,
          invitation: host.invitation,
        ),
        throwsA(
          isA<LocalHandoverException>().having(
            (error) => error.reason,
            'reason',
            LocalHandoverFailure.tooLarge,
          ),
        ),
      );
    });

    test('a stranger without the key is not reported', () async {
      final host = await hostOn(open());
      final reported = <Object>[];
      final listening = host.failures.listen(reported.add);
      addTearDown(listening.cancel);

      final client = HttpClient();
      addTearDown(client.close);
      final request = await client.post(
        '127.0.0.1',
        host.invitation.port,
        '/handover',
      );
      request.write('not sealed');
      final response = await request.close();
      await response.drain<void>();

      expect(response.statusCode, HttpStatus.forbidden);
      expect(reported, isEmpty);
    });
  });

  test('the later edit wins, whichever device made it', () async {
    final a = open();
    final b = open();
    await putItem(
      a,
      id: 'item-1',
      name: 'Haferflocken',
      quantity: 2,
      updatedAt: DateTime.utc(2026, 9, 13, 10),
    );
    await putItem(
      b,
      id: 'item-1',
      name: 'Haferflocken',
      quantity: 9,
      updatedAt: DateTime.utc(2026, 9, 13, 18),
    );

    final host = await hostOn(a);
    await joinLocalHandover(
      db: b,
      deviceId: 'device-b',
      householdId: householdId,
      invitation: host.invitation,
    );

    for (final db in [a, b]) {
      final kept = (await db.watchInventoryItems(householdId).first).single;
      expect(kept.quantity, 9);
    }
  });

  // "Replace" on this road: the host's rows come in under its id, then the
  // move discards the guest's own. A row both households hold under one id
  // -- here a stock row the guest had re-stamped into its own household --
  // takes the host's version, not the guest's newer one that is about to
  // be discarded (#341).
  test('replacing takes the host\'s version of a row both hold', () async {
    final a = open();
    final b = open();
    await putItem(
      a,
      id: 'item-1',
      name: 'Haferflocken',
      quantity: 2,
      updatedAt: DateTime.utc(2026, 9, 13, 10),
    );
    await putItem(
      b,
      id: 'item-1',
      name: 'Haferflocken',
      quantity: 9,
      updatedAt: DateTime.utc(2026, 9, 13, 18),
      household: 'guest-household',
    );

    final host = await hostOn(a);
    await joinLocalHandover(
      db: b,
      deviceId: 'device-b',
      householdId: householdId,
      invitation: host.invitation,
      replacing: true,
    );
    await b.deleteHouseholdData('guest-household');

    final kept = (await b.watchInventoryItems(householdId).first).single;
    expect(kept.quantity, 2);
  });

  // The guest's settings belong to the household "replace" discards. They
  // went to the host all the same, and every one changed later than the
  // host's replaced it in the household the guest was joining (#313).
  test('replacing sends none of the guest\'s settings', () async {
    SharedPreferences.setMockInitialValues({'pegelStation': 'DRESDEN'});
    final key = FolderKey(Uint8List.fromList(List.generate(32, (i) => i)));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final offered = <Map<String, Object?>>[];
    server.listen((request) async {
      if (request.uri.path == '/handover') {
        final read = await HandoverPayload.unseal(
          await utf8.decodeStream(request),
          key,
        );
        offered.add(read.payload!.snapshot.settings);
      } else {
        await request.drain<void>();
      }
      // Nothing to answer with: what was offered is all this looks at.
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
    });

    for (final replacing in [false, true]) {
      await expectLater(
        joinLocalHandover(
          db: open(),
          deviceId: 'device-b',
          householdId: householdId,
          replacing: replacing,
          invitation: LocalHandoverInvitation(
            addresses: ['127.0.0.1'],
            port: server.port,
            householdId: householdId,
            key: key,
          ),
        ),
        throwsA(isA<LocalHandoverException>()),
      );
    }

    expect(offered, hasLength(2));
    expect(offered.first.keys, contains('pegelStation'));
    expect(offered.last, isEmpty);
  });

  // The move forgets the guest's own settings, and the host's must land
  // after that, not be forgotten with them (#313).
  test('replacing moves before the host\'s settings are applied', () async {
    // One process, one preferences store: what the host answers with is
    // read from here before the guest's move empties it.
    SharedPreferences.setMockInitialValues({'pegelStation': 'DRESDEN'});
    final host = await hostOn(open());

    await joinLocalHandover(
      db: open(),
      deviceId: 'device-b',
      householdId: householdId,
      invitation: host.invitation,
      replacing: true,
      whenRowsAreIn: forgetHouseholdSettings,
    );

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('pegelStation'), 'DRESDEN');
  });

  group('what rides along beside the rows', () {
    test('the household setup comes back from the host', () async {
      // Only the host offers it: a guest being set up is the one device
      // with nothing of its own to lose, and it is never the host.
      final host = await hostOn(
        open(),
        offering: const CarriedHousehold(
          profile: HouseholdProfile(
            id: householdId,
            name: 'Zuhause',
            countryCode: 'DE',
            personCount: 4,
            children: 2,
          ),
          settings: {'pegelStation': 'DRESDEN', 'expiryLeadDays': 21},
        ),
      );

      final result = await joinLocalHandover(
        db: open(),
        deviceId: 'device-b',
        householdId: householdId,
        invitation: host.invitation,
      );

      expect(result.household.profile?.name, 'Zuhause');
      expect(result.household.profile?.personCount, 4);
      expect(result.household.profile?.children, 2);
      expect(result.household.settings['pegelStation'], 'DRESDEN');
    });

    test('a photograph crosses the socket with its row', () async {
      final a = open();
      final b = open();
      final theirs = await folder('host');
      final mine = await folder('guest');

      final file = File(p.join(theirs.path, 'a3f2.jpg'));
      await file.writeAsBytes(Uint8List.fromList(List.filled(256, 42)));
      await a.upsertInventoryItem(
        InventoryItemsCompanion.insert(
          clientId: 'item-a',
          householdId: householdId,
          name: 'Haferflocken',
          category: 'Lebensmittel',
          quantity: 2,
          unit: 'kg',
          storageLocation: 'Keller',
          updatedAt: DateTime.utc(2026, 9, 13, 10),
          photoPath: Value(file.path),
        ),
      );

      final host = await hostOn(a);
      final result = await joinLocalHandover(
        db: b,
        deviceId: 'device-b',
        householdId: householdId,
        invitation: host.invitation,
        into: mine,
      );

      // The row arrived, and so did its picture — which is the half that
      // was missing until now, because what the row stores is a path into
      // the *other* machine's folder.
      expect(result.received, 1);
      expect(result.photos, 1);

      final row = (await b.inventoryItemsForSync(householdId)).single;
      expect(p.dirname(row.photoPath!), mine.path);
      expect(await File(row.photoPath!).readAsBytes(), List.filled(256, 42));
    });

    test('a second handover does not carry the same picture twice', () async {
      final a = open();
      final b = open();
      final theirs = await folder('host');
      final mine = await folder('guest');

      final file = File(p.join(theirs.path, 'a3f2.jpg'));
      await file.writeAsBytes(Uint8List.fromList(List.filled(256, 42)));
      await a.upsertInventoryItem(
        InventoryItemsCompanion.insert(
          clientId: 'item-a',
          householdId: householdId,
          name: 'Haferflocken',
          category: 'Lebensmittel',
          quantity: 2,
          unit: 'kg',
          storageLocation: 'Keller',
          updatedAt: DateTime.utc(2026, 9, 13, 10),
          photoPath: Value(file.path),
        ),
      );

      final host = await hostOn(a);
      Future<LocalHandoverResult> run() => joinLocalHandover(
        db: b,
        deviceId: 'device-b',
        householdId: householdId,
        invitation: host.invitation,
        into: mine,
      );

      expect((await run()).photos, 1);
      // The guest now names what it holds, so the host leaves it out.
      expect((await run()).photos, 0);
    });
  });

  group('what the host already holds (#288)', () {
    test('it names its pictures, readable only with the key', () async {
      final a = open();
      final theirs = await folder('host');
      final file = File(p.join(theirs.path, 'a3f2.jpg'));
      await file.writeAsBytes(Uint8List.fromList(List.filled(256, 42)));
      await a.upsertInventoryItem(
        InventoryItemsCompanion.insert(
          clientId: 'item-a',
          householdId: householdId,
          name: 'Haferflocken',
          category: 'Lebensmittel',
          quantity: 2,
          unit: 'kg',
          storageLocation: 'Keller',
          updatedAt: DateTime.utc(2026, 9, 13, 10),
          photoPath: Value(file.path),
        ),
      );
      final host = await hostOn(a);

      final client = HttpClient();
      addTearDown(client.close);
      final request = await client.get(
        '127.0.0.1',
        host.invitation.port,
        '/photos',
      );
      final response = await request.close();
      expect(response.statusCode, HttpStatus.ok);
      expect(response.contentLength, greaterThan(0));
      final body = await utf8.decodeStream(response);

      final plain = await decryptFromFolder(body, host.invitation.key);
      expect(jsonDecode(plain!), {
        'photos': ['a3f2.jpg'],
      });
      expect(await decryptFromFolder(body, FolderKey(Uint8List(32))), isNull);
    });

    test('a host too old to say still gets a handover', () async {
      // An older version answers the question with 404. The guest then
      // sends what it has, as before, instead of giving up.
      final a = open();
      final b = open();
      await putItem(
        b,
        id: 'item-b',
        name: 'Passierte Tomaten',
        quantity: 6,
        updatedAt: DateTime.utc(2026, 9, 13, 11),
      );
      final real = await hostOn(a);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        if (request.uri.path == '/photos') {
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
          return;
        }
        // Everything else to the real host, as a newer one would answer.
        final client = HttpClient();
        final forward = await client.post(
          '127.0.0.1',
          real.invitation.port,
          request.uri.path,
        );
        forward.headers.contentType = ContentType.text;
        await forward.addStream(request);
        final answer = await forward.close();
        request.response.statusCode = answer.statusCode;
        await request.response.addStream(answer);
        await request.response.close();
        client.close();
      });

      final result = await joinLocalHandover(
        db: b,
        deviceId: 'device-b',
        householdId: householdId,
        invitation: LocalHandoverInvitation(
          addresses: const ['127.0.0.1'],
          port: server.port,
          householdId: householdId,
          key: real.invitation.key,
        ),
      );

      expect(result.sent, 1);
      expect(
        (await a.watchInventoryItems(householdId).first).single.name,
        'Passierte Tomaten',
      );
    });
  });

  group('who is allowed in', () {
    test('somebody who did not see the screen is turned away', () async {
      // The whole security model in one test: the key is only on the
      // screen, so being on the same network is not enough.
      final a = open();
      final b = open();
      await putItem(
        a,
        id: 'item-a',
        name: 'Haferflocken',
        quantity: 2,
        updatedAt: DateTime.utc(2026, 9, 13, 10),
      );

      final host = await hostOn(a);
      final guessed = LocalHandoverInvitation(
        addresses: host.invitation.addresses,
        port: host.invitation.port,
        householdId: householdId,
        key: FolderKey.decode(
          // A different 32-byte key, correctly formed.
          base64FolderKeyOfZeroes,
        )!,
      );

      await expectLater(
        joinLocalHandover(
          db: b,
          deviceId: 'device-b',
          householdId: householdId,
          invitation: guessed,
        ),
        throwsA(isA<LocalHandoverException>()),
      );
      expect(await b.watchInventoryItems(householdId).first, isEmpty);
    });

    test('a different household is refused before anything is sent', () async {
      final b = open();
      final invitation = LocalHandoverInvitation(
        addresses: const ['127.0.0.1'],
        port: 1,
        householdId: 'ein-anderer-haushalt',
        key: FolderKey.decode(base64FolderKeyOfZeroes)!,
      );

      await expectLater(
        joinLocalHandover(
          db: b,
          deviceId: 'device-b',
          householdId: householdId,
          invitation: invitation,
        ),
        throwsA(
          isA<LocalHandoverException>().having(
            (error) => error.reason,
            'reason',
            LocalHandoverFailure.otherHousehold,
          ),
        ),
      );
    });

    test('nothing listening is reported as such', () async {
      final b = open();
      final invitation = LocalHandoverInvitation(
        // Port 1 on loopback: nothing is ever there.
        addresses: const ['127.0.0.1'],
        port: 1,
        householdId: householdId,
        key: FolderKey.decode(base64FolderKeyOfZeroes)!,
      );

      await expectLater(
        joinLocalHandover(
          db: b,
          deviceId: 'device-b',
          householdId: householdId,
          invitation: invitation,
          connectTimeout: const Duration(milliseconds: 400),
        ),
        throwsA(
          isA<LocalHandoverException>().having(
            (error) => error.reason,
            'reason',
            LocalHandoverFailure.unreachable,
          ),
        ),
      );
    });
  });

  group('the addresses an invitation names (#352)', () {
    test('link-local ones are offered, after the rest', () {
      expect(
        orderedLocalAddresses([
          InternetAddress('169.254.12.7'),
          InternetAddress('192.168.1.20'),
          InternetAddress('127.0.0.1'),
          InternetAddress('10.0.0.4'),
        ]),
        ['192.168.1.20', '10.0.0.4', '169.254.12.7'],
      );
    });

    test('a cable between two devices is enough', () {
      expect(orderedLocalAddresses([InternetAddress('169.254.3.9')]), [
        '169.254.3.9',
      ]);
    });
  });

  group('the invitation', () {
    test('survives being written out and read back', () {
      final invitation = LocalHandoverInvitation(
        addresses: const ['192.168.10.34', '10.0.0.7'],
        port: 54321,
        householdId: householdId,
        key: FolderKey.decode(base64FolderKeyOfZeroes)!,
      );

      final read = LocalHandoverInvitation.decode(invitation.encode())!;

      expect(read.addresses, ['192.168.10.34', '10.0.0.7']);
      expect(read.port, 54321);
      expect(read.householdId, householdId);
      expect(read.key.encode(), invitation.key.encode());
    });

    test('anything else the camera sees is not one', () {
      expect(LocalHandoverInvitation.decode('4006381333931'), isNull);
      expect(LocalHandoverInvitation.decode('PS1:aabb:0:1:data'), isNull);
      expect(LocalHandoverInvitation.decode('PSL1:::'), isNull);
      expect(LocalHandoverInvitation.decode('PSL1:1.2.3.4:nope:h:k'), isNull);
    });

    test(
      'it carries every address, because only one of them may work',
      () async {
        // A laptop on cable and wireless at once has two, and which one
        // reaches the phone is not knowable from this side.
        final a = open();
        final host = await LocalHandoverHost.start(
          db: a,
          deviceId: 'device-a',
          householdId: householdId,
          addresses: const ['10.0.0.7', '127.0.0.1'],
        );
        addTearDown(host.stop);

        final b = open();
        // The first address goes nowhere; the second is the live one.
        final result = await joinLocalHandover(
          db: b,
          deviceId: 'device-b',
          householdId: householdId,
          invitation: host.invitation,
          connectTimeout: const Duration(milliseconds: 600),
        );

        expect(result.received, 0, reason: 'it got through on the second');
      },
    );
  });
  group('a connection that was made and then did not finish', () {
    test('is not reported as a device that could not be reached', () async {
      // The report this pins: "kein Geraet gefunden, obwohl im gleichen
      // Netz". The socket opened, the exchange ran out of time, the
      // timeout was caught by the same `continue` that steps over a dead
      // address, and the loop ended in "are you both on the same
      // network?" -- pointing a household at the one thing that was
      // demonstrably fine.
      //
      // A server that accepts the connection and then says nothing has
      // exactly that shape, and is far quicker to arrange than twenty
      // megabytes of photographs.
      final silent = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => silent.close(force: true));
      silent.listen((request) {
        // Accepted, read, and deliberately never answered.
      });

      final guest = open();
      await expectLater(
        joinLocalHandover(
          db: guest,
          deviceId: 'device-b',
          householdId: householdId,
          invitation: LocalHandoverInvitation(
            addresses: const ['127.0.0.1'],
            port: silent.port,
            householdId: householdId,
            key: FolderKey(Uint8List(32)),
          ),
          exchangeTimeout: const Duration(milliseconds: 300),
        ),
        throwsA(
          isA<LocalHandoverException>().having(
            (error) => error.reason,
            'reason',
            LocalHandoverFailure.interrupted,
          ),
        ),
      );
    });

    test('while nothing listening at all still is', () async {
      // The other half of the distinction, so that widening the first one
      // has not swallowed the case it was carved out of.
      final guest = open();
      await expectLater(
        joinLocalHandover(
          db: guest,
          deviceId: 'device-b',
          householdId: householdId,
          invitation: LocalHandoverInvitation(
            // Reserved for documentation, so nothing answers here.
            addresses: const ['192.0.2.1'],
            port: 9,
            householdId: householdId,
            key: FolderKey(Uint8List(32)),
          ),
          connectTimeout: const Duration(milliseconds: 300),
        ),
        throwsA(
          isA<LocalHandoverException>().having(
            (error) => error.reason,
            'reason',
            LocalHandoverFailure.unreachable,
          ),
        ),
      );
    });
  });

  group('how long an exchange may take', () {
    test('grows with the body rather than staying at eight seconds', () {
      // The ceiling that caused this. A body of rows is small and gets
      // the floor; a body carrying the photo budget needs minutes, and
      // eight seconds is about what the upload alone costs.
      final rows = exchangeTimeoutFor(200 * 1024);
      final withPhotos = exchangeTimeoutFor(localHandoverMaxRequestBytes);

      expect(rows.inSeconds, greaterThanOrEqualTo(30));
      expect(withPhotos, greaterThan(rows));
      expect(
        withPhotos.inSeconds,
        greaterThan(60),
        reason: 'thirty megabytes cannot cross in under a minute',
      );
    });

    test('and never drops below the far side own work', () {
      // An empty body still has a household to decrypt, rows to apply and
      // pictures to write before it can answer.
      expect(exchangeTimeoutFor(0).inSeconds, greaterThanOrEqualTo(30));
    });
  });
  group('a body carrying the full photo budget', () {
    test('crosses, rather than being refused by its own ceiling', () async {
      // Measured, because reasoning about it is what went wrong. Twenty
      // megabytes of pictures leave this device as a **35.6 MB** body:
      // base64 once to sit in the JSON, and again on the ciphertext. The
      // ceiling was a flat 32 MB with a comment allowing for one of those
      // two passes, so a full budget was rejected by the side meant to
      // receive it -- and because the host answered while the guest was
      // still uploading, the guest never saw the 413. It saw a broken
      // pipe, and reported a handover that started and did not finish.
      final here = await Directory.systemTemp.createTemp('ps-photos-here');
      final there = await Directory.systemTemp.createTemp('ps-photos-there');
      addTearDown(() async {
        await here.delete(recursive: true);
        await there.delete(recursive: true);
      });

      final hostDb = open();
      final guestDb = open();

      // Incompressible on purpose: a photograph is, and a body that
      // squeezed down to nothing would prove nothing about the ceiling.
      final noise = Random(20260922);
      for (var i = 0; i < 40; i++) {
        final file = File(p.join(here.path, 'photo-$i.jpg'));
        await file.writeAsBytes(
          Uint8List.fromList(
            List.generate(512 * 1024, (_) => noise.nextInt(256)),
          ),
        );
        await guestDb.upsertInventoryItem(
          InventoryItemsCompanion.insert(
            clientId: 'item-$i',
            householdId: householdId,
            name: 'Vorrat $i',
            category: 'food',
            quantity: 1,
            unit: 'kg',
            storageLocation: 'Keller',
            updatedAt: DateTime.utc(2026, 9, 22),
            photoPath: Value(file.path),
          ),
        );
      }

      final host = await LocalHandoverHost.start(
        db: hostDb,
        deviceId: 'host',
        householdId: householdId,
        addresses: const ['127.0.0.1'],
      );
      addTearDown(host.stop);

      final result = await joinLocalHandover(
        db: guestDb,
        deviceId: 'guest',
        householdId: householdId,
        invitation: host.invitation,
        into: there,
      );

      expect(result.sent, 40, reason: 'the whole stock went over');
    });

    test('and the ceiling really does allow for base64 twice', () {
      // The arithmetic itself, so it cannot drift from the budget again.
      // Sixteen ninths: four thirds for the pictures inside the JSON, and
      // four thirds again for the sealed body.
      expect(
        localHandoverMaxRequestBytes,
        greaterThan(handoverPhotoBudgetBytes * 16 ~/ 9),
        reason: 'a full budget has to fit, with the rows on top',
      );
    });
  });
}

/// A well-formed key that is not the host's.
const base64FolderKeyOfZeroes = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=';
