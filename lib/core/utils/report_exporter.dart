import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'analytics_store.dart';

/// Builds the Profit & Loss report as a PDF and (on request) as a CSV file.
///
/// The PDF is generated fully offline with the `pdf` package and shown with
/// the `printing` package, which gives the farmer an in-app preview plus
/// print/share options. The CSV is written to the app documents folder so it
/// can be copied out to a computer later. Nothing needs the internet.
class ReportExporter {
  /// English labels are always used inside the PDF/CSV so the file reads the
  /// same on any device and prints cleanly regardless of the app language.
  static const String _reportTitle = 'CropBook - Profit & Loss Report';

  static String _money(num n) {
    final neg = n < 0;
    final s = n.abs().toStringAsFixed(0);
    if (s.length <= 3) return '${neg ? '-' : ''}$s';
    final last3 = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final b = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i) % 2 == 0) b.write(',');
      b.write(rest[i]);
    }
    return '${neg ? '-' : ''}$b,$last3';
  }

  static String _generatedStamp() {
    final d = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}-${two(d.month)}-${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  static Future<Uint8List> buildPdf({
    required String periodLabel,
    required double income,
    required double expense,
    required List<MonthTotals> months,
    required List<CropProfit> byCrop,
    String? farmName,
  }) async {
    final profit = income - expense;
    final doc = pw.Document();
    const green = PdfColor.fromInt(0xFF2E7D32);
    const grey = PdfColor.fromInt(0xFF666666);

    pw.Widget stat(String label, String value, PdfColor color) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            pw.SizedBox(height: 2),
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold, color: color)),
          ],
        );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(_reportTitle,
                  style: pw.TextStyle(
                      fontSize: 18, fontWeight: pw.FontWeight.bold, color: green)),
              pw.Text('CropBook',
                  style: pw.TextStyle(
                      fontSize: 12, fontWeight: pw.FontWeight.bold, color: grey)),
            ],
          ),
          pw.SizedBox(height: 4),
          if (farmName != null && farmName.trim().isNotEmpty)
            pw.Text(farmName.trim(),
                style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
          pw.Text('Period: $periodLabel',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          pw.Text('Generated: ${_generatedStamp()}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          pw.Divider(color: green),
          pw.SizedBox(height: 6),

          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              stat('Income', 'Rs ${_money(income)}', green),
              stat('Expense', 'Rs ${_money(expense)}', const PdfColor.fromInt(0xFFD32F2F)),
              stat('Net profit', 'Rs ${_money(profit)}',
                  profit >= 0 ? green : const PdfColor.fromInt(0xFFD32F2F)),
            ],
          ),
          pw.SizedBox(height: 18),

          pw.Text('Monthly income vs expense',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          if (months.isEmpty)
            pw.Text('No monthly data recorded.',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700))
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Month', 'Income (Rs)', 'Expense (Rs)'],
              headerStyle: pw.TextStyle(
                  fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: green),
              cellStyle: const pw.TextStyle(fontSize: 10),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.AlignmentDirectional.centerEnd,
                2: pw.AlignmentDirectional.centerEnd,
              },
              data: months
                  .map((m) => [m.label, _money(m.income), _money(m.expense)])
                  .toList(),
            ),
          pw.SizedBox(height: 18),

          pw.Text('Profit by crop',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          if (byCrop.isEmpty)
            pw.Text('No crop records yet.',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700))
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Crop', 'Income (Rs)', 'Cost (Rs)', 'Profit (Rs)'],
              headerStyle: pw.TextStyle(
                  fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: green),
              cellStyle: const pw.TextStyle(fontSize: 10),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.AlignmentDirectional.centerEnd,
                2: pw.AlignmentDirectional.centerEnd,
                3: pw.AlignmentDirectional.centerEnd,
              },
              data: byCrop
                  .map((c) => [
                        c.crop,
                        _money(c.income),
                        _money(c.cost),
                        _money(c.profit),
                      ])
                  .toList(),
            ),
          pw.SizedBox(height: 18),
          pw.Divider(color: grey),
          pw.Text(
            'Figures are based on the records saved in the app. '
            'Pending sales are counted only for the amount already received.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ],
      ),
    );

    return doc.save();
  }

  /// Opens the in-app print/preview sheet for the report PDF.
  static Future<void> sharePdf({
    required String periodLabel,
    required double income,
    required double expense,
    required List<MonthTotals> months,
    required List<CropProfit> byCrop,
    String? farmName,
  }) async {
    final bytes = await buildPdf(
      periodLabel: periodLabel,
      income: income,
      expense: expense,
      months: months,
      byCrop: byCrop,
      farmName: farmName,
    );
    await Printing.layoutPdf(
      onLayout: (format) async => bytes,
      name: 'cropbook_profit_loss',
    );
  }

  /// Writes a CSV version of the report and returns the saved file path.
  static Future<String> saveCsv({
    required String periodLabel,
    required double income,
    required double expense,
    required List<MonthTotals> months,
    required List<CropProfit> byCrop,
    String? farmName,
  }) async {
    final profit = income - expense;
    final b = StringBuffer();

    String esc(String v) =>
        v.contains(',') || v.contains('"') || v.contains('\n')
            ? '"${v.replaceAll('"', '""')}"'
            : v;

    // Money values contain thousands separators (e.g. "1,00,000"), so they
    // must be quoted too — otherwise the CSV columns shift in a spreadsheet.
    String money(num n) => esc(_money(n));

    b.writeln(_reportTitle);
    if (farmName != null && farmName.trim().isNotEmpty) {
      b.writeln('Farm,${esc(farmName.trim())}');
    }
    b.writeln('Period,${esc(periodLabel)}');
    b.writeln('Generated,${_generatedStamp()}');
    b.writeln();
    b.writeln('Summary');
    b.writeln('Income,${money(income)}');
    b.writeln('Expense,${money(expense)}');
    b.writeln('Net profit,${money(profit)}');
    b.writeln();
    b.writeln('Monthly income vs expense');
    b.writeln('Month,Income,Expense');
    for (final m in months) {
      b.writeln('${esc(m.label)},${money(m.income)},${money(m.expense)}');
    }
    b.writeln();
    b.writeln('Profit by crop');
    b.writeln('Crop,Income,Cost,Profit');
    for (final c in byCrop) {
      b.writeln('${esc(c.crop)},${money(c.income)},${money(c.cost)},${money(c.profit)}');
    }

    final dir = await getApplicationDocumentsDirectory();
    final reports = Directory('${dir.path}${Platform.pathSeparator}reports');
    if (!await reports.exists()) {
      await reports.create(recursive: true);
    }
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File(
        '${reports.path}${Platform.pathSeparator}cropbook_report_$stamp.csv');
    await file.writeAsString(b.toString());
    return file.path;
  }
}

