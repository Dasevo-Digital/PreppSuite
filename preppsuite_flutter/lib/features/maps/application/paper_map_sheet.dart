/// The printed sheet around a drawn map (#529): places with their numbers,
/// scale, north and where the map is from.
library;

import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/pdf_blocks.dart';
import 'paper_map.dart';
import 'paper_map_drawing.dart';

/// Everything that is written on the sheet, in the reader's language.
class PaperMapWording {
  const PaperMapWording({
    required this.title,
    required this.createdOn,
    required this.places,
    required this.scale,
    required this.scaleBar,
    required this.credit,
  });

  final String title;
  final String createdOn;

  /// The legend, in the order of the numbers on the map.
  final List<String> places;

  /// "1:25,000, one centimetre is 250 metres" for a denominator. A sheet
  /// that is made smaller to fit the paper has another one than was asked
  /// for.
  final String Function(int denominator) scale;

  /// What stands at the beginning, the middle and the end of the bar.
  final (String, String, String) scaleBar;

  final String credit;
}

/// The sheet's own size in millimetres, borders not counted. It fits both
/// A4 and Letter with a centimetre around it: the map is drawn once,
/// before the print dialogue opens, and the dialogue may ask for either.
const paperMapSheetWidth = 190.0;
const paperMapSheetHeight = 259.0;

const _titleHeight = 11.0;
const _scaleHeight = 14.0;
const _creditHeight = 6.0;
const _placeHeight = 5.6;
const _border = 10.0;

/// The most places one sheet has numbers for.
const paperMapMaxPlaces = 20;

/// How high the map is with [places] in the legend, which has two columns.
double paperMapHeight(int places) =>
    paperMapSheetHeight -
    _titleHeight -
    _scaleHeight -
    _creditHeight -
    (places + 1) ~/ 2 * _placeHeight;

/// The PDF for one [format] of paper.
///
/// On paper smaller than the sheet, or turned on its side, the whole sheet
/// shrinks. The bar shrinks along and stays right; the ratio in figures is
/// worked out anew.
Future<Uint8List> buildPaperMapSheet({
  required PaperMapFrame frame,
  required PaperMapPicture picture,
  required List<PaperMapNumber> numbers,
  required PaperMapWording wording,
  PdfPageFormat format = PdfPageFormat.a4,
}) async {
  final font = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');

  // A roll of paper has no end, and a label printer no room.
  final paper =
      format.width.isFinite &&
          format.height.isFinite &&
          math.min(format.width, format.height) >= 90 * PdfPageFormat.mm
      ? format
      : PdfPageFormat.a4;
  final shrink = [
    1.0,
    (paper.width / PdfPageFormat.mm - 2 * _border) / paperMapSheetWidth,
    (paper.height / PdfPageFormat.mm - 2 * _border) / paperMapSheetHeight,
  ].reduce(math.min);
  final denominator = shrink == 1
      ? frame.scale.denominator
      : (frame.scale.denominator / shrink / 100).round() * 100;

  final sheet = _Sheet(
    paper: paper,
    shrink: shrink,
    font: font,
    picture: picture,
    widthMm: frame.widthMm,
    heightMm: frame.heightMm,
    numbers: numbers,
    bar: PaperScaleBar.on(frame.scale),
    title: pdfCell(wording.title),
    createdOn: wording.createdOn,
    places: [for (final place in wording.places) pdfCell(place)],
    scale: wording.scale(denominator),
    scaleBar: wording.scaleBar,
    credit: wording.credit,
  );
  // Four million pixels are compressed here; not on the isolate that draws
  // the screen.
  return Isolate.run(() => _compose(sheet));
}

/// What goes over to the other isolate: plain values only.
class _Sheet {
  const _Sheet({
    required this.paper,
    required this.shrink,
    required this.font,
    required this.picture,
    required this.widthMm,
    required this.heightMm,
    required this.numbers,
    required this.bar,
    required this.title,
    required this.createdOn,
    required this.places,
    required this.scale,
    required this.scaleBar,
    required this.credit,
  });

  final PdfPageFormat paper;
  final double shrink;
  final ByteData font;
  final PaperMapPicture picture;
  final double widthMm;
  final double heightMm;
  final List<PaperMapNumber> numbers;
  final PaperScaleBar bar;
  final String title;
  final String createdOn;
  final List<String> places;
  final String scale;
  final (String, String, String) scaleBar;
  final String credit;
}

Future<Uint8List> _compose(_Sheet sheet) {
  final mm = PdfPageFormat.mm * sheet.shrink;
  final font = pw.Font.ttf(sheet.font);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: font, bold: font),
  );
  final image = pw.ImageProxy(
    PdfImage(
      document.document,
      image: sheet.picture.rgb,
      width: sheet.picture.width,
      height: sheet.picture.height,
      alpha: false,
    ),
  );
  pw.TextStyle size(double points) =>
      pw.TextStyle(fontSize: points * sheet.shrink);

  pw.Widget disc(int number) => pw.Container(
    width: 5 * mm,
    height: 5 * mm,
    alignment: pw.Alignment.center,
    decoration: const pw.BoxDecoration(
      color: PdfColors.black,
      shape: pw.BoxShape.circle,
    ),
    child: pw.Text(
      '$number',
      style: size(number < 10 ? 9.5 : 8).copyWith(color: PdfColors.white),
    ),
  );

  pw.Widget place(int index) => pw.SizedBox(
    height: _placeHeight * mm,
    child: pw.Row(
      children: [
        disc(index + 1),
        pw.SizedBox(width: 2 * mm),
        pw.Expanded(
          child: pw.Text(
            sheet.places[index],
            style: size(9),
            maxLines: 1,
            overflow: pw.TextOverflow.clip,
          ),
        ),
        pw.SizedBox(width: 3 * mm),
      ],
    ),
  );

  final (from, middle, to) = sheet.scaleBar;
  final bar = pw.SizedBox(
    width: sheet.bar.lengthMm * mm,
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(
          height: 2 * mm,
          foregroundDecoration: pw.BoxDecoration(
            border: pw.Border.all(width: 0.6 * sheet.shrink),
          ),
          child: pw.Row(
            children: [
              for (var part = 0; part < 4; part++)
                pw.Expanded(
                  child: pw.Container(
                    height: 2 * mm,
                    color: part.isEven ? PdfColors.black : PdfColors.white,
                  ),
                ),
            ],
          ),
        ),
        pw.SizedBox(height: 0.8 * mm),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            // Equally wide on both sides, so the middle one stands in the
            // middle.
            pw.SizedBox(
              width: 16 * mm,
              child: pw.Text(from, style: size(8)),
            ),
            pw.Text(middle, style: size(8)),
            pw.SizedBox(
              width: 16 * mm,
              child: pw.Text(
                to,
                style: size(8),
                textAlign: pw.TextAlign.right,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  final map = pw.SizedBox(
    width: sheet.widthMm * mm,
    height: sheet.heightMm * mm,
    child: pw.Stack(
      children: [
        pw.Positioned.fill(child: pw.Image(image, fit: pw.BoxFit.fill)),
        pw.Positioned.fill(
          child: pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 0.6 * sheet.shrink),
            ),
          ),
        ),
        pw.Positioned(
          right: 3 * mm,
          top: 3 * mm,
          child: pw.Container(
            width: 11 * mm,
            height: 15 * mm,
            padding: pw.EdgeInsets.only(top: 0.6 * mm),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              border: pw.Border.all(width: 0.6 * sheet.shrink),
            ),
            child: pw.Column(
              children: [
                pw.Text('N', style: size(11)),
                // Drawn: the font has no arrow.
                pw.CustomPaint(
                  size: PdfPoint(6 * mm, 7.5 * mm),
                  painter: (canvas, area) => canvas
                    ..setFillColor(PdfColors.black)
                    ..moveTo(area.x / 2, area.y)
                    ..lineTo(area.x, 0)
                    ..lineTo(area.x / 2, area.y * 0.25)
                    ..lineTo(0, 0)
                    ..closePath()
                    ..fillPath(),
                ),
              ],
            ),
          ),
        ),
        // Over the north arrow: a place up there must not disappear.
        pw.Positioned.fill(
          child: pw.CustomPaint(
            painter: (canvas, area) {
              for (final number in sheet.numbers) {
                final spot = PdfPoint(
                  number.spot.x * mm,
                  area.y - number.spot.y * mm,
                );
                final at = PdfPoint(
                  number.disc.x * mm,
                  area.y - number.disc.y * mm,
                );
                if (number.isMoved) {
                  for (final (width, colour) in [
                    (1.4, PdfColors.white),
                    (0.5, PdfColors.black),
                  ]) {
                    canvas
                      ..setLineWidth(width * mm)
                      ..setStrokeColor(colour)
                      ..drawLine(spot.x, spot.y, at.x, at.y)
                      ..strokePath();
                  }
                  canvas
                    ..setFillColor(PdfColors.white)
                    ..drawEllipse(spot.x, spot.y, 1.2 * mm, 1.2 * mm)
                    ..fillPath()
                    ..setFillColor(PdfColors.black)
                    ..drawEllipse(spot.x, spot.y, 0.8 * mm, 0.8 * mm)
                    ..fillPath();
                }
                canvas
                  ..setFillColor(PdfColors.white)
                  ..drawEllipse(at.x, at.y, 3 * mm, 3 * mm)
                  ..fillPath();
              }
            },
          ),
        ),
        for (final number in sheet.numbers)
          pw.Positioned(
            left: (number.disc.x - 2.5) * mm,
            top: (number.disc.y - 2.5) * mm,
            child: disc(number.number),
          ),
      ],
    ),
  );

  document.addPage(
    pw.Page(
      pageFormat: sheet.paper.copyWith(
        marginTop: _border * PdfPageFormat.mm,
        marginBottom: 0,
        marginLeft: 0,
        marginRight: 0,
      ),
      build: (_) => pw.Align(
        alignment: pw.Alignment.topCenter,
        child: pw.SizedBox(
          width: paperMapSheetWidth * mm,
          child: pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.SizedBox(
                height: _titleHeight * mm,
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        sheet.title,
                        style: size(15),
                        maxLines: 1,
                        overflow: pw.TextOverflow.clip,
                      ),
                    ),
                    pw.SizedBox(width: 4 * mm),
                    pw.Padding(
                      padding: pw.EdgeInsets.only(top: 1.8 * mm),
                      child: pw.Text(sheet.createdOn, style: size(8)),
                    ),
                  ],
                ),
              ),
              pw.Center(child: map),
              pw.SizedBox(
                height: _scaleHeight * mm,
                child: pw.Padding(
                  padding: pw.EdgeInsets.only(top: 3 * mm),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      bar,
                      pw.SizedBox(width: 6 * mm),
                      pw.Expanded(child: pw.Text(sheet.scale, style: size(9))),
                    ],
                  ),
                ),
              ),
              for (var row = 0; row < sheet.places.length; row += 2)
                pw.Row(
                  children: [
                    pw.Expanded(child: place(row)),
                    pw.Expanded(
                      child: row + 1 < sheet.places.length
                          ? place(row + 1)
                          : pw.SizedBox(),
                    ),
                  ],
                ),
              pw.SizedBox(height: 1.5 * mm),
              pw.Text(sheet.credit, style: size(7)),
            ],
          ),
        ),
      ),
    ),
  );
  return document.save();
}
