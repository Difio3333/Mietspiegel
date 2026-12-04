/// Writes a calculation to a PDF and reads it back.
///
/// The answers are stored as base64url-encoded JSON in the PDF's "Keywords"
/// field, so the file can be reopened. The visible pages are never parsed.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:mietspiegel_engine/mietspiegel_engine.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'answers.dart';
import 'steps.dart';
import 'texts.dart';

const _marker = 'mietcheck-answers:';

Future<Uint8List> buildPdf({
  required MietspiegelResult result,
  required Answers answers,
  required List<StepDef> steps,
  required ByteData regularFont,
  required ByteData boldFont,
  required DateTime created,
}) {
  final r = result;
  final doc = pw.Document(
    title: 'Mietspiegel Check München',
    creator: 'Mietspiegel Check',
    keywords: '$_marker${base64Url.encode(utf8.encode(jsonEncode(answers.toJson())))}',
    theme: pw.ThemeData.withFont(base: pw.Font.ttf(regularFont), bold: pw.Font.ttf(boldFont)),
  );

  const bold = pw.FontWeight.bold;
  pw.Widget cell(String text, {bool isBold = false, bool right = false}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 3),
        child: pw.Text(text,
            textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
            style: pw.TextStyle(fontSize: 9, fontWeight: isBold ? bold : null)),
      );
  String money(int? cents) => cents == null ? '' : formatCents(cents);
  pw.TableRow row(String question, String answer, int? perM2, int? monthly,
          {bool isBold = false}) =>
      pw.TableRow(children: [
        cell(question, isBold: isBold),
        cell(answer, isBold: isBold),
        cell(money(perM2), isBold: isBold, right: true),
        cell(money(monthly), isBold: isBold, right: true),
      ]);
  pw.TableRow lineRow(String question, AnswerLine line, {bool isBold = false}) =>
      row(question, line.label, line.perM2Cents, line.monthly(r.areaHundredths),
          isBold: isBold);
  pw.TableRow sum(String label, int cents) =>
      row(label, '', cents, AnswerLine(label, cents).monthly(r.areaHundredths), isBold: true);
  List<pw.Widget> section(String title, String first, String second, List<pw.TableRow> rows) => [
        pw.SizedBox(height: 12),
        pw.Text(title, style: pw.TextStyle(fontSize: 12, fontWeight: bold)),
        pw.SizedBox(height: 4),
        pw.Table(
          columnWidths: {
            0: pw.FlexColumnWidth(second.isEmpty ? 8 : 4),
            1: pw.FlexColumnWidth(second.isEmpty ? 0.5 : 4.5),
            2: const pw.FlexColumnWidth(1.6),
            3: const pw.FlexColumnWidth(1.9),
          },
          border: const pw.TableBorder(
              horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
              bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
          children: [
            pw.TableRow(repeat: true, children: [
              cell(first, isBold: true),
              cell(second, isBold: true),
              cell('€/m²/Monat', isBold: true, right: true),
              cell('€/Monat', isBold: true, right: true),
            ]),
            ...rows,
          ],
        ),
      ];

  List<AnswerLine> linesOf(String id) => steps.firstWhere((s) => s.id == id).answer(answers);
  final net = r.basePriceCents + r.surchargesCents - r.deductionsCents;
  final netMonthly = AnswerLine('', net).monthly(r.areaHundredths)!;

  String two(int n) => n.toString().padLeft(2, '0');
  final date = '${two(created.day)}.${two(created.month)}.${created.year} '
      '${two(created.hour)}:${two(created.minute)}';

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(40),
    header: (context) => pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text('Mietspiegel Check München', style: const pw.TextStyle(fontSize: 9)),
        pw.Text('Seite ${context.pageNumber} von ${context.pagesCount}   $date',
            style: const pw.TextStyle(fontSize: 9)),
      ],
    ),
    build: (context) => [
      pw.SizedBox(height: 8),
      pw.Text('Ortsübliche Vergleichsmiete', style: pw.TextStyle(fontSize: 16, fontWeight: bold)),
      pw.Text('Berechnet nach dem ${answers.data.title}',
          style: const pw.TextStyle(fontSize: 10)),
      ...section('Ergebnis', '', '', [
        lineRow('Grundpreis', AnswerLine('', r.basePriceCents)),
        lineRow('Summe Zuschläge', AnswerLine('', r.surchargesCents)),
        lineRow('Summe Abschläge', AnswerLine('', -r.deductionsCents)),
        if (r.operatingCostsCents != 0)
          row('Enthaltene Betriebskosten', '', r.operatingCostsCents,
              r.averageMonthlyCents - netMonthly),
        row('Durchschnittliche ortsübliche Miete', '', r.averageCents, r.averageMonthlyCents,
            isBold: true),
        row('Untergrenze der Spanne', '', r.rangeLowCents, r.rangeLowMonthlyCents),
        row('Obergrenze der Spanne', '', r.rangeHighCents, r.rangeHighMonthlyCents),
        if (r.deviationsRequestedCents != 0)
          row('Mit begründeten Abweichungen', '', r.withDeviationsCents,
              r.withDeviationsMonthlyCents,
              isBold: true),
      ]),
      ...section('Benutzereingaben', 'Frage', 'Antwort', [
        for (final s in steps)
          if (!ownSectionSteps.contains(s.id))
            for (final (i, line) in s.answer(answers).indexed) lineRow(i == 0 ? s.title : '', line),
        sum('Summe Zuschläge', r.surchargesCents),
        sum('Summe Abschläge', -r.deductionsCents),
      ]),
      ...section('Begründete Abweichungen', 'Angabe', '', [
        for (final line in linesOf('abweichungen'))
          row(line.label, '', line.perM2Cents, line.monthly(r.areaHundredths)),
        sum('Summe der begründeten Abweichungen', r.deviationsRequestedCents),
        if (r.deviationsClamped) sum('Auf die Spanne begrenzt', r.deviationsAppliedCents),
      ]),
      ...section('Betriebskosten', 'Angabe', '', [
        for (final line in linesOf('betriebskosten'))
          row(line.label, '', line.perM2Cents, line.monthly(r.areaHundredths)),
      ]),
      pw.SizedBox(height: 12),
      pw.Text(
          '$disclaimer Dies ist kein Dokument der Landeshauptstadt München. '
          'Diese Datei kann in der App Mietspiegel Check wieder geöffnet und bearbeitet werden.',
          style: const pw.TextStyle(fontSize: 8)),
    ],
  ));
  return doc.save();
}

/// The answers stored in a PDF made by [buildPdf], for [Answers.loadJson].
/// Throws a [FormatException] for any other file.
Object? readAnswers(Uint8List bytes) {
  final match = RegExp('$_marker([A-Za-z0-9_=-]+)').firstMatch(latin1.decode(bytes));
  if (match == null) throw const FormatException('No Mietspiegel Check answers in this file');
  return jsonDecode(utf8.decode(base64Url.decode(match[1]!)));
}
