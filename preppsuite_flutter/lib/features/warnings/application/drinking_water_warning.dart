/// Whether a warning is about the drinking water.
///
/// There is no CAP code for this. The BBK feed carries KATWARN messages
/// whose titles are machine-built as `<Absender> meldet: <Warnung>` —
/// `warning_ingest.dart` documents one confirmed on the live feed,
/// "Vogelsbergkreis meldet: Warnung Trinkwasserunfall" — and the event
/// type is free text from whoever sent it. So this matches words, which
/// is a guess, and it is built to fail in the harmless direction.
///
/// **It adds, it never hides.** A match puts one extra card in front of
/// somebody: how long their own stored water lasts, and where the map
/// knows drinking water nearby. A false positive costs a card beside a
/// warning that is shown in full either way; a miss costs only that card.
/// Nothing is filtered out and no warning is reworded.
///
/// What it deliberately does not do is say what to do with the water.
/// Boiling times were researched and rejected for this app: the CDC, the
/// WHO and the UBA give different ones, and shipping a number none of
/// them agrees on would be the invented scale this app refuses. The
/// authority's own instruction is printed instead.
library;

import '../../../local_db/database.dart';
import '../../search/application/app_search.dart' show foldForSearch;
import 'warning_translations.dart';

/// Lower-case fragments that mean the drinking water, in the wording the
/// German and English feeds actually use.
const _markers = {
  'trinkwasser',
  'abkoch',
  'wasserverunreinigung',
  'wasserversorgung',
  'boil water',
  'drinking water',
  'water supply',
};

bool isDrinkingWaterWarning(Warning warning) {
  final haystack = [
    warning.eventType,
    warning.headline,
  ].join(' ').toLowerCase();
  return _markers.any(haystack.contains);
}

/// The drinking-water warnings among [warnings], in the order given.
List<Warning> drinkingWaterWarnings(Iterable<Warning> warnings) => [
  for (final warning in warnings)
    if (isDrinkingWaterWarning(warning)) warning,
];

/// Whether [warning] tells people to boil their tap water (#485).
///
/// Unlike [isDrinkingWaterWarning] this must not guess: it opens a list
/// that says what boiled water is good for, and against a chemical, or
/// where the water is not to be used at all, that list would be wrong and
/// dangerous. So it fails towards *no*, and the authority's own words stay
/// on the screen either way.
///
/// The title is not enough. Of the two drinking water messages on the
/// live feed on 2026-12-23 neither said "abkoch" in it: "Trinkwasserverunreinigung
/// - Aktualisierung - …" is the title of a boil water
/// notice and of its opposite alike. What decides is a sentence in the
/// message that asks for boiling.
///
/// So:
/// - Never for an all-clear or a title that lifts the order.
/// - Never when any sentence says not to use the water, names chemicals,
///   or says that boiling does not help.
/// - Otherwise a title that says "Abkochgebot", or one sentence that asks
///   for boiling without a "nicht" or "kein" in it.
/// - Under a title that names a pipe burst only where the boiling is
///   ordered, not where it is considered or already over. A burst is a
///   common reason for a notice, and as often one for no water at all.
bool isBoilWaterNotice(Warning warning) {
  if (warning.isAllClear) return false;
  final title = foldForSearch('${warning.eventType}. ${warning.headline}');
  if (_ended.hasMatch(title)) return false;

  final sentences = foldForSearch(
    [
      title,
      warning.description ?? '',
      warning.instruction ?? '',
    ].join('. ').replaceAll(RegExp(r'\s+'), ' '),
  ).split(RegExp('[.!?;]'));
  if (!sentences.any(_water.hasMatch)) return false;
  if (sentences.any(_boilingIsNoAnswer)) return false;
  if (_pipeBurst.hasMatch(title)) {
    return sentences.any(_ordersBoiling) && !sentences.any(_liftsBoiling);
  }
  return sentences.any(_asksForBoiling);
}

/// Folded as [foldForSearch] leaves them: "ä" is "a", and "ß" is "ss".
final _boil = RegExp(
  // "Abkochgebot", "abkochen", "abgekocht", "abzukochen", and the
  // separable form, "Kochen Sie das Leitungswasser ab".
  r'abkoch|abgekocht|abzukochen|\bkoch(?:en|t)\b.*(?:wasser|\bes)\b.*\bab\b'
  // English. Not "boiler".
  r'|\bboil(?:ed|ing)?\b.*\bwater\b|\bwater\b.*\bboil(?:ed|ing)?\b',
);
final _water = RegExp('wasser|water|abkoch(?:gebot|anordnung|anweisung)');
final _ended = RegExp(
  'entwarnung|aufgehoben|aufhebung|nicht mehr|lifted|no longer|all clear',
);
final _pipeBurst = RegExp(
  r'rohrbruch|leitungsbruch|burst (?:pipe|water main)|'
  r'(?:pipe|water main) (?:burst|break)',
);
final _negation = RegExp(r'\b(?:nicht|kein\w*|not|no|without|ohne)\b');

/// "Nicht unabgekocht trinken", "do not drink it without boiling": two
/// negatives that ask for boiling after all.
final _doubleNegative = RegExp(
  r'(?:nicht|kein\w*)\b.*\b(?:unabgekocht\w*|ohne\b.*ab(?:zu)?koch\w*)'
  r'|\bnot\b.*\bwithout\b.*\bboil',
);

bool _asksForBoiling(String sentence) =>
    _boil.hasMatch(sentence) &&
    !_ended.hasMatch(sentence) &&
    (!_negation.hasMatch(sentence) || _doubleNegative.hasMatch(sentence));

/// A notice that is talked about and not given, in the few words around
/// it: "Abkochgebot möglich", "prüft ein Abkochgebot". Only there, because
/// "wegen einer möglichen Verkeimung gilt ein Abkochgebot" is one.
final _undecided = RegExp(
  r'\b(?:ob|whether|unnotig|uberflussig|unnecessary)\b'
  r'|\b(?:abkoch(?:gebot|anordnung|anweisung)\w*'
  r'|boil(?:ing)? water (?:notice|advisory|order)) (?:\w+ ){0,3}'
  r'(?:moglich|denkbar|gepruft|konnte|possible|considered|might)\b'
  r'|\b(?:moglich\w*|possible) (?:abkoch|boil)'
  r'|\b(?:pruft|prufen|considering) (?:\w+ ){0,2}(?:abkoch|boil)',
);

bool _ordersBoiling(String sentence) =>
    _asksForBoiling(sentence) && !_undecided.hasMatch(sentence);

/// "Das Abkochgebot ist aufgehoben", but not "bis es aufgehoben wird" and
/// not "nicht mehr unabgekocht trinken".
bool _liftsBoiling(String sentence) =>
    _boil.hasMatch(sentence) &&
    _ended.hasMatch(sentence) &&
    !_doubleNegative.hasMatch(sentence) &&
    !RegExp(r'\b(?:bis|until)\b').hasMatch(sentence);

/// Water that boiling does not make usable, in the wording of the
/// recommendation of the Umweltbundesamt ("Nicht zum Trinken und Kochen
/// verwenden") and of the CDC's "Do not use" and "Do not drink".
final _doNotUse = RegExp(
  r'\bnicht (?:zu |mehr )?(?:verwend|benutz|nutz|genutz|gebrauch)'
  r'|\bnicht (?:zum|furs?|fur das) trinken\b.*\bkoch'
  r'|\bkein (?:leitungs|trink)?wasser (?:zu )?(?:verwend|benutz|nutz|gebrauch)'
  r'|\b(?:verwenden|benutzen|nutzen) sie (?:bitte )?kein (?:leitungs|trink)?wasser\b'
  r'|\bdo not use\b',
);
final _chemical = RegExp(
  'chemi|losungsmittel|heizol|mineralol|pestizid|pfas|giftstoff|vergift'
  '|poison|toxic',
);
final _doesNotHelp = RegExp(
  r'\b(?:hilft|reicht|genugt|schutzt|entfern\w*|beseitig\w*|verringer\w*'
  r'|help\w*|remove\w*)\b',
);

bool _boilingIsNoAnswer(String sentence) {
  if (_doNotUse.hasMatch(sentence) || _chemical.hasMatch(sentence)) return true;
  if (sentence.contains('do not drink') && !_boil.hasMatch(sentence)) {
    return true;
  }
  if (!_boil.hasMatch(sentence)) return false;
  // "Auch nicht abgekocht", "abgekocht nicht", "Abkochen hilft nicht".
  return RegExp(r'\bauch (?:nicht )?abgekocht').hasMatch(sentence) ||
      (_doesNotHelp.hasMatch(sentence) && _negation.hasMatch(sentence));
}
