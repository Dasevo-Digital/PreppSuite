import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:preppsuite_flutter/core/pdf_cut_sheet.dart';
import 'package:preppsuite_flutter/features/household/application/emergency_plan_report.dart';
import 'package:preppsuite_flutter/features/household/application/wallet_cards.dart';
import 'package:preppsuite_flutter/local_db/database.dart';

import '../../pdf_text.dart';

/// The content streams of [pdf], where the lines and boxes are.
String _drawing(Uint8List pdf) {
  final raw = latin1.decode(pdf, allowInvalid: true);
  final streams = StringBuffer();
  for (final match in RegExp(r'stream\r?\n').allMatches(raw)) {
    final end = raw.indexOf('endstream', match.end);
    try {
      streams.writeln(
        latin1.decode(
          ZLibCodec().decode(pdf.sublist(match.end, end)),
          allowInvalid: true,
        ),
      );
    } on Object {
      continue;
    }
  }
  return '$streams';
}

double _millimetres(double points) => points / PdfPageFormat.mm;

/// The rectangles drawn, in millimetres.
List<(double, double)> _boxes(Uint8List pdf) => [
  for (final box in RegExp(
    r'(-?[\d.]+) (-?[\d.]+) (-?[\d.]+) (-?[\d.]+) re\b',
  ).allMatches(_drawing(pdf)))
    (
      _millimetres(double.parse(box.group(3)!)),
      _millimetres(double.parse(box.group(4)!)),
    ),
];

/// The cards for a wallet and a child's jacket, read back out of the
/// finished sheet (#487).
void main() {
  setUpAll(TestWidgetsFlutterBinding.ensureInitialized);

  const strings = WalletCardStrings(
    title: 'Karten',
    notes: ['Bei 100 % drucken.', 'Innen tragen, nicht sichtbar.'],
    scaleNote: 'Diese Linie ist 5 cm lang.',
    notAll: _notAll,
    name: 'Name',
    call: 'Anrufen',
    outsideContact: 'Fernkontakt',
    meetingNear: 'Treffpunkt nah',
    meetingFar: 'Treffpunkt fern',
    birthDate: 'Geboren',
    address: 'Anschrift',
    emergencyCall: 'Notruf 112',
    fields: EmergencyCardFieldStrings(
      birthYear: 'Geburtsjahr',
      bloodType: 'Blutgruppe',
      allergies: 'Allergien',
      medication: 'Medikation',
      conditions: 'Vorerkrankungen',
      insurance: 'Versicherung',
      doctor: 'Arzt',
      doctors: 'Aerzte',
      contact: 'Notfallkontakt',
      contacts: 'Notfallkontakte',
      careNeeds: 'Hilfebedarf',
      kind: 'Karte für',
      speciesName: _speciesName,
      chipNumber: 'Chipnummer',
      vet: 'Tierarzt',
      vets: 'Tieraerzte',
      shelters: 'Aufnahme',
      notes: 'Notizen',
    ),
  );

  final plan = HouseholdPlan(
    clientId: 'plan',
    householdId: 'h',
    meetingPointNear: 'Garageneinfahrt',
    meetingPointFar: 'Sportplatz Nord',
    contactName: 'Tante Erna',
    contactPhone: '0201 555 0100',
    updatedAt: DateTime.utc(2026),
    dirty: false,
  );

  HouseholdMember member({
    String name = 'Mia Muster',
    int? birthYear = 2019,
    String? contacts =
        'Jana Muster (Mutter) · 0151 5550101\n'
        'Tom Muster (Vater) · 0151 5550102',
    String? allergies,
    String? medication,
    String? notes,
  }) => HouseholdMember(
    clientId: name,
    householdId: 'h',
    name: name,
    birthYear: birthYear,
    emergencyContact: contacts,
    allergies: allergies,
    medication: medication,
    notes: notes,
    sortOrder: 0,
    updatedAt: DateTime.utc(2026),
    dirty: false,
  );

  Future<WalletCardSheet> build(List<WalletCard> cards) => buildWalletCards(
    cards: cards,
    strings: strings,
    plan: plan,
    // Built in, so that the text lands in the stream as literals.
    font: pw.Font.helvetica(),
  );

  test('the page is A4 and a card is 85.6 by 54 mm', () async {
    final sheet = await build([
      WalletCard(member: member(), kind: WalletCardKind.child),
    ]);

    final page = RegExp(
      r'/MediaBox\s*\[\s*0 0 ([\d.]+) ([\d.]+)\s*\]',
    ).allMatches(latin1.decode(sheet.pdf, allowInvalid: true)).single;
    expect(_millimetres(double.parse(page.group(1)!)), closeTo(210, .1));
    expect(_millimetres(double.parse(page.group(2)!)), closeTo(297, .1));

    final (width, height) = _boxes(sheet.pdf).single;
    expect(width, closeTo(85.6, .05));
    expect(height, closeTo(54, .05));
    expect(sheet.leftOff, isEmpty);
    // The line to check the print by: five centimetres.
    expect(
      _drawing(sheet.pdf),
      contains(RegExp('0 3 m\\s+${(5 * PdfPageFormat.cm).toStringAsFixed(1)}')),
    );
  });

  test('a card with two sides is two cards wide, to be folded', () async {
    final sheet = await build([
      WalletCard(
        member: member(
          allergies: 'Penicillin, Erdnuss, Wespengift',
          medication: List.filled(6, 'Salbutamol bei Bedarf').join(', '),
        ),
        kind: WalletCardKind.adult,
        address: 'Beispielweg 12, 12345 Musterstadt',
        birthDate: '03.04.2019',
        withHealth: true,
      ),
    ]);

    final (width, height) = _boxes(sheet.pdf).single;
    expect(width, closeTo(171.2, .05));
    expect(height, closeTo(54, .05));
    // The fold, dashed.
    expect(_drawing(sheet.pdf), contains('[3 3] 0 d'));
    expect(sheet.leftOff, isEmpty);
  });

  test("a child's card names whom to ring, and not where to meet", () async {
    final text = textIn(
      (await build([
        WalletCard(
          member: member(allergies: 'Penicillin', notes: 'Privates'),
          kind: WalletCardKind.child,
        ),
      ])).pdf,
    );

    for (final printed in ['Mia', '5550101', '5550102', '112']) {
      expect(text, contains(printed));
    }
    // Where the family gathers is nobody's business who finds a jacket.
    // Health data is asked for or absent, and the year stays in the app.
    for (final absent in [
      'Garageneinfahrt',
      'Sportplatz',
      'Erna',
      'Penicillin',
      'Privates',
      '2019',
      'Geboren',
      'Anschrift',
    ]) {
      expect(text, isNot(contains(absent)), reason: absent);
    }
  });

  test("an adult's card adds the outside contact and the places", () async {
    final text = textIn(
      (await build([
        WalletCard(
          member: member(birthYear: 1985),
          kind: WalletCardKind.adult,
          address: 'Beispielweg 12\n12345 Musterstadt',
          birthDate: '03.04.1985',
        ),
      ])).pdf,
    );

    for (final printed in [
      '5550101',
      'Erna',
      '0100',
      'Garageneinfahrt',
      'Sportplatz',
      'Beispielweg',
      'Musterstadt',
      '03.04.1985',
    ]) {
      expect(text, contains(printed));
    }
  });

  test(
    'health data only where it was asked for, and never the notes',
    () async {
      final card = member(allergies: 'Penicillin', notes: 'Privates');
      final text = textIn(
        (await build([
          WalletCard(
            member: card,
            kind: WalletCardKind.child,
            withHealth: true,
          ),
        ])).pdf,
      );
      expect(text, contains('Penicillin'));
      expect(text, isNot(contains('Privates')));
      expect(text, isNot(contains('2019')));
    },
  );

  test('long names and numbers wrap, and every part is on the card', () async {
    const name =
        'Maximiliane-Alexandra Friederike von Hohenstein-Wittelsbach '
        'Oberschlesinger';
    final sheet = await build([
      WalletCard(
        member: member(
          name: name,
          contacts:
              'Prof. Dr. Konstantin-Emanuel Hohenstein-Wittelsbach '
              '(Grossvater muetterlicherseits) · +49 (0) 1515 5550101-9988\n'
              'Donaudampfschifffahrtsgesellschaftskapitaenswitwenverein'
              'sgeschaeftsstelle · 0151 5550102',
        ),
        kind: WalletCardKind.adult,
      ),
    ]);

    final text = textIn(sheet.pdf);
    for (final part in name.split(' ')) {
      expect(text, contains(part));
    }
    // In one piece; brackets are escaped in a PDF.
    expect(
      _drawing(sheet.pdf),
      contains(r'(+49 \(0\) 1515 5550101-9988)'),
    );
    expect(text, contains('5550102'));
    // The long word is cut into pieces, none of which is lost.
    expect(text.replaceAll(' ', ''), contains('witwenvereinsgeschaeftsstelle'));
    expect(sheet.leftOff, isEmpty);
  });

  test(
    'what does not fit is said, on the card and to whoever prints',
    () async {
      final sheet = await build([
        WalletCard(
          member: member(name: 'Ben'),
          kind: WalletCardKind.child,
        ),
        WalletCard(
          member: member(
            name: 'Anna',
            medication: List.generate(150, (i) => 'Mittel $i 5 mg').join(', '),
            allergies: 'Penicillin',
          ),
          kind: WalletCardKind.adult,
          withHealth: true,
        ),
      ]);

      expect(sheet.leftOff.single.name, 'Anna');
      expect(sheet.leftOff.single.labels, ['Medikation']);
      final text = textIn(sheet.pdf);
      expect(text, contains('Platz:'));
      // The rest is there all the same, and so is what follows the long row.
      expect(text, contains('5550101'));
      expect(text, contains('Penicillin'));
      // All of a list or none of it: half of one reads like the whole.
      expect(text, isNot(contains('Mittel')));
    },
  );

  test('a number is never broken over two lines', () async {
    // Every width of what stands before it, so that the number meets the
    // edge of the card at each of its spaces. One of them is the no-break
    // space a copied number brings along; the bundled font would print
    // another character for it.
    for (var length = 1; length <= 45; length++) {
      final sheet = await build([
        WalletCard(
          member: member(contacts: '${'n' * length} · +49 151 555\u00a00101'),
          kind: WalletCardKind.child,
        ),
      ]);
      expect(
        _drawing(sheet.pdf),
        contains('(+49 151 555 0101)'),
        reason: 'after $length letters',
      );
    }
  });

  test('so is a name longer than a card', () async {
    final sheet = await build([
      WalletCard(
        member: member(name: List.filled(80, 'Langname').join(' ')),
        kind: WalletCardKind.child,
      ),
    ]);
    expect(sheet.leftOff.single.labels, ['Name']);
    expect(textIn(sheet.pdf), contains('Platz:'));
    expect(textIn(sheet.pdf), contains('5550101'));
  });

  test('nothing sticks out of a card, whatever is on it', () async {
    // Measured with the font that is printed with, at every length.
    final document = pw.Document();
    final font = pw.Font.ttf(
      File('assets/fonts/NotoSans-Regular.ttf')
          .readAsBytesSync()
          .buffer
          .asByteData(),
    );
    final theme = pw.ThemeData.withFont(base: font, bold: font);
    for (var words = 1; words <= 120; words += 7) {
      final card = fitCutCard(
        document: document,
        theme: theme,
        name: 'Mia Muster',
        rows: [
          (label: 'Anrufen', value: 'Jana Muster · 0151 5550101'),
          (label: 'Anschrift', value: List.filled(words, 'Wort').join(' ')),
          (label: 'Zuletzt', value: 'Ende'),
        ],
        nameLabel: 'Name',
        notice: _notAll,
      );
      expect(
        card.front.length + card.back.length + card.missing.length,
        3,
        reason: 'no row may vanish at $words words',
      );
      expect(card.notice == null, card.missing.isEmpty);
      addCutSheets(
        document,
        cards: [card],
        title: 'Karten',
        notes: const ['Hinweis'],
        scaleNote: 'Linie',
      );
    }
    expect(await document.save(), isNotEmpty);
  });

  test('nine people take two pages, four rows to a page', () async {
    final sheet = await build([
      for (var index = 0; index < 9; index++)
        WalletCard(
          member: member(name: 'Kind $index'),
          kind: WalletCardKind.child,
        ),
    ]);
    expect(_boxes(sheet.pdf), hasLength(9));
    expect(
      RegExp(
        '/MediaBox',
      ).allMatches(latin1.decode(sheet.pdf, allowInvalid: true)),
      hasLength(2),
    );
  });

  test('a year of birth decides what a card starts out as', () {
    final today = DateTime(2026, 12, 23);
    expect(defaultWalletCardKind(member(), today), WalletCardKind.child);
    expect(
      defaultWalletCardKind(member(birthYear: 1985), today),
      WalletCardKind.adult,
    );
    expect(
      defaultWalletCardKind(member(birthYear: null), today),
      WalletCardKind.adult,
    );
  });

  test('a card without a number is noticed', () {
    expect(walletCardHasNumber(member()), isTrue);
    expect(walletCardHasNumber(member(contacts: 'Jana Muster')), isFalse);
    expect(walletCardHasNumber(member(contacts: null)), isFalse);
  });
}

String _notAll(String missing) => 'Kein Platz: $missing';

String _speciesName(Object species) => 'Hund';
