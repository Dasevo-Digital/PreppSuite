import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/number_input.dart';

/// Prices and amounts as people type them (#245).
void main() {
  test('a decimal comma and a point both read', () {
    expect(readMoneyCents('12,50'), 1250);
    expect(readMoneyCents('12.50'), 1250);
    expect(readMoneyCents(' 3,5 '), 350);
    expect(readMoneyCents('0'), 0);
  });

  test('cents are rounded, not cut off', () {
    expect(readMoneyCents('0,295'), 30);
    expect(readMoneyCents('19,99'), 1999);
  });

  test('nothing infinite, negative or absurd gets through', () {
    for (final typed in [
      '',
      'zwölf',
      '1e400',
      'Infinity',
      '-Infinity',
      'NaN',
      '-5',
      '1.000,50',
    ]) {
      expect(readMoneyCents(typed), isNull, reason: typed);
    }
  });

  test('the ceiling is a billion, and inside an exact JSON number', () {
    expect(readMoneyCents('$maximumMoneyAmount'), maximumMoneyAmount * 100);
    expect(readMoneyCents('${maximumMoneyAmount + 1}'), isNull);
    expect(maximumMoneyAmount * 100, lessThan(1 << 53));
  });

  test('a figure for a field is written as its language writes it (#279)', () {
    expect(localiseDecimal('12.50', 'de'), '12,50');
    expect(localiseDecimal('1.5', 'es'), '1,5');
    expect(localiseDecimal('1.5', 'en'), '1.5');
    expect(localiseDecimal('30', 'de'), '30');
    // And it reads back as it was.
    expect(readMoneyCents(localiseDecimal('12.50', 'de')), 1250);
    expect(readNonNegativeNumber(localiseDecimal('1.5', 'de')), 1.5);
  });

  test('a figure filled in for typing over is rounded once, here (#284)', () {
    expect(fieldNumber(0.1 + 0.2, 'de'), '0,3');
    expect(fieldNumber(2, 'de'), '2');
    expect(fieldNumber(7 / 3, 'en'), '2.333');
    expect(fieldNumber(0.123456, 'es', decimals: 6), '0,123456');
    expect(readNonNegativeNumber(fieldNumber(1.25, 'de')), 1.25);
  });

  group('a thousands point in German or Spanish (#323)', () {
    test('is refused rather than read as a decimal', () {
      for (final typed in [
        '1.500',
        '12.000',
        '1.000.000',
        '1.500,5',
        '5.000',
      ]) {
        for (final language in ['de', 'es']) {
          expect(hasThousandsPoint(typed, language), isTrue, reason: typed);
          expect(
            readNonNegativeNumber(typed, localeName: language),
            isNull,
            reason: '$typed in $language',
          );
        }
      }
      expect(readMoneyCents('1.200', localeName: 'de'), isNull);
    });

    test('a decimal point that cannot be grouping still reads', () {
      for (final (typed, value) in [
        ('1.5', 1.5),
        ('1.25', 1.25),
        ('0.500', 0.5),
        ('1500', 1500.0),
        ('1,500', 1.5),
        ('12.5000', 12.5),
      ]) {
        expect(hasThousandsPoint(typed, 'de'), isFalse, reason: typed);
        expect(readNonNegativeNumber(typed, localeName: 'de'), value);
      }
      expect(readMoneyCents('12.50', localeName: 'de'), 1250);
    });

    test('in English a point is the decimal mark, as before', () {
      expect(hasThousandsPoint('1.500', 'en'), isFalse);
      expect(readNonNegativeNumber('1.500', localeName: 'en'), 1.5);
    });

    test('a figure from a file, with no language, is read as before', () {
      expect(readNonNegativeNumber('1.500'), 1.5);
    });

    test('what a form fills in never looks like one', () {
      for (final value in <double>[1.5, 1500, 0.703, 1500.25, 12000]) {
        final text = fieldNumber(value, 'de');
        expect(hasThousandsPoint(text, 'de'), isFalse, reason: text);
        expect(readNonNegativeNumber(text, localeName: 'de'), value);
      }
    });
  });

  test('a coordinate may be negative, and is finite (#323)', () {
    expect(readFiniteNumber('-33,8688'), -33.8688);
    expect(readFiniteNumber(' 48.137 '), 48.137);
    expect(readFiniteNumber('NaN'), isNull);
    expect(readFiniteNumber('Infinity'), isNull);
    expect(readFiniteNumber('Nord'), isNull);
  });
}
