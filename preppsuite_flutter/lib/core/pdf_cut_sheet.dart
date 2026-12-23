/// Cards on a sheet of A4 at their exact size, to be cut out (#487).
///
/// The sheet knows sizes, lines and what fits, and nothing about what the
/// cards say, so that another sheet to cut out -- the one for the
/// emergency box (#449) -- can use the same lines, the same check and the
/// same rule that nothing is cut off unnoticed.
library;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// A bank card: ISO/IEC 7810 ID-1, 85.6 × 54 mm (53.98 exactly).
const creditCardSize = PdfPoint(
  85.6 * PdfPageFormat.mm,
  54 * PdfPageFormat.mm,
);

/// The line on the sheet that says whether it was printed at 100 %.
const cutSheetScaleLength = 5 * PdfPageFormat.cm;

/// One thing a card says. Never split across the two sides of a card, and
/// a label that repeats the one above it is printed once.
typedef CutCardRow = ({String label, String value});

/// A card as it will be printed: what stands on which side at which size,
/// and what found no room.
class FittedCard {
  const FittedCard({
    required this.name,
    required this.fontSize,
    required this.front,
    this.back = const [],
    this.missing = const [],
    this.notice,
  });

  /// Cut with an ellipsis where it was longer than a card, and then named
  /// in [missing].
  final String name;

  final double fontSize;
  final List<CutCardRow> front;

  /// Empty for a card with one printed side.
  final List<CutCardRow> back;

  /// The labels of what had no room on either side at the smallest size.
  /// Whoever prints is told before the paper is, and the card itself
  /// carries [notice].
  final List<String> missing;

  /// Printed on the card when something is [missing], else null.
  final String? notice;

  bool get folded => back.isNotEmpty || notice != null;
}

const _padding = 3.5 * PdfPageFormat.mm;

const _largest = 9.0;

/// The smallest type on a card. Below it nobody reads it in the dark.
const _smallest = 6.5;

/// One printed side is easier to laminate and to read, but only as long as
/// the type stays this large.
const _smallestOnOneSide = 8.0;

/// Works out how [rows] fit on a card of [size], under [name].
///
/// First on one side, then on two -- the card is folded down its middle --
/// with the type as large as it goes. Measured, not estimated: a guess too
/// high would cut off the end of a telephone number, and the paper would
/// not show it.
///
/// A row that fits nowhere is left off as a whole. Half a list of
/// medicines reads like all of it, so the card says by [notice] what is
/// missing instead.
FittedCard fitCutCard({
  required pw.Document document,
  required pw.ThemeData theme,
  required String name,
  required List<CutCardRow> rows,
  required String nameLabel,
  required String Function(String missing) notice,
  PdfPoint size = creditCardSize,
}) {
  final context = pw.Context(document: document.document).inheritFrom(theme);
  final width = size.x - 2 * _padding;
  // A hair less than the card, for what rounding adds.
  final height = size.y - 2 * _padding - .5;

  double heightOf(pw.Widget widget) => pw.Widget.measure(
    widget,
    context: context,
    constraints: pw.BoxConstraints(maxWidth: width),
  ).y;

  // The name has at most half of the front, and is cut only where it has
  // more than that at the smallest size.
  bool nameFits(String text, double type) =>
      heightOf(_name(text, type)) <= height / 2;
  final (title, shortened) = _fitName(
    name.trim(),
    (text) => nameFits(text, _smallest),
  );

  /// The rows that fit under the name on one side, in order, and the rest.
  /// With [skip] a row without room makes way for the next.
  (List<CutCardRow>, List<CutCardRow>) fill(
    List<CutCardRow> rows,
    double fontSize, {
    bool back = false,
    bool skip = false,
    double reserved = 0,
  }) {
    var used =
        heightOf(back ? _backName(title, fontSize) : _name(title, fontSize)) +
        reserved;
    final placed = <CutCardRow>[];
    final rest = <CutCardRow>[];
    for (final (index, row) in rows.indexed) {
      final needed = heightOf(_row(row, fontSize, after: placed.lastOrNull));
      if (used + needed <= height) {
        used += needed;
        placed.add(row);
      } else if (skip) {
        rest.add(row);
      } else {
        return (placed, rows.sublist(index));
      }
    }
    return (placed, rest);
  }

  if (!shortened) {
    for (var type = _largest; type >= _smallestOnOneSide; type -= .5) {
      if (!nameFits(title, type)) continue;
      final (front, rest) = fill(rows, type);
      if (rest.isEmpty) {
        return FittedCard(name: title, fontSize: type, front: front);
      }
    }
  }
  // Two sides, and from the second time round without the rows that had no
  // room the time before: once one is left off, the others may be large
  // again, and the notice that names it needs room too.
  var kept = rows;
  var missing = [if (shortened) nameLabel];
  var leftOff = <CutCardRow>[];
  FittedCard card(
    double type,
    List<CutCardRow> front,
    List<CutCardRow> back,
    String? text,
  ) => FittedCard(
    name: title,
    fontSize: type,
    front: front,
    back: back,
    missing: missing,
    notice: text,
  );
  while (true) {
    final text = missing.isEmpty ? null : notice(missing.join(', '));
    double reserved(double type) =>
        text == null ? 0 : heightOf(_notice(text, type));
    for (var type = _largest; type >= _smallest; type -= .5) {
      if (!nameFits(title, type)) continue;
      final (front, rest) = fill(kept, type);
      final (back, left) = fill(
        rest,
        type,
        back: true,
        reserved: reserved(type),
      );
      if (left.isEmpty) return card(type, front, back, text);
    }
    // At the smallest size out of order as well, before anything is lost.
    final (front, rest) = fill(kept, _smallest, skip: true);
    final (back, left) = fill(
      rest,
      _smallest,
      back: true,
      skip: true,
      reserved: reserved(_smallest),
    );
    if (left.isEmpty) return card(_smallest, front, back, text);
    // Each round takes at least one row away, so this ends.
    leftOff = [...leftOff, ...left];
    kept = [
      for (final row in kept)
        if (!left.contains(row)) row,
    ];
    missing = {
      if (shortened) nameLabel,
      for (final row in leftOff) row.label.isEmpty ? row.value : row.label,
    }.toList();
  }
}

/// [name], or as much of it as [fits], with an ellipsis where it was cut.
(String, bool) _fitName(String name, bool Function(String) fits) {
  if (fits(name)) return (name, false);
  final characters = name.runes.toList();
  var low = 0;
  var high = characters.length;
  while (low + 1 < high) {
    final middle = (low + high) ~/ 2;
    if (fits('${String.fromCharCodes(characters.take(middle))}…')) {
      low = middle;
    } else {
      high = middle;
    }
  }
  return ('${String.fromCharCodes(characters.take(low)).trimRight()}…', true);
}

pw.Widget _name(String name, double fontSize) => pw.Padding(
  padding: const pw.EdgeInsets.only(bottom: 3),
  child: pw.Text(name, style: pw.TextStyle(fontSize: fontSize + 3.5)),
);

/// Smaller on the back, and there at all because a card can come apart.
pw.Widget _backName(String name, double fontSize) => pw.Padding(
  padding: const pw.EdgeInsets.only(bottom: 2),
  child: pw.Text(
    name,
    style: pw.TextStyle(fontSize: fontSize, color: PdfColors.grey700),
  ),
);

/// A telephone number, as people write them: "0151 555 01 01",
/// "+49 (0) 201 / 555-0100".
final _number = RegExp(r'[+(]?\d[\d\s()/-]{4,}\d');

final _space = RegExp(r'\s');

/// Where a line may break: at spaces, but not inside a number. Broken after
/// the area code it is read as two, or dialled as half.
///
/// The spaces inside are ordinary ones, also where a copied number brought
/// no-break spaces along: the library prints those as another character.
List<String> _words(String line) {
  final words = [''];
  line.splitMapJoin(
    _number,
    onMatch: (match) {
      words.last += match.group(0)!.replaceAll(_space, ' ');
      return '';
    },
    onNonMatch: (text) {
      final parts = text.split(_space);
      words.last += parts.first;
      words.addAll(parts.skip(1));
      return '';
    },
  );
  return words;
}

pw.Widget _row(CutCardRow row, double fontSize, {CutCardRow? after}) {
  final style = pw.TextStyle(fontSize: fontSize);
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 1.5),
    child: pw.RichText(
      lineSplitter: _words,
      text: pw.TextSpan(
        style: style,
        children: [
          if (row.label.isNotEmpty && row.label != after?.label)
            pw.TextSpan(
              text: '${row.label}: ',
              style: pw.TextStyle(
                fontSize: fontSize - 1,
                color: PdfColors.grey700,
              ),
            ),
          pw.TextSpan(text: row.value),
        ],
      ),
    ),
  );
}

/// [rows] as one side shows them.
List<pw.Widget> _rows(List<CutCardRow> rows, double fontSize) => [
  for (final (index, row) in rows.indexed)
    _row(row, fontSize, after: index == 0 ? null : rows[index - 1]),
];

pw.Widget _notice(String text, double fontSize) => pw.Text(
  text,
  style: pw.TextStyle(fontSize: fontSize, color: PdfColors.red900),
);

/// Adds pages of A4 with [cards] on them, two sides next to each other and
/// four rows to a page, under [title], [notes] and the line to check the
/// scale by. A card with a back takes a whole row and is folded; two
/// without one share a row.
void addCutSheets(
  pw.Document document, {
  required List<FittedCard> cards,
  required String title,
  required List<String> notes,
  required String scaleNote,
  PdfPoint size = creditCardSize,
}) {
  const rowsPerPage = 4;
  final rows = <List<FittedCard>>[];
  int? open;
  for (final card in cards) {
    if (!card.folded && open != null) {
      rows[open].add(card);
      open = null;
    } else {
      rows.add([card]);
      if (!card.folded) open = rows.length - 1;
    }
  }

  for (var start = 0; start < rows.length; start += rowsPerPage) {
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.symmetric(
          horizontal: (PdfPageFormat.a4.width - 2 * size.x) / 2,
          vertical: 11 * PdfPageFormat.mm,
        ),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(title, style: const pw.TextStyle(fontSize: 13)),
            pw.SizedBox(height: 3),
            for (final note in notes)
              pw.Text(note, style: const pw.TextStyle(fontSize: 8.5)),
            pw.SizedBox(height: 6),
            pw.Row(
              children: [
                _scaleLine(),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: pw.Text(
                    scaleNote,
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 14),
            for (final row in rows.skip(start).take(rowsPerPage))
              pw.Row(
                children: [
                  for (final card in row) _card(card, size),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

pw.Widget _scaleLine() => pw.CustomPaint(
  size: const PdfPoint(cutSheetScaleLength, 6),
  painter: (canvas, size) => canvas
    ..setStrokeColor(PdfColors.black)
    ..setLineWidth(.6)
    ..drawLine(0, 3, size.x, 3)
    ..drawLine(0, 0, 0, 6)
    ..drawLine(size.x, 0, size.x, 6)
    ..strokePath(),
);

/// A card with its cutting line, and with the fold where it has a back.
pw.Widget _card(FittedCard card, PdfPoint size) {
  pw.Widget side(List<pw.Widget> children) => pw.SizedBox(
    width: size.x,
    height: size.y,
    child: pw.Padding(
      padding: const pw.EdgeInsets.all(_padding),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: children,
      ),
    ),
  );

  final width = card.folded ? 2 * size.x : size.x;
  return pw.CustomPaint(
    size: PdfPoint(width, size.y),
    foregroundPainter: (canvas, _) {
      canvas
        ..setStrokeColor(PdfColors.grey700)
        ..setLineWidth(.5)
        ..drawRect(0, 0, width, size.y)
        ..strokePath();
      if (!card.folded) return;
      canvas
        ..setLineDashPattern([3, 3])
        ..drawLine(size.x, 0, size.x, size.y)
        ..strokePath()
        ..setLineDashPattern();
    },
    child: pw.Row(
      children: [
        side([
          _name(card.name, card.fontSize),
          ..._rows(card.front, card.fontSize),
        ]),
        if (card.folded)
          side([
            _backName(card.name, card.fontSize),
            ..._rows(card.back, card.fontSize),
            if (card.notice case final notice?) _notice(notice, card.fontSize),
          ]),
      ],
    ),
  );
}
