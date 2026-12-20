import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/calculation_record.dart';

class PdfReportService {
  static Future<Uint8List> buildLabReportPdf({
    required String reportTitle,
    required String analystName,
    required List<CalculationRecord> records,
  }) async {
    final doc = pw.Document();
    final now = DateTime.now();
    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'DIZZZY Chemistry Lab Report',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blueGrey900,
                  ),
                ),
                pw.Text(
                  dateStr,
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              reportTitle.trim().isEmpty
                  ? 'Analytical & Physical Chemistry Calculations'
                  : reportTitle.trim(),
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue800,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              'Analyst / Student: ${analystName.trim().isEmpty ? 'N/A' : analystName.trim()}  •  Records: ${records.length}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
            ),
            pw.Divider(height: 16, thickness: 1, color: PdfColors.grey400),
          ],
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.blueGrey800,
            ),
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellPadding: const pw.EdgeInsets.all(6),
            columnWidths: const {
              0: pw.FlexColumnWidth(1.3),
              1: pw.FlexColumnWidth(1.3),
              2: pw.FlexColumnWidth(1.8),
              3: pw.FlexColumnWidth(1.6),
            },
            headers: const [
              'Calculator',
              'Formula',
              'Inputs',
              'Result',
            ],
            data: records.map((r) {
              return [
                r.calculatorType,
                r.formulaLatex.isEmpty ? '-' : r.formulaLatex,
                r.inputsSummary,
                r.resultSummary,
              ];
            }).toList(),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static Future<void> previewAndShare({
    required String reportTitle,
    required String analystName,
    required List<CalculationRecord> records,
  }) async {
    final bytes = await buildLabReportPdf(
      reportTitle: reportTitle,
      analystName: analystName,
      records: records,
    );
    await Printing.layoutPdf(
      name: 'dizzzy_chemistry_lab_report.pdf',
      onLayout: (_) async => bytes,
    );
  }
}