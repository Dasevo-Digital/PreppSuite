import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/app_destinations.dart';
import 'package:preppsuite_flutter/features/transfer/application/local_discovery.dart';
import 'package:preppsuite_flutter/features/transfer/presentation/transfer_card.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations_de.dart';

void main() {
  final address = InternetAddress.loopbackIPv4;
  final now = DateTime.utc(2026, 9, 16, 12);

  test('accepts only the anonymous, versioned local presence format', () {
    final found = LocalTransferPresence.decode(
      'PSLD1:0123456789abcdef',
      address: address,
      seenAt: now,
    );

    expect(found, isNotNull);
    expect(found!.sessionId, '0123456789abcdef');
    expect(found.address, address);
    expect(found.seenAt, now);
  });

  test('rejects anything that could be mistaken for an invitation', () {
    for (final raw in [
      'PSLD1:short',
      'PSLD1:0123456789abcdef:extra',
      'PSL1:0123456789abcdef',
      'PSLD1:0123456789abcdef:household',
      'PSLD1:0123456789ABCDEf',
    ]) {
      expect(
        LocalTransferPresence.decode(raw, address: address, seenAt: now),
        isNull,
        reason: raw,
      );
    }
  });

  group('not offered where broadcast cannot work (#462)', () {
    // iOS lets an app broadcast only with the multicast entitlement, which
    // PreppSuite does not have: the search there never found anything.
    test('every platform but iOS searches', () {
      for (final platform in TargetPlatform.values) {
        expect(
          supportsLocalDiscoveryOn(platform),
          platform != TargetPlatform.iOS,
          reason: platform.name,
        );
      }
    });

    test('the search does not list it on iOS', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final ids = appDestinations().map((d) => d.id);
      expect(ids, isNot(contains('transfer-nearby')));
      expect(ids, contains('transfer-send'));
      expect(ids, contains('transfer-receive'));
    });

    test('the search lists it elsewhere', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      expect(appDestinations().map((d) => d.id), contains('transfer-nearby'));
    });

    for (final (platform, shown) in [
      (TargetPlatform.iOS, false),
      (TargetPlatform.android, true),
      (TargetPlatform.macOS, true),
    ]) {
      testWidgets('the transfer card on ${platform.name}', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        final AppLocalizations l10n = AppLocalizationsDe();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: TransferCard(householdId: 'h', l10n: l10n),
              ),
            ),
          ),
        );
        expect(find.text(l10n.transferSend), findsOneWidget);
        expect(find.text(l10n.transferReceive), findsOneWidget);
        expect(
          find.text(l10n.transferNearbyTitle),
          shown ? findsOneWidget : findsNothing,
        );
        debugDefaultTargetPlatformOverride = null;
      });
    }
  });
}
