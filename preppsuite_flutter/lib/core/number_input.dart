import 'dart:math' as math;

/// Household amounts must be finite and non-negative on every input path.
bool isNonNegativeFinite(double value) => value.isFinite && value >= 0;

/// A number as a household types it: a decimal comma or point, finite and
/// not negative. Null for anything else.
///
/// Give [localeName] wherever somebody types the figure into a field; a
/// figure in [localeName]'s words that [hasThousandsPoint] calls
/// ambiguous is refused then, and the field says why (#323). Without it,
/// for a file or a figure whose range settles the question, a point is
/// always the decimal mark.
double? readNonNegativeNumber(String raw, {String? localeName}) {
  if (localeName != null && hasThousandsPoint(raw, localeName)) return null;
  final value = _readDecimal(raw);
  return value != null && isNonNegativeFinite(value) ? value : null;
}

/// A finite number, negative ones included, with a decimal comma or
/// point: a coordinate.
///
/// No thousands rule here. A latitude lies between -90 and 90 and a
/// longitude between -180 and 180, so "48.137" can only be the decimal
/// it is, and refusing it would refuse what every map copies out.
double? readFiniteNumber(String raw) {
  final value = _readDecimal(raw);
  return value != null && value.isFinite ? value : null;
}

double? _readDecimal(String raw) =>
    double.tryParse(raw.trim().replaceAll(',', '.'));

/// Whether [raw] groups thousands with a point -- "1.500", "12.000",
/// "1.500,5" -- in a language that writes a decimal comma (#323).
///
/// A German or Spanish reader writes fifteen hundred so, and every field
/// reads a point as a decimal mark too, so it became 1.5: a load of
/// "1.500" Wh/h ran a thousand times as long as it would, "5.000" g of
/// gas was five grams, a "1.200" € possession was worth 1.20 €. Read the
/// other way, it would be just as wrong for somebody who typed 1.5 on an
/// English keyboard and a habit of three places. The figure says nothing
/// about which was meant, so it is refused with a hint rather than
/// guessed at. "1.5" and "1.25" are still decimals: grouping takes three
/// digits.
bool hasThousandsPoint(String raw, String localeName) =>
    !_writesDecimalPoint(localeName) && _thousandsPoint.hasMatch(raw.trim());

final _thousandsPoint = RegExp(r'^[1-9]\d{0,2}(\.\d{3})+(,\d*)?$');

/// Whether [localeName] writes a decimal point rather than a comma; the
/// same rule [localiseDecimal] writes by.
bool _writesDecimalPoint(String localeName) => localeName.startsWith('en');

/// [text], a number written with a decimal point, with the decimal comma
/// where the language of [localeName] writes one (#279): what goes into
/// a field the household types over. No thousands separator, which a
/// reader would take for a decimal point; [readNonNegativeNumber] reads
/// either mark back. The forms put "1.5" and "12.50" in front of a German
/// reader, who writes "1,5" and saw "1,5" everywhere else in the app.
String localiseDecimal(String text, String localeName) =>
    _writesDecimalPoint(localeName) ? text : text.replaceAll('.', ',');

/// [value] for a field to be typed over, in the words of
/// [localiseDecimal]: no decimals for a whole number, at most [decimals]
/// otherwise, so a quotient does not arrive as 0.30000000000000004.
///
/// The one place this is written (#284). The shopping list and the
/// consume dialog each had their own copy, and the CSV import had none:
/// its preview and its edit dialog showed "1.5" to a German reader.
String fieldNumber(double value, String localeName, {int decimals = 3}) {
  final scale = math.pow(10, decimals);
  final rounded = (value * scale).round() / scale;
  final text = rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : rounded.toString();
  return localiseDecimal(text, localeName);
}

/// The most a money field takes, in whole units of its currency.
///
/// A billion is more than any household spends on one thing, and in cents
/// it is far inside the range an `int` and a JSON number both hold
/// exactly, so neither a total nor the snapshot can lose a digit.
const maximumMoneyAmount = 1000000000;

/// A price or an amount as typed, in cents: with a decimal comma or a
/// point, finite, not negative and at most [maximumMoneyAmount]. Null
/// for anything else (#245).
///
/// The budget read its amount with `double.tryParse` alone, which takes
/// no comma, so "12,50" from a German keyboard was "not a number"; and
/// both money forms let "Infinity" or "1e400" through to a `round()`
/// that throws, which ended the save half way.
///
/// [localeName] as for [readNonNegativeNumber]: "1.200" in German is
/// refused, not read as 1.20 (#323).
int? readMoneyCents(String raw, {String? localeName}) {
  final value = readNonNegativeNumber(raw, localeName: localeName);
  if (value == null || value > maximumMoneyAmount) return null;
  return (value * 100).round();
}
