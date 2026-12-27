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
/// **Asks for it, not names it** (#516). Until 3.2.0 any sentence with
/// boiling and without a "nicht" in it counted, and "Abkochen ist
/// wirkungslos" opened the list. Now a sentence has to be one of the
/// orders in [_orders]; a wording nobody thought of is no order, and costs
/// a button.
///
/// So:
/// - Never for an all-clear, or where the title or the message lifts the
///   order.
/// - Never when any sentence says not to drink or not to use the water,
///   names what boiling leaves in it, or speaks against boiling
///   ([_speaksAgainst]). Against germs and against nitrate at once is no.
/// - Otherwise where one sentence, the title included, orders it.
bool isBoilWaterNotice(Warning warning) {
  if (warning.isAllClear) return false;
  final title = foldForSearch('${warning.eventType}. ${warning.headline}');
  if (_ended.hasMatch(title)) return false;

  final sentences = [
    for (final sentence
        in foldForSearch(
              [
                title,
                warning.description ?? '',
                warning.instruction ?? '',
              ].join('. ').replaceAll(RegExp(r'\s+'), ' '),
            )
            .replaceAllMapped(_abbreviation, (match) => match[1] ?? match[2]!)
            .split(_sentenceEnd))
      sentence.trim().replaceAll(_notBoiled, 'unabgekochte'),
  ];
  return sentences.any(_water.hasMatch) &&
      !sentences.any(_speaksAgainst) &&
      !sentences.any(_liftsBoiling) &&
      sentences.any(_ordersBoiling);
}

// Everything below is written the way [foldForSearch] leaves it: "ä" is
// "a", and "ß" is "ss".

final _sentenceEnd = RegExp('[.!?;]');

/// "mind. 3 Minuten", "z. B.", "zum 1. Januar": no end of a sentence. The
/// second half of one cut there would lose its "aufgehoben".
final _abbreviation = RegExp(
  r'\b(mind|min|max|ca|bzw|ggf|evtl|z|d|u)\.(?= ?[a-z0-9(])'
  r'|(\d)\.(?= ?(?:\d|jan|feb|marz|apr|mai|jun|jul|aug|sep|okt|nov|dez))',
);

/// "Nicht abgekochtes Wasser", one word with "unabgekochtes".
final _notBoiled = RegExp(r'\bnicht abgekochte(?=[smnr]?\b)');

final _boil = RegExp(
  // "Abkochgebot", "abkochen", "abgekocht", "abzukochen", and the
  // separable form, "Kochen Sie das Leitungswasser ab".
  r'abkoch|abgekocht|abzukochen|\bkoch(?:en|t)\b.*(?:wasser|\bes)\b.*\bab\b'
  // English. Not "boiler".
  r'|\bboil(?:ed|ing)?\b',
);
final _water = RegExp('wasser|water|abkoch(?:gebot|anordnung|anweisung)');

/// Where a clause can end behind a verb. "Wasser abkochen" is an order,
/// "Abkochen steigert …" is the beginning of its opposite.
const _clauseEnd =
    r'(?= *(?:$|[,:()\-–]|und\b|oder\b|bevor\b|bis\b|ehe\b|wenn\b'
    r'|solange\b|mindestens\b))';

/// "Abkochen" as a noun: "durch Abkochen", "Fragen zum Abkochen".
const _notANoun =
    '(?<!\\b(?:durch|beim|vom|zum|das|dem|des|ein|einem|einen|gegen|trotz'
    '|mit|nach|vor|statt|anstatt|dass|weil|ohne|per) )';

/// The sentences that ask for boiling. A list, and nothing outside it.
final _orders = [
  for (final pattern in [
    // "Abkochgebot", "Abkochanordnung".
    r'\babkoch(?:gebot|anordnung|anweisung|empfehlung|pflicht)\w*',
    // "Das Wasser ist abzukochen", "wird gebeten, … abzukochen".
    r'\b(?:ist|sind)\b(?!.*\b(?:moglich|denkbar|erlaubt|gestattet)\b)'
        r'.*\babzukochen\b',
    r'\b(?:bitte\w*|gebeten|aufgefordert|fordert|empf\w+|raten|rat|ratsam'
        r'|ordnet|angeordnet|notwendig|erforderlich|notig|geboten)\b'
        r'.*\babzukochen\b',
    // "Bitte vor dem Trinken abkochen", "Leitungswasser abkochen". Not
    // "Sie können das Wasser abkochen".
    r'(?:\b(?:bitte|muss|mussen|soll|sollen|sollte|sollten|unbedingt'
        r'|sondern|es)\b|wasser\b)'
        '.*$_notANoun\\babkochen\\b$_clauseEnd',
    // "Ein Abkochen des Wassers ist erforderlich".
    r'(?<!\b(?:beim|durch|nach|vor|dem|vom|zum|trotz|gegen) )\babkochen\b'
        r'[^,]*\b(?:erforderlich|notwendig|notig|empfohlen|angeordnet'
        r'|vorgeschrieben|geboten|pflicht)\b',
    // "Leitungswasser nur abgekocht trinken", "nur, wenn es abgekocht
    // wurde", "muss abgekocht werden", "abgekochtes Wasser verwenden".
    r'\b(?:nur|ausschliesslich|lediglich)(?! wer\b)(?:,? wenn)? '
        r'(?:[\w-]+ ){0,3}'
        r'abgekocht',
    r'\b(?:muss|mussen|soll|sollen|sollte|sollten)\b.*\babgekocht'
        r'(?: (?:werden|sein))?\b',
    r'\babgekocht (?:werden|sein) (?:muss|mussen|soll\w*)\b',
    r'\b(?:trinken|verwenden|benutzen|nutzen|nehmen) sie '
        r'(?:[\w-]+ ){0,4}abgekochtes\b',
    r'\bbitte (?:[\w-]+ ){0,4}abgekochtes (?:leitungs|trink)?wasser '
        r'(?:[\w-]+ ){0,3}(?:trinken|verwenden|benutzen|nutzen)\b',
    // "Kochen Sie das Leitungswasser ab", "Kocht das Wasser ab". Not
    // "Kochen Sie mit abgepacktem Wasser".
    '\\bkochen sie\\b(?! (?:bitte |nur )*mit\\b).*\\bab\\b$_clauseEnd',
    r'\bkocht (?:bitte )?(?:das|euer|leitungswasser|trinkwasser|wasser)\b'
        '.*\\bab\\b$_clauseEnd',
    // English.
    r'\bboil(?:ing)?[- ](?:water )?(?:notice|advisory|order)\b',
    r'(?:^|[,:\-–] ?|\b(?:please|must|should|always|and|then) )boil '
        r'(?:[\w-]+ ){0,4}(?:\w*water|it)\b',
    r'\b(?:advised|asked|urged|told|required|instructed|ordered|need|needs'
        r'|have|important|necessary) to boil\b',
    r'\b(?:must|should|needs? to|has to|have to) (?:always |first )?be '
        r'(?:[\w-]+ )?boiled\b',
    r'\b(?:use|drink) (?:[\w-]+ ){0,3}boiled\b',
    r'\bonly (?:[\w-]+ ){0,3}boiled\b',
    r'\bbring (?:[\w-]+ ){0,3}water to (?:a|the) (?:\w+ )?boil\b',
    r'\bboiling (?:[\w-]+ ){0,4}is (?:required|necessary|recommended'
        r'|advised)\b',
  ])
    RegExp(pattern),
];

/// "Sie können das Wasser abkochen", "viele möchten ihr Wasser abkochen",
/// in the clause that names boiling.
final _permitsBoiling = RegExp(
  r'\b(?:kann|konnen|konnten?|darf|durfen|will|wollen|mochten?)\b'
  r'[^,:]*\babkochen\b',
);

final _negation = RegExp(
  r'\b(?:nicht|nichts|kein\w*|weder|nie|niemals|ohne'
  r"|not|no|never|neither|nor|without|cannot)\b|n['’]t\b",
);

/// Two negatives that ask for boiling after all: "nicht unabgekocht
/// trinken", "nicht trinken, ohne es abzukochen", "nicht direkt, sondern
/// abkochen", "do not drink it unless it has been boiled".
final _doubleNegative = RegExp(
  r'\b(?:nicht|kein\w*)\b.*\b(?:unabgekocht\w*|ohne\b.*ab(?:zu)?koch\w*'
  r'|(?:bevor|ehe)\b.*\babgekocht'
  r'|sondern\b.*\b(?:abkochen|abgekocht|abzukochen))'
  r'|\bunabgekocht\w*\b.*\b(?:nicht|kein\w*)\b.*'
  r'\b(?:getrunken|trinken|verwende\w*|genutzt|nutzen|benutz\w*)\b'
  r"|(?:\b(?:not|never)\b|n['’]t\b).*\b(?:without|unless|until|before)\b"
  r'.*\bboil(?:ed|ing)\b(?! water)',
);

final _ended = RegExp(
  'entwarnung|aufgehoben|aufhebung|nicht mehr|beendet|entfallt'
  '|zuruckgenommen|widerrufen|ausser kraft'
  '|lifted|no longer|all clear|withdrawn|rescinded|cancell?ed',
);

/// "Bis das Gebot aufgehoben wird": still in force.
final _untilEnded = RegExp(
  r'\bbis (?:\w+ ){0,6}(?:entwarnung|aufgehoben|aufhebung|beendet'
  r'|widerrufen)|\buntil\b',
);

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

bool _isEnded(String sentence) =>
    _ended.hasMatch(sentence) && !_untilEnded.hasMatch(sentence);

bool _ordersBoiling(String sentence) {
  if (_undecided.hasMatch(sentence) || _permitsBoiling.hasMatch(sentence)) {
    return false;
  }
  if (_doubleNegative.hasMatch(sentence)) return true;
  return !_isEnded(sentence) &&
      !_negation.hasMatch(sentence) &&
      _orders.any((order) => order.hasMatch(sentence));
}

/// "Das Abkochgebot ist aufgehoben", but not "bis es aufgehoben wird" and
/// not "nicht mehr unabgekocht trinken".
bool _liftsBoiling(String sentence) =>
    _boil.hasMatch(sentence) &&
    _isEnded(sentence) &&
    !_doubleNegative.hasMatch(sentence);

/// Water that boiling does not make usable, in the wording of the
/// recommendation of the Umweltbundesamt ("Nicht zum Trinken und Kochen
/// verwenden"), of the BBK's instructions for a water that is not to be
/// drunk or touched, and of the CDC's "Do not use" and "Do not drink".
final _doNotUse = RegExp(
  r'\b(?:nicht|kein\w*|weder|niemals|keinesfalls)\b.*'
  r'\b(?:verwend|benutz|nutz|genutz|gebrauch|getrunken\b|trinken\b'
  r'|verzehr)'
  r'|\b(?:verwenden|benutzen|nutzen|trinken) sie\b.*'
  r'\b(?:nicht|kein\w*|niemals|keinesfalls)\b'
  r'|\btrinken sie (?:bitte )?(?:nur|ausschliesslich)\b'
  r'(?! (?:[\w-]+ ){0,3}abgekocht)'
  r'|\bhautkontakt\b|(?:trink|nutzungs|verwendungs|entnahme)verbot'
  r'|ungeniessbar|\bnur (?:noch )?(?:zur|fur die) toilettenspulung\b'
  r"|(?:\b(?:not|never|cannot)\b|n['’]t\b).*\b(?:drink|drunk|use|used"
  r'|consumed?)\b'
  r'|\bskin contact\b',
);

/// What a real boil water notice says as well, and does not mean by it
/// that the water is of no use: for an aquarium, for the home dialysis,
/// straight from the tap, for a child in the bath.
final _otherUse = RegExp(r'\baquari\w*|\w*dialyse\b');
final _food = RegExp(
  r'trinken|getrunken|kochen|saugling|baby|kleinkind|speise|nahrung',
);
final _qualified = RegExp(
  r'\bnicht (?:direkt|unbehandelt|roh|uneingeschrankt)\b'
  r'|\bbeim (?:baden|duschen|zahneputzen)\b',
);

/// What boiling leaves in the water, or makes more of: a kettle takes the
/// water away and not the nitrate.
final _notBoiledOut = RegExp(
  r'chemi|losungsmittel|\b(?:heiz|mineral|motor|alt|diesel)?ol\b'
  r'|\bol(?:film|unfall|haltig|verschmutz)|\bdiesel\b|\bbenzin|kraftstoff'
  r'|treibstoff|pestizid|herbizid|insektizid|glyphosat|\bpf[acot]s?\b'
  r'|giftstoff|vergift|\bgiftig|poison|toxi'
  // "Bleiben" and "bleichen" are not lead.
  r'|nitrat|nitrit|\bblei(?!b(?:en\w*|t|e|st)\b|ch)|arsen|\buran'
  r'|[ck]admium|quecksilber|schwermetall|\bnickel|\bkupfer|[cz]yanid'
  r'|\bphenol|benzol|loschschaum|loschmittel|radioaktiv|blaualge|cyanobakt'
  r'|solvent|\bfuel\b|gasoline|petrol|\boil\b|pesticide|nitrate|nitrite'
  // "Can lead to illness" is not lead either.
  r'|\blead\b(?! to\b)|uranium|mercury|heavy metal|radioactiv|algae|algal',
);

/// Words that speak against boiling without a "nicht" of their own.
final _deterred = RegExp(
  r'\b(?:wirkungslos|unwirksam|sinnlos|zwecklos|nutzlos|vergeblich'
  r'|ungeeignet|abgeraten|abzuraten|abraten|davon ab|schadet'
  r'|ineffective|useless|pointless|futile|unsafe)\b'
  r'|\bselbst abgekocht|\b(?:gefahr|gesundheitsschad)lich\b'
  r'|\b(?:auch|selbst) (?:nach|durch|mit) (?:\w+ )?abkochen\b'
  r'|\btrotz (?:\w+ )?abkochen'
  // "Rät vom Abkochen ab", not "rät, das Wasser ab sofort abzukochen".
  '|\\b(?:rat|raten)\\b[^,:]*\\bab\\b$_clauseEnd'
  r'|\b(?:vermeide|verzichte|unterlass)'
  r'|\b(?:statt|anstatt|anstelle)\b[^,]*\b(?:abkoch|abzukoch|abgekocht)'
  r'|\b(?:avoid|instead of|rather than) (?:\w+ )?boil'
  // "Durch Abkochen steigt …", "boiling increases …".
  r'|(?:^|\b(?:durch|beim|das|nach|mit|dass|weil|da) (?:\w+ )?)abkochen\b.*'
  r'\b(?:steigt|steigen|steigert|erhoht|verstarkt|konzentrier\w*'
  r'|reicher\w*|verschlimmert|zunimmt|nimmt)\b'
  r'|\bboiling\b.*\b(?:increases?|raises?|concentrates?|worsens?)\b',
);

/// "Muss nicht abgekocht werden", "ein Abkochen ist nicht nötig", "das
/// Gebot gilt nicht für …", "abgekochtes Wasser nicht länger als …",
/// "abgekocht besteht keine Gefahr": a "nicht" that takes boiling back for
/// one use or one place, or is about something else, and says nothing
/// against it.
final _notNeeded = RegExp(
  r'\b(?:nicht|kein\w*)\b.*\b(?:notig|notwendig|erforderlich|zwingend)\b'
  r'|\b(?:muss|mussen|braucht|brauchen)\b.*\b(?:nicht|kein\w*)\b.*'
  r'\b(?:abgekocht|abkochen|abzukochen)\b'
  r'|\bgilt nicht fur\b|\bnicht langer als\b|\bkein abkoch(?:gebot|anordn)'
  r'|\bkeine (?:\w+ )?(?:gesundheits)?gefahr|gefahr besteht (?:\w+ )?nicht\b'
  r'|\b(?:no need|not (?:need|have|required|necessary))\b',
);
final _help = RegExp(
  r'\b(?:hilft|helfen|reicht|genugt|schutzt|entfern\w*|beseitig\w*'
  r'|verringer\w*|wirkt|nutzt|bringt|darf|durfen'
  r'|help\w*|remove\w*|safe)\b',
);

/// Whether [sentence] says that boiling is not the answer here.
///
/// A sentence with boiling and a "nicht" that is neither an order in two
/// negatives nor one of the few known harmless ones counts as speaking
/// against it: what it denies is not known, and the list must not be
/// shown on a guess.
bool _speaksAgainst(String sentence) {
  if (_notBoiledOut.hasMatch(sentence)) return true;
  final boil = _boil.hasMatch(sentence);
  // "Auch nicht abgekocht", "auch abgekocht nicht".
  if (RegExp(r'\bauch (?:nicht )?abgekocht').hasMatch(sentence)) return true;
  if (boil &&
      _deterred.hasMatch(sentence) &&
      !sentence.contains('unabgekocht')) {
    return true;
  }
  if (_doubleNegative.hasMatch(sentence)) {
    // "Do not drink the water until the boil water notice is lifted" is no
    // double negative; [_doubleNegative] leaves it to the lines below.
    return false;
  }
  if (_doNotUse.hasMatch(sentence) &&
      !_qualified.hasMatch(sentence) &&
      !(_otherUse.hasMatch(sentence) && !_food.hasMatch(sentence)) &&
      !(boil && _notNeeded.hasMatch(sentence))) {
    return true;
  }
  return boil &&
      _negation.hasMatch(sentence) &&
      !_isEnded(sentence) &&
      (_help.hasMatch(sentence) || !_notNeeded.hasMatch(sentence));
}
