import 'dart:async';
import 'dart:convert';

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../../core/bounded_input.dart';

import '../../../local_db/database.dart';
import '../../sharing/application/carried_settings.dart';
import '../../sharing/application/folder_crypto.dart';
import '../../sharing/application/snapshot_exchange.dart';
import '../../sharing/application/settings_sync_store.dart';
import '../../inventory/application/inventory_numbers.dart';
import 'handover_payload.dart';
import 'handover_photos.dart';

/// Two devices on the same network, swapping households directly.
///
/// The QR chain works with nothing at all and is slow; this is the other
/// end of the same idea. Both devices are already in the room, so one
/// opens a socket and the other connects to it, and the whole household
/// crosses in one request instead of sixteen pictures. No folder, no
/// cloud, no account — the packets never leave the local network.
///
/// **The QR code is the door key, not the road.** The host shows one
/// small code holding its address and a freshly made key; the guest films
/// it and connects. That is what makes this safe without any pairing
/// ceremony: whoever can see the screen can join, and nobody else. There
/// is no discovery to spoof, no name to guess, no default password.
///
/// The body is encrypted under that key even though it never leaves the
/// local network, because "local network" on a phone often means a café,
/// a hotel or a campsite. The key lives for one handover.
///
/// It goes **both** ways in the one request: the guest posts what it has,
/// the host merges it and answers with what *it* has. So the two devices
/// come out of it agreeing, rather than one having been copied onto the
/// other.

/// The marker an invitation starts with, so the receiving screen can tell
/// it from a QR chain frame or the barcode on a tin.
const localHandoverPrefix = 'PSL1';

/// How large a handover body may be.
///
/// **Derived from the photo budget rather than picked**, because picking
/// it is what went wrong. It was set to a flat 32 MB with a comment
/// saying base64 "adds a third" — but base64 runs **twice** on the way
/// out, and nobody did the second multiplication:
///
///   1. every picture's bytes become base64 to sit in the JSON — ×4/3;
///   2. the whole thing is encrypted and the ciphertext comes back as
///      base64 as well — ×4/3 again.
///
/// Sixteen ninths, not four thirds. A full budget of twenty megabytes of
/// photographs therefore arrives as **35.6 MB** against a 32 MB ceiling,
/// the host answers 413 while the guest is still uploading, the
/// connection breaks mid-write, and the guest reports a handover that
/// started and did not finish. Measured, not reasoned about: see
/// `local_handover_test.dart`.
///
/// The slack on top is for the rows, which travel in the same body and
/// are small beside the pictures but not nothing.
const localHandoverMaxRequestBytes =
    handoverPhotoBudgetBytes * 16 ~/ 9 + _rowsHeadroom;

/// Room for the household's rows beside the pictures, after the same two
/// base64 passes.
const _rowsHeadroom = 8 * 1024 * 1024;

/// What the host shows and the guest films.
class LocalHandoverInvitation {
  const LocalHandoverInvitation({
    required this.addresses,
    required this.port,
    required this.householdId,
    required this.key,
  });

  /// Every address this device can be reached on.
  ///
  /// All of them, not the "best" one: a laptop on cable and wireless at
  /// once has two, a phone sharing its connection has a different one
  /// again, and which of them the other device can actually reach is not
  /// something this side can know. The guest tries them in turn.
  final List<String> addresses;

  final int port;
  final String householdId;
  final FolderKey key;

  String encode() =>
      '$localHandoverPrefix:${addresses.join(',')}:$port:$householdId:'
      '${key.encode()}';

  static LocalHandoverInvitation? decode(String raw) {
    final parts = raw.split(':');
    if (parts.length != 5 || parts[0] != localHandoverPrefix) return null;

    final port = int.tryParse(parts[2]);
    final key = FolderKey.decode(parts[4]);
    if (port == null || key == null) return null;

    final addresses = parts[1].split(',').where((a) => a.isNotEmpty).toList();
    if (addresses.isEmpty) return null;

    return LocalHandoverInvitation(
      addresses: addresses,
      port: port,
      householdId: parts[3],
      key: key,
    );
  }
}

/// What came of a handover, from either side.
///
/// [household] is the far side's own setup, and is deliberately **not**
/// applied here: this layer does not know whether this device is being set
/// up or has been in use for a year, and that is the whole difference
/// between a convenience and a device losing its own configuration. The
/// screen decides — see `QrReceiveScreen`.
typedef LocalHandoverResult = ({
  int received,
  int sent,
  int photos,
  CarriedHousehold household,
});

class LocalHandoverException implements Exception {
  const LocalHandoverException(this.reason);

  final LocalHandoverFailure reason;

  @override
  String toString() => 'LocalHandoverException: $reason';
}

enum LocalHandoverFailure {
  /// Nothing answered on any of the addresses.
  unreachable,

  /// The other device is a different household.
  otherHousehold,

  /// The body did not decrypt, or was not a snapshot.
  unreadable,

  /// Refused before decoding or authentication.
  tooLarge,

  /// The other device took the request and could not finish it on its
  /// side (#352): a row of its own that cannot travel, or its database
  /// failing. It says why on its own screen; here there is nothing to
  /// correct, and neither the network nor the pictures are to blame.
  hostFailed,

  /// The other device answered and the exchange then did not finish.
  ///
  /// Kept apart from [unreachable] because the two send somebody to look
  /// in completely different places. "Not reachable" asks whether both
  /// are on the same network; this one means they are, the socket was
  /// open, and something after that went wrong — so the answer is to try
  /// again, not to go and check the wifi.
  interrupted,
}

/// The side that waits.
class LocalHandoverHost {
  LocalHandoverHost._(
    this._server,
    this.invitation,
    this._maxRequestBytes,
    this._requestIdleTimeout,
    this._requestBodyTimeout,
  );

  final HttpServer _server;
  final LocalHandoverInvitation invitation;
  final int _maxRequestBytes;
  final Duration _requestIdleTimeout;
  final Duration _requestBodyTimeout;
  final _active = <Future<void>>{};
  bool _stopping = false;
  static const _maxConcurrentRequests = 2;
  static const _drainSlackBytes = 64 * 1024;

  final _done = StreamController<LocalHandoverResult>.broadcast();
  final _failed = StreamController<Object>.broadcast();

  /// Fires once for each guest that completes a handover.
  Stream<LocalHandoverResult> get handovers => _done.stream;

  /// Fires with the cause when a guest that held the key could not be
  /// served (#352).
  ///
  /// The host used to answer 500 and show nothing: the guest read "the
  /// pictures do not fit together", the host kept waiting, and every
  /// attempt ended the same way. The cause is here, on the device where
  /// it can be corrected. Requests without the key are not reported --
  /// anybody on the network could fill the screen with them.
  Stream<Object> get failures => _failed.stream;

  /// Opens a socket and starts listening.
  ///
  /// Port zero: the operating system picks a free one and it goes in the
  /// invitation. A fixed port would be one more thing to collide with
  /// something else on the machine, for no gain — nobody types this.
  /// [offering] is how this device is set up, for a guest that is being
  /// set up from it. Handed in rather than read here on purpose: this file
  /// is the protocol and knows about a database and a socket, and reaching
  /// into the platform's preferences from inside it would make every test
  /// of the wire need a plugin binding. The screen knows where settings
  /// live; this does not have to.
  static Future<LocalHandoverHost> start({
    required AppDatabase db,
    required String deviceId,
    required String householdId,
    CarriedHousehold offering = const CarriedHousehold(),
    List<String>? addresses,
    int maxRequestBytes = localHandoverMaxRequestBytes,
    Duration requestIdleTimeout = const Duration(seconds: 10),
    Duration? requestBodyTimeout,
  }) async {
    if (maxRequestBytes < 1) {
      throw ArgumentError.value(maxRequestBytes, 'maxRequestBytes');
    }
    final found = addresses ?? await localAddresses();
    if (found.isEmpty) {
      throw const LocalHandoverException(LocalHandoverFailure.unreachable);
    }

    final server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    final host = LocalHandoverHost._(
      server,
      LocalHandoverInvitation(
        addresses: found,
        port: server.port,
        householdId: householdId,
        key: FolderKey(_freshKey()),
      ),
      maxRequestBytes,
      requestIdleTimeout,
      requestBodyTimeout ?? exchangeTimeoutFor(maxRequestBytes),
    );

    unawaited(
      host._serve(
        db: db,
        deviceId: deviceId,
        householdId: householdId,
        offering: offering,
      ),
    );
    return host;
  }

  Future<void> _serve({
    required AppDatabase db,
    required String deviceId,
    required String householdId,
    required CarriedHousehold offering,
  }) async {
    await for (final request in _server) {
      if (_active.length >= _maxConcurrentRequests) {
        await _finishError(request, HttpStatus.serviceUnavailable);
        continue;
      }
      late final Future<void> work;
      work = _handle(
        request,
        db: db,
        deviceId: deviceId,
        householdId: householdId,
        offering: offering,
      ).whenComplete(() => _active.remove(work));
      _active.add(work);
    }
  }

  Future<void> _handle(
    HttpRequest request, {
    required AppDatabase db,
    required String deviceId,
    required String householdId,
    required CarriedHousehold offering,
  }) async {
    var authenticated = false;
    try {
      if (request.method == 'GET' && request.uri.path == '/photos') {
        await _answerPhotoNames(request, db: db, householdId: householdId);
        return;
      }
      if (request.method != 'POST' || request.uri.path != '/handover') {
        await _finishError(request, HttpStatus.notFound);
        return;
      }

      final raw = await _readRequest(request);
      final read = await HandoverPayload.unseal(raw, invitation.key);
      if (!read.opened) {
        // Wrong key: somebody on the network who did not see the
        // screen. Nothing to explain to them.
        await _finishError(request, HttpStatus.forbidden);
        return;
      }

      authenticated = true;

      final incoming = read.payload;
      if (incoming == null || incoming.snapshot.householdId != householdId) {
        await _finishError(request, HttpStatus.conflict);
        return;
      }

      // Answer with ours, so both sides end up agreeing rather than one
      // being copied onto the other.
      //
      // Read **before** the guest's rows are applied (#352). Read after,
      // a row of this household holding a number that cannot travel
      // failed the answer once the guest's rows were already in: half a
      // handover, a 500, and the same again on every attempt. Now such a
      // row turns the guest away before anything is taken, and this
      // screen names it. The guest has its own rows already, so leaving
      // them out of the answer changes nothing for it.
      final HandoverPayload answer;
      final int sent;
      try {
        final ours = await readHouseholdSnapshot(
          db,
          deviceId: deviceId,
          householdId: householdId,
          settings: await readSyncedSettings(),
        );
        sent = ours.rowCount;
        answer = HandoverPayload(
          snapshot: ours,
          household: offering,
          // Only what the other side said it was missing.
          photos: await readHouseholdPhotos(
            db,
            householdId: householdId,
            skip: incoming.knownPhotos,
          ),
        );
      } on InvalidInventoryNumbers catch (error) {
        _report(error);
        await _finishError(request, HttpStatus.unprocessableEntity);
        return;
      }
      // With its length, so the guest can give a large answer the time
      // its size needs rather than the time its own request needed (#288).
      final body = utf8.encode(await answer.seal(invitation.key));

      final received = await applyHouseholdSnapshot(db, incoming.snapshot);
      await applySyncedSettings(incoming.snapshot.settings);
      // After the rows and not before: a picture belongs to a row, and
      // on a device being set up that row arrived a moment ago.
      final tookPhotos = await applyHouseholdPhotos(
        db,
        householdId: householdId,
        photos: incoming.photos,
      );

      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.text
        ..contentLength = body.length
        ..add(body);
      await request.response.close();

      if (!_stopping) {
        _done.add((
          received: received,
          sent: sent,
          photos: tookPhotos,
          household: const CarriedHousehold(),
        ));
      }
    } on _HandoverTooLarge {
      await _finishError(request, HttpStatus.requestEntityTooLarge);
    } on Object catch (error) {
      // One bad request must not take the socket down: the person is
      // still standing there with the other device.
      if (authenticated) _report(error);
      await _finishError(request, HttpStatus.internalServerError);
    }
  }

  void _report(Object error) {
    if (!_stopping && !_failed.isClosed) _failed.add(error);
  }

  /// The names of the pictures this device holds, sealed like everything
  /// else on this socket (#288).
  ///
  /// Asked by the guest before it sends its own. It cannot otherwise know
  /// what is here, so it offered its first twenty megabytes every time,
  /// and whatever lay beyond them never arrived however often the two
  /// met. Readable only with the key on the screen; to anybody else on
  /// the network it is a blob the size of a list of file names.
  Future<void> _answerPhotoNames(
    HttpRequest request, {
    required AppDatabase db,
    required String householdId,
  }) async {
    final names = (await localPhotoNames(db, householdId: householdId)).toList()
      ..sort();
    final body = utf8.encode(
      await encryptForFolder(jsonEncode({'photos': names}), invitation.key),
    );
    request.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType.text
      ..contentLength = body.length
      ..add(body);
    await request.response.close();
  }

  /// Allows a small bounded drain for a size error, so an ordinary guest
  /// can receive 413. Neither oversized nor trickling unauthenticated
  /// bodies may occupy a slot indefinitely.
  Future<String> _readRequest(HttpRequest request) async {
    if (request.contentLength > _maxRequestBytes + _drainSlackBytes) {
      throw const _HandoverTooLarge();
    }
    final bytes = BytesBuilder(copy: false);
    var tooLarge = request.contentLength > _maxRequestBytes;
    var seen = 0;
    var expired = false;
    final deadline = Timer(_requestBodyTimeout, () {
      expired = true;
      unawaited(_finishError(request, HttpStatus.requestTimeout));
    });
    try {
      await for (final chunk in request.timeout(
        _requestIdleTimeout,
        onTimeout: (sink) {
          unawaited(_finishError(request, HttpStatus.requestTimeout));
          sink.addError(TimeoutException('Request body stalled'));
        },
      )) {
        seen += chunk.length;
        if (seen > _maxRequestBytes + _drainSlackBytes) {
          throw const _HandoverTooLarge();
        }
        if (!tooLarge && seen > _maxRequestBytes) {
          tooLarge = true;
          bytes.clear();
        }
        if (!tooLarge) bytes.add(chunk);
      }
      if (expired) throw TimeoutException('Request body deadline');
      if (tooLarge) throw const _HandoverTooLarge();
      return utf8.decode(bytes.takeBytes());
    } finally {
      deadline.cancel();
    }
  }

  Future<void> _finishError(HttpRequest request, int status) async {
    try {
      request.response.statusCode = status;
      request.response.contentLength = 0;
      request.response.persistentConnection = false;
      final socket = await request.response.detachSocket();
      try {
        await socket.flush().timeout(const Duration(seconds: 1));
      } finally {
        socket.destroy();
      }
    } on Object {
      // Already detached, stopped, or disconnected.
    }
  }

  Future<void> stop() async {
    _stopping = true;
    await _server.close(force: true);
    await Future.wait(_active.toList());
    await _done.close();
    await _failed.close();
  }
}

class _HandoverTooLarge implements Exception {
  const _HandoverTooLarge();
}

/// The side that connects, having filmed the invitation.
Future<LocalHandoverResult> joinLocalHandover({
  required AppDatabase db,
  required String deviceId,
  required String householdId,
  required LocalHandoverInvitation invitation,

  /// How long one address gets to answer at all.
  ///
  /// Short on purpose: this is the figure that decides "nothing here",
  /// and a device that is not listening says so at once. It is **not**
  /// how long the exchange may take — see [exchangeTimeoutFor], which is
  /// the distinction this used to lack.
  Duration connectTimeout = const Duration(seconds: 8),

  /// How long the exchange itself may take. Worked out from the body
  /// when left out.
  Duration? exchangeTimeout,
  int maxResponseBytes = localHandoverMaxRequestBytes,

  /// Where arriving pictures are written. The app's own photo folder when
  /// left out; a test hands in a temporary one so that exercising a real
  /// socket needs no platform directory plugin.
  Directory? into,

  /// The answer "replace": this device's rows are discarded once this is
  /// over, so the host's version of a row both households hold is taken
  /// as it is (#341); see [applyHouseholdSnapshot]. This device's
  /// settings do not go across then either (#313): they belong to the
  /// household being discarded, and the host's would have lost to every
  /// one of them that was changed later.
  bool replacing = false,

  /// Runs once the host's rows are in and before its settings and
  /// pictures are applied: where "replace" moves into the household
  /// (#313). The move forgets this device's own settings, and the host's
  /// have to land after that, not be forgotten with them.
  Future<void> Function()? whenRowsAreIn,
}) async {
  if (invitation.householdId != householdId) {
    throw const LocalHandoverException(LocalHandoverFailure.otherHousehold);
  }

  final client = HttpClient()..connectionTimeout = connectTimeout;
  try {
    // First what the host already has, so the pictures sent are the ones
    // it lacks (#288). No address taking a connection at all is the same
    // "nothing there" the exchange below would end in, only sooner.
    final asked = await _hostPhotoNames(client, invitation, connectTimeout);
    if (asked == null) {
      throw const LocalHandoverException(LocalHandoverFailure.unreachable);
    }

    final ours = await readHouseholdSnapshot(
      db,
      deviceId: deviceId,
      householdId: householdId,
      settings: replacing ? const {} : await readSyncedSettings(),
    );
    final mine = await localPhotoNames(db, householdId: householdId);
    final offer = HandoverPayload(
      snapshot: ours,
      // No settings going this way. Only a device being set up applies
      // what it is handed, and that is never the host — so sending the
      // guest's own would put its configuration on the wire for nothing.
      // The pictures the host said it lacks; all of them for a host too
      // old to say, which then keeps what is new.
      photos: await readHouseholdPhotos(
        db,
        householdId: householdId,
        skip: asked.names,
      ),
      // What it already holds, so the answer leaves those out.
      knownPhotos: mine,
    );
    final body = await offer.seal(invitation.key);

    final exchange = exchangeTimeout ?? exchangeTimeoutFor(body.length);

    /// Whether any address answered at all. What separates "nothing
    /// there" from "something there that did not finish", which are two
    /// different things to go and do.
    var connected = false;

    // The address that answered the question first, then the rest.
    final addresses = [
      asked.address,
      for (final address in invitation.addresses)
        if (address != asked.address) address,
    ];
    for (final address in addresses) {
      final HttpClientRequest request;
      try {
        request = await client
            .post(address, invitation.port, '/handover')
            .timeout(connectTimeout);
      } on Object {
        // This address did not answer. A machine can have several and
        // only one of them reaches the other device, so the next one
        // gets a turn.
        continue;
      }

      // Past here the address answered, so "not reachable" is already
      // ruled out however this ends — a device that plainly was there
      // must never be reported as absent.
      //
      // The remaining addresses still get their turn, though: a machine
      // can have a VPN or a second interface that accepts a connection
      // and leads nowhere useful, and giving up on the first one to
      // answer would strand a handover the second address would have
      // completed.
      connected = true;
      final String answer;
      try {
        request.headers.contentType = ContentType.text;
        request.write(body);
        final response = await request.close().timeout(exchange);

        if (response.statusCode == HttpStatus.conflict) {
          throw const LocalHandoverException(
            LocalHandoverFailure.otherHousehold,
          );
        }
        if (response.statusCode == HttpStatus.serviceUnavailable ||
            response.statusCode == HttpStatus.requestTimeout) {
          // A busy or timed-out host says nothing about the payload's
          // readability. Try another address, then offer a retry.
          continue;
        }
        // Each said what it is (#352). The host refusing the size went
        // to "unreadable", and the host failing on its own side read as
        // "the pictures do not fit together" for a handover that had no
        // pictures, while the host showed nothing at all.
        if (response.statusCode == HttpStatus.requestEntityTooLarge) {
          throw const LocalHandoverException(LocalHandoverFailure.tooLarge);
        }
        if (response.statusCode == HttpStatus.unprocessableEntity ||
            response.statusCode == HttpStatus.internalServerError) {
          throw const LocalHandoverException(LocalHandoverFailure.hostFailed);
        }
        if (response.statusCode != HttpStatus.ok) {
          throw const LocalHandoverException(LocalHandoverFailure.unreadable);
        }
        final maxBytes = min(maxResponseBytes, localHandoverMaxRequestBytes);
        answer = utf8.decode(
          await readBoundedBytes(
            response,
            maxBytes: maxBytes,
            declaredLength: response.contentLength,
            // The answer's own size decides how long it may take, not the
            // request's (#288). A device being set up asks with a few
            // kilobytes and was given half a minute to receive up to the
            // host's whole photo budget; on a weak network that ended as
            // "interrupted". The host states the length; an older one
            // does not, and gets the time the largest answer would need.
            timeout:
                exchangeTimeout ??
                exchangeTimeoutFor(
                  response.contentLength >= 0
                      ? response.contentLength
                      : maxBytes,
                ),
            onAbort: () => client.close(force: true),
          ),
        );
      } on InputTooLarge {
        throw const LocalHandoverException(LocalHandoverFailure.tooLarge);
      } on LocalHandoverException {
        rethrow;
      } on Object {
        continue;
      }

      final theirs = (await HandoverPayload.unseal(
        answer,
        invitation.key,
      )).payload;
      if (theirs == null || theirs.snapshot.householdId != householdId) {
        throw const LocalHandoverException(LocalHandoverFailure.unreadable);
      }

      final received = await applyHouseholdSnapshot(
        db,
        theirs.snapshot,
        replacing: replacing,
      );
      await whenRowsAreIn?.call();
      await applySyncedSettings(theirs.snapshot.settings);
      return (
        received: received,
        sent: ours.rowCount,
        photos: await applyHouseholdPhotos(
          db,
          householdId: householdId,
          photos: theirs.photos,
          into: into,
        ),
        household: theirs.household,
      );
    }

    throw LocalHandoverException(
      connected
          ? LocalHandoverFailure.interrupted
          : LocalHandoverFailure.unreachable,
    );
  } finally {
    client.close(force: true);
  }
}

/// The most a list of picture names may weigh on the way back. Several
/// thousand names, far past what [handoverPhotoBudgetBytes] could carry.
const _photoNamesLimit = 1024 * 1024;

/// Asks the host which pictures it already holds (#288).
///
/// The first address that takes a connection, with what it said: the
/// names, or none at all from a host that does not know the question --
/// an older version answers 404 -- or whose answer would not open. Null
/// when no address took a connection.
Future<({String address, PhotoRequest names})?> _hostPhotoNames(
  HttpClient client,
  LocalHandoverInvitation invitation,
  Duration timeout,
) async {
  for (final address in invitation.addresses) {
    final HttpClientRequest request;
    try {
      request = await client
          .get(address, invitation.port, '/photos')
          .timeout(timeout);
    } on Object {
      continue;
    }
    // Past here the address took the connection, so it is there, whatever
    // it then makes of the question.
    try {
      final response = await request.close().timeout(timeout);
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>().timeout(timeout);
        return (address: address, names: const <String>{});
      }
      final raw = utf8.decode(
        await readBoundedBytes(
          response,
          maxBytes: _photoNamesLimit,
          declaredLength: response.contentLength,
          // A list of names is a few kilobytes; a host that takes longer
          // than a connection may is not going to make it up later, and
          // the exchange goes ahead without the list.
          timeout: timeout,
        ),
      );
      final plain = await decryptFromFolder(raw, invitation.key);
      final json = plain == null ? null : jsonDecode(plain);
      final names = json is Map ? json['photos'] : null;
      return (
        address: address,
        names: <String>{
          if (names is List)
            for (final name in names)
              if (name is String) name,
        },
      );
    } on Object {
      return (address: address, names: const <String>{});
    }
  }
  return null;
}

/// How long an exchange of [bodyBytes] is allowed to take.
///
/// The handover is one request carrying everything, and since the
/// photographs began travelling that is up to
/// [localHandoverMaxRequestBytes] — some thirty megabytes once base64 and
/// the encryption have had their share. It used to get the same eight
/// seconds as the connection, which is roughly the time the upload alone
/// needs on a good day; the exchange therefore timed out, the timeout was
/// read as "this address did not answer", and a household standing next
/// to its own router was told to check the network.
///
/// A floor for the far side's own work — decrypting, writing pictures to
/// disk, reading its own household back — plus an allowance at a
/// deliberately pessimistic half a megabyte a second. Generous rather
/// than tight: the cost of waiting too long is a person watching a
/// spinner they can cancel, and the cost of waiting too little is a
/// handover that fails while blaming the wrong thing.
Duration exchangeTimeoutFor(int bodyBytes) =>
    const Duration(seconds: 30) +
    Duration(milliseconds: (bodyBytes / 500).round());

/// Every address this device can be reached on from the same network.
///
/// Loopback is left out: a guest cannot reach it, and offering an address
/// that cannot work turns a handover that would have succeeded on the
/// second address into one that looks broken.
///
/// Link-local addresses are offered, last (#352). They were left out, and
/// they are all two devices have on a cable between them or behind a
/// router that hands out no addresses. Last, because the guest tries the
/// addresses in turn, and one that leads nowhere costs it a connection
/// timeout before the next.
Future<List<String>> localAddresses() async {
  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
      includeLinkLocal: true,
    );
    return orderedLocalAddresses([
      for (final interface in interfaces) ...interface.addresses,
    ]);
  } on Object {
    return const [];
  }
}

/// [addresses] as an invitation names them: loopback dropped, link-local
/// ones after the rest, the order otherwise kept (#352).
@visibleForTesting
List<String> orderedLocalAddresses(Iterable<InternetAddress> addresses) {
  final usable = [
    for (final address in addresses)
      if (!address.isLoopback) address,
  ];
  return [
    for (final address in usable)
      if (!address.isLinkLocal) address.address,
    for (final address in usable)
      if (address.isLinkLocal) address.address,
  ];
}

/// A key for this one handover, from the platform's own randomness.
Uint8List _freshKey() {
  final random = Random.secure();
  return Uint8List.fromList([
    for (var index = 0; index < 32; index++) random.nextInt(256),
  ]);
}
