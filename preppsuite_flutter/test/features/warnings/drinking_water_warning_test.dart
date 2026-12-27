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

    // #516: a sentence that names boiling is not one that asks for it. The
    // first four opened the list in 3.2.0.
    const neverBoil = [
      'Das Leitungswasser darf nicht getrunken werden. Abkochen ist '
          'wirkungslos.',
      'Das Wasser ist mit Blei belastet und darf nicht getrunken werden. '
          'Von einem Abkochen wird abgeraten.',
      'Leitungswasser nicht für Säuglingsnahrung verwenden. Durch Abkochen '
          'steigt der Nitratgehalt weiter an.',
      'Das Leitungswasser darf weder getrunken noch abgekocht werden.',
      // The same in other words.
      'Es ist zwecklos, das Wasser abzukochen.',
      'Es ist sinnlos das Leitungswasser abzukochen.',
      'Bitte beachten Sie: Durch das Abkochen steigt die Konzentration.',
      'Vermeiden Sie es, das Wasser abzukochen.',
      'Verzichten Sie bitte darauf, das Wasser abzukochen.',
      'Wir raten davon ab, das Leitungswasser abzukochen.',
      'Das Gesundheitsamt rät vom Abkochen ab.',
      'Statt Wasser abzukochen, holen Sie bitte welches am Tankwagen.',
      'Bitte trinken Sie auch abgekochtes Leitungswasser keinesfalls.',
      'Abgekochtes Wasser darf nicht für Säuglinge verwendet werden.',
      'Trinken Sie nur Flaschenwasser, abgekochtes Wasser ist ebenso '
          'belastet.',
      'Leitungswasser ist nicht zum Verzehr geeignet, auch abgekocht nicht.',
      'Das Leitungswasser darf nicht getrunken werden.',
      'Das Wasser darf nicht als Trinkwasser oder zur Zubereitung von '
          'Speisen verwendet werden.',
      'Das Wasser ist auch nach dem Abkochen gesundheitsschädlich.',
      'Es besteht ein Trinkverbot. Bitte nutzen Sie den Tankwagen.',
      'Das Leitungswasser ist ungenießbar.',
      'Leitungswasser derzeit nur zur Toilettenspülung nutzen.',
      // The BBK's own sentences for water that is not to be drunk at all,
      // from its list of instructions (BBK-ISC-067 to 069).
      'Trinken Sie kein Leitungswasser.',
      'Trinken Sie nur Mineralwasser aus der Flasche.',
      'Vermeiden Sie jeden Hautkontakt mit Leitungswasser. Stellen Sie die '
          'Wasserzufuhr zu Ihrem Haus ab.',
      // Against germs, and not against this.
      'Abkochen tötet Keime ab, gegen das Nitrat hilft es nicht. Bitte '
          'Wasser abkochen.',
      'Bitte kochen Sie das Wasser ab. Der Nitratwert ist überschritten, '
          'für Säuglinge ist es ungeeignet.',
      'Das Wasser enthält Arsen. Leitungswasser nur abgekocht trinken.',
      'Uran im Trinkwasser. Leitungswasser nur abgekocht trinken.',
      'Schwermetalle im Trinkwasser. Leitungswasser nur abgekocht trinken.',
      'Die Bleibelastung ist hoch. Leitungswasser nur abgekocht trinken.',
      'Öl im Wassernetz. Leitungswasser nur abgekocht trinken.',
      // English.
      'Boiling the water is ineffective.',
      'Please note that boiling the water increases the nitrate level.',
      'Do not boil the water.',
      'Don’t drink the tap water. Boiling won’t make the water safe.',
      'The tap water must not be used. Boiling does not remove lead.',
      'It is pointless to boil the water.',
      'Use bottled water instead of boiling tap water.',
      'Do not drink the water until the boil water notice is lifted.',
      'Tap water contains lead. Boil the water before drinking.',
    ];

    test('never where boiling is named and not asked for (#516)', () {
      for (final sentence in neverBoil) {
        for (final title in [
          'Trinkwasserverunreinigung',
          'Contaminated drinking water',
          // Not even under the title: the message says what it is worth.
          'Abkochgebot',
          'Boil water notice',
        ]) {
          expect(
            isBoilWaterNotice(message(title, sentence)),
            isFalse,
            reason: '$title: $sentence',
          );
          expect(
            isBoilWaterNotice(message(title, null, sentence)),
            isFalse,
            reason: '$title, as instruction: $sentence',
          );
        }
      }
    });

    test('nor where nobody asks for anything (#516)', () {
      for (final sentence in [
        'Abkochen ist möglich.',
        'Sie können das Leitungswasser abkochen.',
        'Es ist möglich, das Wasser abzukochen.',
        'Viele möchten ihr Wasser jetzt abkochen.',
        'Fragen zum Abkochen beantwortet das Gesundheitsamt.',
        'Wer abgekochtes Wasser getrunken hat, muss nichts tun.',
        'Nur wer das Wasser abgekocht getrunken hat, sollte zum Arzt.',
        'Kochen Sie mit abgepacktem Wasser, Kanister gibt es ab 14 Uhr.',
        'Zum Kochen holen Sie bitte Wasser am Hydranten ab.',
        'Das Wasser musste bis gestern abgekocht werden, das ist vorbei.',
        'Es wird geprüft, ob das Wasser abgekocht werden muss.',
        'Ein Abkochgebot ist möglich.',
        'You can boil the water.',
        'If you boil the water, it tastes better.',
        'A boil water notice is possible.',
      ]) {
        expect(
          isBoilWaterNotice(message('Trinkwasserverunreinigung', sentence)),
          isFalse,
          reason: sentence,
        );
      }
    });

    test('nor in a language it does not read (#516)', () {
      // MeteoAlarm hands an event through as its service wrote it, and the
      // BBK's first block stands in where a German one is missing. What is
      // not understood is no order, whichever of the two it says.
      for (final sentence in [
        'Hierva el agua antes de beberla.',
        'No hierva el agua: hervir no elimina los nitratos.',
        "Faites bouillir l'eau avant de la boire.",
        "Faire bouillir l'eau ne sert à rien.",
        'Kook het water voor gebruik.',
        'Het water koken helpt niet.',
        'Koka vattnet.',
        'Far bollire l’acqua.',
      ]) {
        expect(
          isBoilWaterNotice(message('Contaminated drinking water', sentence)),
          isFalse,
          reason: sentence,
        );
      }
    });

    test('is one in every usual way of asking for it (#516)', () {
      for (final sentence in [
        // The BBK's own sentence (BBK-ISC-066).
        'Kochen Sie das Wasser ab, bevor Sie es zum Trinken oder in der '
            'Küche verwenden.',
        'Leitungswasser nicht unabgekocht trinken.',
        'Das Leitungswasser darf nur abgekocht verwendet werden.',
        'Das Wasser darf nicht getrunken werden, bevor es abgekocht wurde.',
        'Trinken Sie das Wasser nicht, ohne es vorher abzukochen.',
        'Leitungswasser nicht direkt trinken, sondern vorher abkochen.',
        'Unabgekochtes Wasser darf nicht getrunken werden.',
        'Nicht abgekochtes Wasser darf nicht getrunken werden.',
        'Bitte das Leitungswasser vor dem Trinken abkochen.',
        'Leitungswasser vor Gebrauch abkochen',
        'Das Trinkwasser muss vor dem Trinken, Kochen und Zähneputzen '
            'abgekocht werden.',
        'Das Wasser sollte abgekocht werden.',
        'Das Gesundheitsamt empfiehlt, das Wasser abzukochen.',
        'Das Gesundheitsamt rät, das Leitungswasser ab sofort abzukochen.',
        'Zum Schutz vor gefährlichen Keimen bitte das Wasser abkochen.',
        'Die Bevölkerung wird gebeten, das Leitungswasser abzukochen.',
        'Bis auf Weiteres ist ein Abkochen des Wassers erforderlich.',
        'Verwenden Sie zum Zähneputzen abgekochtes Wasser.',
        'Trinken Sie Leitungswasser ausschließlich im abgekochten Zustand.',
        'Kochen Sie das Wasser mind. 3 Minuten sprudelnd ab.',
        'Kochen Sie das Leitungswasser bis zur Entwarnung ab.',
        'Wegen erhöhter Keimzahlen ist das Leitungswasser abzukochen.',
        'Kocht das Leitungswasser vor dem Trinken ab.',
        // What stands beside the order in a real notice, and is none
        // against boiling.
        'Leitungswasser nur abgekocht trinken. Zum Duschen muss es nicht '
            'abgekocht werden.',
        'Bitte Wasser abkochen. Für die Toilettenspülung ist ein Abkochen '
            'nicht erforderlich.',
        'Bitte Wasser abkochen. Abgekochtes Wasser nicht länger als einen '
            'Tag aufbewahren.',
        'Bitte Wasser abkochen. Kinder sollen beim Baden kein Wasser '
            'schlucken oder trinken.',
        'Bitte Wasser abkochen. Verwenden Sie das Leitungswasser nicht für '
            'Aquarien und nicht für die Heimdialyse.',
        'Bitte Wasser abkochen. Es kann sonst ohne Einschränkungen genutzt '
            'werden.',
        'Bitte Wasser abkochen. Das Gebot bleibt bestehen.',
        'Bitte Wasser abkochen. Es besteht keine Gesundheitsgefahr, wenn '
            'das Wasser abgekocht wird.',
        'In Süd gilt ein Abkochgebot. Das Abkochgebot gilt nicht für Nord.',
        // English.
        'Boil your water before drinking it.',
        'Please boil all tap water for at least one minute.',
        'Residents are advised to boil their water.',
        'Tap water must be boiled before use.',
        'Only use boiled water for drinking.',
        'Use bottled or boiled water for brushing your teeth.',
        'Do not drink tap water unless it has been boiled.',
        'A boil water advisory is in effect.',
        'Boil your water. Bacteria in it can lead to illness.',
      ]) {
        expect(
          isBoilWaterNotice(message('Trinkwasserverunreinigung', sentence)),
          isTrue,
          reason: sentence,
        );
      }
    });

    test('and not once the message lifts it, whatever the title (#516)', () {
      for (final sentence in [
        'Das Abkochgebot ist aufgehoben.',
        'Das Abkochgebot wurde am Freitag beendet.',
        'Ab sofort entfällt das Abkochgebot.',
        'Das Wasser muss nicht mehr abgekocht werden.',
        // Two sentences to whoever splits at every full stop.
        'Das Abkochgebot wird zum 1. Januar aufgehoben.',
        'The boil water notice has been lifted.',
        'Boil water notice cancelled.',
        'You no longer need to boil your water.',
      ]) {
        expect(
          isBoilWaterNotice(message('Abkochgebot Musterdorf', sentence)),
          isFalse,
          reason: sentence,
        );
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
