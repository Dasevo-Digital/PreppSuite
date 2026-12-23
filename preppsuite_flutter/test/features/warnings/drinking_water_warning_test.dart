import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/warnings/application/drinking_water_warning.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

void main() {
  final now = DateTime.utc(2026, 9, 19);

  Warning warning({
    String eventType = 'Warnung',
    String headline = '',
    String? description,
    String? instruction,
    String? messageType,
  }) => Warning(
    description: description,
    instruction: instruction,
    messageType: messageType,
    source: 'bbk',
    externalId: 'w',
    countryCode: 'DE',
    severity: 'severe',
    eventType: eventType,
    headline: headline,
    effective: now,
    sent: now,
    updatedAt: now,
    notified: false,
  );

  test('the wording the live feed actually uses is recognised', () {
    // The one confirmed against the real BBK feed, quoted in
    // `warning_ingest.dart`.
    expect(
      isDrinkingWaterWarning(
        warning(headline: 'Vogelsbergkreis meldet: Warnung Trinkwasserunfall'),
      ),
      isTrue,
    );
    expect(
      isDrinkingWaterWarning(warning(eventType: 'Abkochgebot')),
      isTrue,
    );
    expect(
      isDrinkingWaterWarning(
        headlineOf('Ausfall der Wasserversorgung im Ortsteil Nord'),
      ),
      isTrue,
    );
  });

  test('an English feed is recognised too', () {
    expect(
      isDrinkingWaterWarning(warning(headline: 'Boil water notice issued')),
      isTrue,
    );
    expect(
      isDrinkingWaterWarning(warning(eventType: 'Drinking water quality')),
      isTrue,
    );
  });

  test('an unrelated warning is not', () {
    expect(isDrinkingWaterWarning(warning(headline: 'Orkanböen')), isFalse);
    expect(
      isDrinkingWaterWarning(
        warning(eventType: 'Hochwasser', headline: 'Pegel'),
      ),
      isFalse,
    );
  });

  group('a boil water notice (#485)', () {
    /// As the BBK feed fills it: the title is event and headline at once.
    Warning message(String title, [String? description, String? instruction]) =>
        warning(
          eventType: title,
          headline: title,
          description: description,
          instruction: instruction,
        );

    test('is one where the title or the message asks for boiling', () {
      for (final notice in [
        message('Abkochgebot für das Trinkwasser in Musterdorf'),
        message('Landkreis meldet: Warnung Abkochgebot Trinkwasser'),
        message('Trinkwasser: Abkochanordnung'),
        message('Boil water notice issued'),
        // Real titles, which do not say it (MoWaS, 31.07., 09.10. and
        // 18.11.2026); the message under them does. The sentences are the
        // ones of the Umweltbundesamt's template for such a notice.
        message(
          'Trinkwasserverunreinigung',
          'Das Trinkwasser weist bakterielle Verunreinigungen auf.',
          'Trinken Sie Leitungswasser nur abgekocht. Sie können das '
              'Leitungswasser für die Toilettenspülung und andere Zwecke ohne '
              'Einschränkungen nutzen.',
        ),
        message(
          'Wichtiger Hinweis zur Trinkwassernutzung',
          null,
          'Informieren Sie Ihre Nachbarn.\nKochen Sie das Leitungswasser vor '
              'dem Trinken ab.',
        ),
        message(
          'Trinkwasserverschmutzung Großraum Roding',
          'Das Wasser ist abzukochen, bis das Gebot aufgehoben wird. Bitte '
              'kochen Sie es weiter ab.',
        ),
        message(
          'Trinkwasser verunreinigt',
          'Verwenden Sie kein unabgekochtes Leitungswasser.',
        ),
        message(
          'Drinking water',
          'Do not drink the water without boiling it first.',
        ),
      ]) {
        expect(
          isBoilWaterNotice(notice),
          isTrue,
          reason: '${notice.headline}: ${notice.description}',
        );
      }
    });

    test('is not a general warning about the drinking water', () {
      for (final notice in [
        // The two real ones: the feed's own title, and what was on it on
        // 23.12.2026, with the sentences that matter.
        message('Vogelsbergkreis meldet: Warnung Trinkwasserunfall'),
        message(
          'Trinkwasserverunreinigung - Aktualisierung - Gemeinde Reute und '
              'Ortsteil Schupfholz der Gemeinde Vörstetten',
          'Das gechlorte Trinkwasser ist nicht für die Verwendung bei '
              'Heimdialyse und in Aquarien geeignet, kann aber sonst ohne '
              'Einschränkungen genutzt werden.',
          '- Verwenden Sie das Leitungswasser nicht für Aquarien.',
        ),
        message(
          '1. AKTUALISIERUNG: Bakteriologische Beeinträchtigung des '
              'Trinkwassers - Chlorung - Biringen, Fürweiler, Gerlfangen und '
              'Oberesch',
          null,
          'Die Babynahrung sollte bis zum Ende der Schutzchlorung mit '
              'abgepacktem Wasser zubereitet werden.',
        ),
        message('Ausfall der Wasserversorgung im Ortsteil Nord'),
        message('Rohrbruch', 'In der Hauptstraße gibt es kein Wasser.'),
        message('Explosion eines Boilers', 'Water damage in the cellar.'),
        message('Orkanböen'),
      ]) {
        expect(
          isBoilWaterNotice(notice),
          isFalse,
          reason: '${notice.headline}: ${notice.description}',
        );
      }
    });

    test('never where the water is not to be used, or boiling is no help', () {
      // The dangerous mistake: a list on what boiled water is good for,
      // under a warning about a chemical.
      for (final sentence in [
        'Das Leitungswasser nicht verwenden, auch nicht abgekocht.',
        'Wasser nicht zum Trinken und Kochen verwenden.',
        'Nicht zum Trinken, Kochen oder Waschen verwenden.',
        'Verwenden Sie kein Leitungswasser. Abkochen hilft nicht.',
        'Durch Abkochen werden die Stoffe nicht entfernt.',
        'Abkochen reicht nicht aus.',
        'Eine Chemikalie ist ins Netz gelangt. Bitte Wasser abkochen.',
        'Heizöl im Trinkwasser. Das Abkochgebot gilt weiter.',
        'Do not use the tap water. Boiling the water does not help.',
        'Do not drink the tap water. Boil water advisory withdrawn.',
      ]) {
        for (final title in [
          'Trinkwasser verunreinigt',
          'Abkochgebot',
          'Rohrbruch: Abkochgebot',
        ]) {
          expect(
            isBoilWaterNotice(message(title, sentence)),
            isFalse,
            reason: '$title: $sentence',
          );
        }
      }
    });

    test('is one after a pipe burst too, where boiling is asked for', () {
      // A common reason for a notice: dirt gets in where the pipe is open.
      for (final notice in [
        message('Rohrbruch: Wasser abkochen'),
        message('Rohrbruch in Musterdorf - Abkochgebot für das Trinkwasser'),
        message(
          'Abkochgebot nach Rohrbruch',
          'Wegen einer möglichen Verkeimung gilt ein Abkochgebot.',
        ),
        message(
          'Rohrbruch und Abkochgebot',
          'Eine Verunreinigung ist möglich.',
          'Kochen Sie das Leitungswasser ab, bis das Gebot aufgehoben wird.',
        ),
        message('Rohrbruch', null, 'Trinken Sie Leitungswasser nur abgekocht.'),
        message(
          'Rohrbruch: Abkochgebot',
          'Trinken Sie das Wasser nicht mehr unabgekocht.',
        ),
        message('Water main break: boil water notice', 'Boil your water.'),
      ]) {
        expect(
          isBoilWaterNotice(notice),
          isTrue,
          reason: '${notice.headline}: ${notice.description}',
        );
      }
    });

    test('but not after a pipe burst that does not ask for it', () {
      for (final notice in [
        message('Rohrbruch in der Hauptstraße'),
        message('Rohrbruch', 'Das Wasser kann trüb sein. Ablaufen lassen.'),
        message('Rohrbruch: kein Abkochgebot'),
        message('Rohrbruch', 'Ein Abkochen des Wassers ist nicht nötig.'),
        message('Rohrbruch', 'Ein Abkochen des Wassers ist unnötig.'),
        // Talked about, not ordered.
        message('Rohrbruch: Abkochgebot möglich'),
        message('Rohrbruch: Mögliches Abkochgebot'),
        message('Rohrbruch', 'Ein Abkochgebot wird derzeit geprüft.'),
        message('Rohrbruch', 'Das Gesundheitsamt prüft ein Abkochgebot.'),
        message('Rohrbruch', 'Offen ist, ob Wasser abgekocht werden muss.'),
        message('Water main break', 'A boil water notice is possible.'),
        // Over, also where only the message says so.
        message('Entwarnung: Rohrbruch und Abkochgebot'),
        message('Rohrbruch: Abkochgebot aufgehoben'),
        message(
          'Rohrbruch und Abkochgebot - Aktualisierung',
          'Der Schaden ist behoben. Das Abkochgebot ist aufgehoben.',
        ),
        message(
          'Rohrbruch und Abkochgebot - Aktualisierung',
          'Das Wasser muss nicht mehr abgekocht werden.',
        ),
        warning(headline: 'Rohrbruch: Abkochgebot', messageType: 'Cancel'),
      ]) {
        expect(
          isBoilWaterNotice(notice),
          isFalse,
          reason: '${notice.headline}: ${notice.description}',
        );
      }
    });

    test('and not once it is over', () {
      for (final notice in [
        message('Entwarnung: Abkochgebot Musterdorf'),
        message('Abkochgebot aufgehoben'),
        message('Aufhebung des Abkochgebots'),
        message('Trinkwasser muss nicht mehr abgekocht werden'),
        message('Trinkwasser', 'Das Abkochgebot ist aufgehoben.'),
        message('Trinkwasser', 'Ein Abkochen ist nicht erforderlich.'),
        warning(headline: 'Abkochgebot Musterdorf', messageType: 'Cancel'),
      ]) {
        expect(
          isBoilWaterNotice(notice),
          isFalse,
          reason: '${notice.headline}: ${notice.description}',
        );
      }
    });
  });

  test('it picks the water warnings out of a list, order kept', () {
    final all = [
      warning(headline: 'Orkanböen'),
      warning(headline: 'Abkochgebot Ortsteil Nord'),
      warning(headline: 'Trinkwasser verunreinigt'),
    ];

    expect(
      drinkingWaterWarnings(all).map((w) => w.headline),
      ['Abkochgebot Ortsteil Nord', 'Trinkwasser verunreinigt'],
    );
  });
}

Warning headlineOf(String headline) => Warning(
  source: 'bbk',
  externalId: 'w',
  countryCode: 'DE',
  severity: 'severe',
  eventType: 'Warnung',
  headline: headline,
  effective: DateTime.utc(2026, 9, 19),
  sent: DateTime.utc(2026, 9, 19),
  updatedAt: DateTime.utc(2026, 9, 19),
  notified: false,
);
