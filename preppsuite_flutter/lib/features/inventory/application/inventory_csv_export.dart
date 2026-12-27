import 'package:csv/csv.dart';

import '../../../local_db/database.dart';
import 'stock_today.dart';

/// Column headers written by the export.
///
/// Every one of these is a header the importer recognizes (see the
/// `_...Headers` sets in `inventory_csv_import.dart`), which is the whole
/// point: an export nobody can read back in is not a way out of the app,
/// it is a screenshot. `inventory_csv_export_test` holds that round trip
/// in place.
const inventoryCsvHeaders = [
  'name',
  'category',
  'quantity',
  'unit',
  'storageLocation',
  'expirationDate',
  'minQuantity',
  'notes',
];

/// Semicolon, because a comma-separated file opens as a single column in a
/// German Excel — and someone exporting their supplies is usually about to
/// open them in a spreadsheet. The importer accepts either.
const inventoryCsvFieldDelimiter = ';';

/// Writes [items] as CSV.
///
/// Numbers use a decimal point rather than a comma: with a semicolon as
/// the field separator both would parse, but a point cannot be mistaken
/// for a separator by anything else that reads the file. Dates are written
/// as `YYYY-MM-DD`, the one format that sorts correctly as text and is
/// unambiguous between German and US readings.
///
/// The quantity is what is on the shelf on the day of [now] (#272). For
/// a pack of medicine in daily use that is less than its count, and the
/// file has no column for the day it was counted: the count alone, read
/// back or opened in a spreadsheet, would be the tablets taken since
/// counted again.
String buildInventoryCsv(List<InventoryItem> items, {DateTime? now}) {
  final rows = <List<String>>[
    inventoryCsvHeaders,
    for (final item in items)
      if (item.deletedAt == null)
        [
          escapeCsvText(item.name),
          escapeCsvText(item.category),
          _number(stockToday(item, now: now)),
          escapeCsvText(item.unit),
          escapeCsvText(item.storageLocation),
          _date(item.expirationDate),
          item.minQuantity == null ? '' : _number(item.minQuantity!),
          escapeCsvText(item.notes ?? ''),
        ],
  ];

  // Excel preset: semicolon-separated with a byte-order mark, so a German
  // Excel opens the file in columns and shows umlauts correctly instead of
  // mojibake. The importer reads it back either way.
  return Csv.excel().encode(rows);
}

/// [text] as a cell that a spreadsheet shows instead of calculating (#522).
///
/// Excel and LibreOffice take a cell beginning with `=`, `+`, `-` or `@`
/// for a formula, quoted or not, and one behind a tab or a carriage return
/// becomes one as soon as something trims the cell. "- für die Katze" came
/// out as an error, and a product name from Open Food Facts, which anybody
/// can edit, could hold a formula that sends other cells somewhere. An
/// apostrophe in front makes it text. Not for the numbers: they are ours,
/// and have to stay numbers.
///
/// A text that already looks like that, `'=x`, gets another apostrophe, so
/// that [unescapeCsvText] gives back exactly what went in.
String escapeCsvText(String text) =>
    _readsAsFormula.hasMatch(text) ? "'$text" : text;

/// Takes the apostrophe of [escapeCsvText] off again, and no other: a name
/// like `'s Hertogenbosch` keeps its own.
String unescapeCsvText(String cell) =>
    cell.startsWith("'") && _readsAsFormula.hasMatch(cell)
    ? cell.substring(1)
    : cell;

/// A formula, or one behind apostrophes.
final _readsAsFormula = RegExp(r"^'*[=+\-@\t\r]");

/// Drops the pointless `.0` on whole numbers — "6" rather than "6.0" is
/// what someone typed in and what they expect to see again.
String _number(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toString();

String _date(DateTime? value) {
  if (value == null) return '';
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}
