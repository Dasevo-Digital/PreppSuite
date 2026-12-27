import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:preppsuite_flutter/features/checklists/application/built_in_templates.dart';
import 'package:preppsuite_flutter/features/checklists/application/hazard_response_lists.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

void main() {
  const flood = WarningSteps.flood;
  const storm = WarningSteps.storm;
  const heat = WarningSteps.heat;

  Warning message(
    String title, [
    String? instruction,
    String? code,
    String? messageType,
  ]) => Warning(
    source: 'bbk',
    externalId: 'w',
    countryCode: 'DE',
    severity: 'severe',
    eventType: title,
    headline: title,
    instruction: instruction,
    eventCode: code == null ? null : 'BBK-EVC-$code',
    messageType: messageType,
    effective: DateTime.utc(2026),
    sent: DateTime.utc(2026),
    updatedAt: DateTime.utc(2026),
    notified: false,
  );

  test('every list this points at actually exists', () {
    // A wrong id here is a button that opens nothing, and it would only
    // show itself on the day a warning arrives.
    for (final steps in WarningSteps.values) {
      if (steps == WarningSteps.release) continue;
      expect(
        builtInTemplates.any((t) => t.clientId == steps.templateId),
        isTrue,
        reason: '$steps ist keine mitgelieferte Liste',
      );
    }
    expect(WarningSteps.release.templateId, isNull);
  });

  group('the official code of the event (#526)', () {
    // The BBK's own list, 98 codes, read on 2026-12-27.
    final official = (jsonDecode(
      File('test/fixtures/bbk_event_codes.json').readAsStringSync(),
    ) as Map<String, dynamic>).cast<String, String>();

    WarningSteps? forCode(
      String code, [
      String title = 'Lage in Musterstadt',
    ]) => stepsForWarning(message(title, null, code));

    test('every one is decided about, and once', () {
      expect(official, hasLength(98));
      expect(
        decidedEventCodes.map((code) => 'BBK-EVC-$code').toList()..sort(),
        official.keys.toList()..sort(),
      );
    });

    test('decides where the title says nothing', () {
      // Live on 2026-12-27, the place changed.
      expect(
        forCode('010', 'Feuerwehreinsatz - Musterstadt, Hauptstraße'),
        WarningSteps.release,
      );
      for (final (codes, steps) in [
        (['034', '012', '014', '029', '051', '072'], WarningSteps.release),
        (['020', '046', '097', '052', '098'], WarningSteps.explosion),
        (['063'], WarningSteps.powerCut),
        (['005', '006'], WarningSteps.noEmergencyCall),
        (['038', '065', '082'], flood),
        (['064', '086'], storm),
        (['037'], heat),
      ]) {
        for (final code in codes) {
          expect(forCode(code), steps, reason: official['BBK-EVC-$code']);
        }
      }
    });

    test('and where the title would mislead', () {
      expect(forCode('061', 'Sonnensturm'), isNull);
      expect(stepsForEvent('Sonnensturm'), storm);
      expect(forCode('060', 'Sirenentest nach dem Unwetter'), isNull);
    });

    test('a forest fire leads neither inside nor to "Es brennt"', () {
      expect(forCode('077', 'Waldbrand im Bereich Musterstadt'), isNull);
      expect(forCode('011', 'Hohe Waldbrandgefahr'), isNull);
      expect(
        WarningSteps.values.map((steps) => steps.templateId),
        isNot(contains(fireTemplateId)),
      );
    });

    test('one that names nothing leaves it to the words', () {
      expect(forCode('999', 'Hochwasser an der Musterach'), flood);
      expect(forCode('078', 'Amtliche Warnung'), isNull);
      // And one newer than the list of this app.
      expect(forCode('123', 'Schwere Sturmböen'), storm);
    });

    test('an all-clear offers nothing, whatever it is about', () {
      // Live on 2026-12-27.
      const title = 'Entwarnung: Großbrand (Stufe 1) - Stadt Osnabrück';
      expect(stepsForWarning(message(title, null, '034', 'Cancel')), isNull);
      for (final code in official.keys) {
        expect(
          stepsForWarning(
            message('Hochwasser', null, code.split('-').last, 'Cancel'),
          ),
          isNull,
          reason: official[code],
        );
      }
      // By the title alone, for a source that does not say so otherwise.
      expect(stepsForWarning(message(title, null, '034', 'Update')), isNull);
      expect(stepsForWarning(message('Entwarnung Hochwasser')), isNull);
      expect(stepsForWarning(message('Hochwasser: keine Entwarnung')), flood);
    });

    test('drinking water still leads to boiling only where it is ordered', () {
      const title = 'Trinkwasserverunreinigung - Musterstadt';
      expect(forCode('069', title), isNull);
      expect(
        forCode('069', 'Trinkwasser nach Hochwasser verunreinigt'),
        isNull,
      );
      expect(
        stepsForWarning(message(title, 'Bitte Wasser abkochen.', '069')),
        WarningSteps.boilWater,
      );
      expect(
        stepsForWarning(message('Hochwasser', 'Wasser abkochen.', '038')),
        flood,
      );
    });
  });

  test('the wording the services actually use', () {
    // The DWD says all of these for one family of weather.
    for (final event in [
      'Sturmböen',
      'Schwere Sturmböen',
      'Orkanartige Böen',
      'Orkanböen',
      'Gewitter mit Starkregen und Hagel',
      'Schweres Gewitter',
    ]) {
      expect(stepsForEvent(event), isNotNull, reason: event);
    }

    expect(stepsForEvent('Hochwasser'), flood);
    expect(stepsForEvent('Überschwemmung'), flood);
    expect(stepsForEvent('Ergiebiger Dauerregen'), flood);
    expect(stepsForEvent('Hitzewarnung'), heat);
    expect(stepsForEvent('Extreme Hitze'), heat);
    // Begins with "Sturm" and is still a flood: what comes in is water.
    expect(stepsForEvent('Sturmflut'), flood);
  });

  test('umlauts survive the folding', () {
    // The keywords are stored folded. Spelled the German way they would
    // match nothing, and nothing is exactly what a missing suggestion
    // looks like.
    expect(stepsForEvent('Böen'), storm);
    expect(stepsForEvent('Dürre'), heat);
    expect(stepsForEvent('ÜBERSCHWEMMUNG'), flood);
  });

  test('says nothing rather than something that does not fit', () {
    // An offer that does not fit is worse than none on a screen somebody
    // is reading in a hurry.
    for (final event in [
      'Glatteis',
      'Frost',
      'Nebel',
      'Stromausfall',
      'Gefahrstoffaustritt',
      '',
    ]) {
      expect(stepsForEvent(event), isNull, reason: event);
    }
  });

  group('a boil water notice (#485)', () {
    test('leads to its list, and only to that', () {
      expect(
        builtInTemplates.any((t) => t.clientId == boilWaterTemplateId),
        isTrue,
      );
      for (final notice in [
        message('Abkochgebot Ortsteil Nord'),
        message('Trinkwasserverunreinigung', 'Bitte Wasser abkochen.'),
        message('Trinkwasser nach Hochwasser verunreinigt', 'Wasser abkochen!'),
        message('Rohrbruch: Abkochgebot', 'Bitte Wasser abkochen.'),
        message('Rohrbruch', 'Bitte Leitungswasser abkochen.'),
      ]) {
        expect(
          stepsForWarning(notice),
          WarningSteps.boilWater,
          reason: notice.headline,
        );
      }
    });

    test('a general drinking water warning leads nowhere', () {
      for (final notice in [
        message('Vogelsbergkreis meldet: Warnung Trinkwasserunfall'),
        message('Rohrbruch in der Hauptstraße'),
        message('Rohrbruch: Abkochgebot', 'Leitungswasser nicht verwenden.'),
        message('Trinkwasser verunreinigt', 'Leitungswasser nicht verwenden.'),
        message('Abkochgebot', 'Chemikalie im Netz: Wasser nicht verwenden.'),
      ]) {
        expect(
          stepsForWarning(notice),
          isNull,
          reason: notice.headline,
        );
      }
    });

    test('a flood warning that asks for boiling is still about the flood', () {
      expect(
        stepsForWarning(message('Hochwasser', 'Wasser abkochen.')),
        flood,
      );
      expect(stepsForWarning(message('Orkanböen')), storm);
    });
  });
}
