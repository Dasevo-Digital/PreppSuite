import 'dart:convert';
import 'dart:isolate';

import 'package:http/http.dart' as http;

import '../../../core/http_client.dart';
import 'cap_text.dart';
import 'warning_http.dart';

/// One message to the public (viktigt meddelande till allmänheten, VMA)
/// from Krisinformation.se (#531).
///
/// The fields are those of `VmaAlertResponse` in the description the
/// service publishes of its own interface
/// (`www.krisinformation.se/swagger/v3/swagger.json`, read on 2026-12-27);
/// see `docs/warning-feeds.md`.
class KrisinformationMessage {
  const KrisinformationMessage({
    required this.identifier,
    required this.headline,
    required this.text,
    required this.sent,
    required this.published,
    required this.areas,
    this.event,
    this.sender,
  });

  final String identifier;
  final String headline;

  /// The whole message as plain text.
  final String text;

  /// When this version was issued.
  final DateTime sent;

  /// When the message was first published.
  final DateTime published;

  /// Where it applies, in the publisher's words: "Uppsala län", "Sverige".
  final List<String> areas;

  /// CAP's kind of message where the entry names one: "Alert", "Update"
  /// or "Cancel".
  final String? event;

  /// Who sent it, as a rule Sveriges Radio.
  final String? sender;
}

/// Every message in force in Sweden, as one answer had it.
class KrisinformationAnswer {
  const KrisinformationAnswer({required this.messages, this.unreadable = 0});

  /// Without the tests, which are no warnings.
  final List<KrisinformationMessage> messages;

  /// How many entries could not be read. Any of them may be a message that
  /// is still in force, so nothing is ended while there is one.
  final int unreadable;
}

/// How many messages of one answer are read. Sweden has a handful of them
/// in a busy week; what is beyond this counts as unreadable.
const krisinformationMaxMessages = 200;

/// Fetches Sweden's messages to the public from the open interface of
/// Krisinformation.se, the crisis information service of the Swedish
/// authorities.
///
/// Its terms (17 December 2026) offer it for use in one's own applications
/// and ask for few requests with the answer kept, and for the source to be
/// named; its pictures and maps may not be taken over, so the coordinates
/// and shapes in the answer are left alone. One request a poll, for the
/// whole country: which county the household is in stays on the device.
class KrisinformationClient {
  KrisinformationClient({
    http.Client? httpClient,
    this.requestTimeout = warningRequestTimeout,
  }) : _httpClient = httpClient ?? TimeoutClient();

  final http.Client _httpClient;
  final Duration requestTimeout;

  /// `allCounties` says that no county was left out by mistake; the
  /// service's own help page told the two apart.
  static final _address = Uri.https('api.krisinformation.se', '/v3/vmas', {
    'language': 'sv',
    'allCounties': 'true',
  });

  Future<KrisinformationAnswer> fetchAll() async {
    final response = await getWarningResponse(
      _httpClient,
      _address,
      timeout: requestTimeout,
    );
    // Thrown, not an empty list: "nothing in force" ends what is stored.
    if (response.statusCode != 200) {
      throw KrisinformationUnavailable(response.statusCode);
    }
    return _parseElsewhere(
      utf8.decode(response.bodyBytes, allowMalformed: true),
    );
  }

  // In a function of its own, because a closure sent to another isolate
  // takes everything in its scope along.
  static Future<KrisinformationAnswer> _parseElsewhere(String body) =>
      Isolate.run(() => _parse(body));

  /// The answer in [body]. Throws [KrisinformationNotAList] for anything
  /// that is not a list, a maintenance page for one.
  static KrisinformationAnswer _parse(String body) {
    final Object? json;
    try {
      json = jsonDecode(body);
    } on FormatException {
      throw const KrisinformationNotAList();
    }
    if (json is! List) throw const KrisinformationNotAList();

    final messages = <KrisinformationMessage>[];
    var unreadable = json.length > krisinformationMaxMessages
        ? json.length - krisinformationMaxMessages
        : 0;
    for (final entry in json.take(krisinformationMaxMessages)) {
      final fields = _Fields.of(entry);
      if (fields == null) {
        unreadable++;
      } else if (!_isTest(fields)) {
        final message = _message(fields);
        if (message == null) {
          unreadable++;
        } else {
          messages.add(message);
        }
      }
    }
    return KrisinformationAnswer(messages: messages, unreadable: unreadable);
  }

  static KrisinformationMessage? _message(_Fields fields) {
    final identifier = fields.text('identifier');
    final published = fields.time('published');
    final updated = fields.time('updated');
    final sent = updated ?? published;
    final text = _wholeText(fields);
    final headline = fields.text('headline');
    if (identifier == null ||
        identifier.length > 200 ||
        sent == null ||
        (text == null && headline == null)) {
      return null;
    }
    return KrisinformationMessage(
      identifier: identifier,
      headline:
          headline?.replaceFirst(RegExp(r'\s*:$'), '') ??
          'Viktigt meddelande till allmänheten (VMA)',
      text: text ?? '',
      sent: sent,
      published: published ?? sent,
      areas: fields.areas,
      event: fields.text('event'),
      sender: fields.text('sendername'),
    );
  }

  /// The message is in the preamble, in the body, or half in each; what
  /// goes out as a push message repeats it.
  static String? _wholeText(_Fields fields) {
    final preamble = fields.text('preamble');
    final body = fields.text('bodytext');
    if (preamble == null) return body ?? fields.text('pushmessage');
    if (body == null || preamble.contains(body)) return preamble;
    return body.contains(preamble) ? body : '$preamble\n\n$body';
  }

  /// Whether the entry is a test or an exercise, which must not be
  /// announced as a warning.
  ///
  /// The sirens are tested on the first Monday of March, June, September
  /// and December, and that goes out as a message to the public like any
  /// other. The interface marks tests with `isTest`; the identifiers that
  /// Sveriges Radio gives end in `E` for an exercise and `T` for a test,
  /// `I` for the real thing; and the text of the siren test begins the
  /// same way every time. Nothing looser than that: a warning taken for a
  /// test would be kept from everybody.
  static bool _isTest(_Fields fields) =>
      fields.isSet('istest') ||
      _testIdentifier.hasMatch(fields.text('identifier') ?? '') ||
      _sirenTest.hasMatch(fields.text('headline') ?? '') ||
      _sirenTest.hasMatch(
        fields.text('preamble') ??
            fields.text('bodytext') ??
            fields.text('pushmessage') ??
            '',
      );

  static final _testIdentifier = RegExp(r'^SRCAP\d+[ET]$');
  static final _sirenTest = RegExp(
    r'^(?:kvartalstest\b|i ?dag kl\.? ?[\d.:]+ testas signalen\b)',
    caseSensitive: false,
  );
}

/// One entry, its names in lower case: an earlier version of the interface
/// wrote `Identifier` where this one writes `identifier`.
class _Fields {
  const _Fields(this._values);

  static _Fields? of(Object? entry) => entry is! Map
      ? null
      : _Fields({
          for (final MapEntry(:key, :value) in entry.entries)
            '$key'.toLowerCase(): value,
        });

  final Map<String, Object?> _values;

  String? text(String name) => capPlainText(_values[name]);

  bool isSet(String name) => _values[name] == true;

  DateTime? time(String name) => switch (_values[name]) {
    final String value => DateTime.tryParse(value)?.toUtc(),
    _ => null,
  };

  /// The description of every area. An area without one is kept as an
  /// empty name, which names no county: the message is then for everyone.
  List<String> get areas => [
    if (_values['area'] case final List<Object?> areas)
      for (final area in areas) _Fields.of(area)?.text('description') ?? '',
  ];
}

class KrisinformationUnavailable implements Exception {
  const KrisinformationUnavailable(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Krisinformation.se: HTTP $statusCode';
}

class KrisinformationNotAList implements Exception {
  const KrisinformationNotAList();

  @override
  String toString() => 'Krisinformation.se: not a list of messages';
}

/// The page of a message on Krisinformation.se, or the page that lists
/// them all where [externalId] is not one of the identifiers it goes by.
Uri krisinformationPage(String externalId) => Uri.https(
  'www.krisinformation.se',
  '/aktuellt/viktigt-meddelande-till-allmanheten-vma/'
      '${RegExp(r'^SRCAP\d+[A-Z]$').hasMatch(externalId) ? externalId : ''}',
);
