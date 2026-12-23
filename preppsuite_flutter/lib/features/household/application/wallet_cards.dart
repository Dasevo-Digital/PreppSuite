import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

import '../../../core/pdf_cut_sheet.dart';
import '../../../local_db/database.dart';
import 'card_people.dart';
import 'emergency_plan_report.dart';

/// Who a card is for: a child's says who to ring about the child, an
/// adult's also where the household meets.
enum WalletCardKind { child, adult }

/// What is on one person's card (#487).
///
/// [birthDate] and [address] are typed for this one print and are nowhere
/// else: not in the database, which has the year of birth on purpose and
/// no address at all, not in a draft and not in the settings.
class WalletCard {
  const WalletCard({
    required this.member,
    required this.kind,
    this.birthDate = '',
    this.address = '',
    this.withHealth = false,
  });

  final HouseholdMember member;
  final WalletCardKind kind;
  final String birthDate;
  final String address;

  /// Off unless somebody asks: a card in a jacket is found by strangers.
  final bool withHealth;
}

/// Up to this age a card starts out as a child's. The form offers the
/// other kind either way, and without a year of birth it is an adult's.
const walletCardChildAge = 14;

WalletCardKind defaultWalletCardKind(HouseholdMember member, DateTime today) =>
    switch (member.birthYear) {
      final year? when today.year - year <= walletCardChildAge =>
        WalletCardKind.child,
      _ => WalletCardKind.adult,
    };

/// Whether [card] would say whom to ring. Without that a child's card is a
/// name in a jacket, and the form says what is missing.
bool walletCardHasNumber(HouseholdMember member) => parseCardPeople(
  member.emergencyContact,
).any((person) => person.phone.trim().isNotEmpty);

class WalletCardStrings {
  const WalletCardStrings({
    required this.title,
    required this.notes,
    required this.scaleNote,
    required this.notAll,
    required this.name,
    required this.call,
    required this.outsideContact,
    required this.meetingNear,
    required this.meetingFar,
    required this.birthDate,
    required this.address,
    required this.emergencyCall,
    required this.fields,
  });

  final String title;

  /// How to print, cut and wear them, above the cards.
  final List<String> notes;
  final String scaleNote;

  /// On a card that could not hold everything: what is missing.
  final String Function(String missing) notAll;

  final String name;
  final String call;
  final String outsideContact;
  final String meetingNear;
  final String meetingFar;
  final String birthDate;
  final String address;

  /// "Notruf 112".
  final String emergencyCall;

  /// The labels of the health data, the same as on the A4 plan.
  final EmergencyCardFieldStrings fields;
}

/// The rows of [card] in the order they matter: numbers first, because a
/// card that runs out of room loses the end.
List<CutCardRow> walletCardRows(
  WalletCard card,
  WalletCardStrings strings, {
  HouseholdPlan? plan,
}) {
  final member = card.member;
  final adult = card.kind == WalletCardKind.adult;
  final rows = <CutCardRow>[];
  void add(String label, String? value) {
    if (value == null || value.trim().isEmpty) return;
    rows.add((label: label, value: value.trim()));
  }

  for (final person in parseCardPeople(member.emergencyContact)) {
    add(strings.call, person.line);
  }
  if (adult) {
    add(
      strings.outsideContact,
      [?plan?.contactName, ?plan?.contactPhone].join(' · '),
    );
  }
  add('', strings.emergencyCall);
  add(strings.birthDate, card.birthDate);
  // One line per line typed would cost a card three of its lines.
  add(
    strings.address,
    card.address
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .join(', '),
  );
  if (adult) {
    add(strings.meetingNear, plan?.meetingPointNear);
    add(strings.meetingFar, plan?.meetingPointFar);
  }
  if (card.withHealth) {
    // By the rule of the A4 cards, which leaves empty fields out; without
    // the year, the people already above, and the notes, which are
    // anything at all.
    rows.addAll(
      emergencyCardRows(
        member.copyWith(
          birthYear: const Value(null),
          emergencyContact: const Value(null),
          notes: const Value(null),
        ),
        strings.fields,
      ),
    );
  }
  return rows;
}

/// The sheet, and per name what found no room on its card.
typedef WalletCardSheet = ({
  Uint8List pdf,
  List<({String name, List<String> labels})> leftOff,
});

/// Sets the sheet of [cards]. In memory only: nothing of it is written to
/// a file by the app.
Future<WalletCardSheet> buildWalletCards({
  required List<WalletCard> cards,
  required WalletCardStrings strings,
  HouseholdPlan? plan,

  /// Overridden in tests, as in [EmergencyPlanReport.build].
  pw.Font? font,
}) async {
  font ??= pw.Font.ttf(
    await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
  );
  final theme = pw.ThemeData.withFont(base: font, bold: font);
  final document = pw.Document(theme: theme, title: strings.title);
  final fitted = [
    for (final card in cards)
      fitCutCard(
        document: document,
        theme: theme,
        name: card.member.name,
        rows: walletCardRows(card, strings, plan: plan),
        nameLabel: strings.name,
        notice: strings.notAll,
      ),
  ];
  addCutSheets(
    document,
    cards: fitted,
    title: strings.title,
    notes: strings.notes,
    scaleNote: strings.scaleNote,
  );
  return (
    pdf: await document.save(),
    leftOff: [
      for (final (index, card) in fitted.indexed)
        if (card.missing.isNotEmpty)
          (name: cards[index].member.name, labels: card.missing),
    ],
  );
}
