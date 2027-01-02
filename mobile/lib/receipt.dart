import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'api.dart';

/// Generates and opens the share/save sheet for a course bill or paid receipt PDF,
/// matching src/receipt.js visually.
Future<void> downloadBillPdf(
  Map<String, dynamic> course,
  Map<String, dynamic> school,
) async {
  final bill = course['bill'] as Map<String, dynamic>;
  final deleteAt = DateTime.tryParse(bill['deleteAt']?.toString() ?? '');
  if (deleteAt != null && !deleteAt.isAfter(DateTime.now())) {
    throw ApiException('Bill expired', 410);
  }
  final paid = bill['paidAt'] != null;
  final number = padBillNumber(bill['id']);
  final amount = num.tryParse(bill['amount']?.toString() ?? '4000') ?? 4000;
  final issuedDate = fmtDate(fmtStamp(bill['issuedAt']?.toString()).split(' ').first);
  final paidDate = paid
      ? fmtDate(fmtStamp(bill['paidAt']?.toString()).split(' ').first)
      : '';

  final navy = PdfColor.fromInt(0xFF10294B);
  final muted = PdfColor.fromInt(0xFF52637A);
  final yellow = PdfColor.fromInt(0xFFFFBD1F);
  final green = PdfColor.fromInt(0xFF05784D);
  final greenBg = PdfColor.fromInt(0xFFE8FAF0);
  final blueBg = PdfColor.fromInt(0xFFEDF5FC);

  final doc = pw.Document(
    title: 'Padmalaya | ${paid ? 'Bill Paid' : 'Course bill'} #$number',
  );

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            color: navy,
            padding: const pw.EdgeInsets.fromLTRB(44, 34, 44, 28),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Padmalaya Driving Training School',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'DRIVING TRAINING   /   15 SESSIONS',
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          pw.Container(height: 4, color: yellow),
          pw.Expanded(
            child: pw.Padding(
              padding: const pw.EdgeInsets.fromLTRB(44, 22, 44, 32),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if ((school['address']?.toString() ?? '').isNotEmpty)
                    pw.Text(
                      school['address'].toString(),
                      style: pw.TextStyle(color: navy, fontSize: 10),
                    ),
                  if ((school['contact']?.toString() ?? '').isNotEmpty) ...[
                    pw.SizedBox(height: 6),
                    pw.Text(
                      school['contact'].toString(),
                      style: pw.TextStyle(color: navy, fontSize: 10),
                    ),
                  ],
                  pw.SizedBox(height: 36),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        paid ? 'Bill Paid' : 'Course bill',
                        style: pw.TextStyle(
                          fontSize: 26,
                          fontWeight: pw.FontWeight.bold,
                          color: paid ? green : navy,
                        ),
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            'Bill #$number',
                            style: pw.TextStyle(
                              fontSize: 13,
                              fontWeight: pw.FontWeight.bold,
                              color: navy,
                            ),
                          ),
                          pw.SizedBox(height: 3),
                          pw.Text(
                            'Issued $issuedDate',
                            style: pw.TextStyle(fontSize: 11, color: muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 30),
                  pw.Text(
                    'STUDENT NAME',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: muted,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    bill['studentName']?.toString() ?? '',
                    style: pw.TextStyle(fontSize: 17, color: navy),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    'Student ID   ${bill['studentCode'] ?? ''}',
                    style: pw.TextStyle(fontSize: 12, color: navy),
                  ),
                  pw.SizedBox(height: 30),
                  pw.Text(
                    'COURSE DETAILS',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: muted,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'Driving training course',
                    style: pw.TextStyle(
                      fontSize: 17,
                      fontWeight: pw.FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    '15 completed sessions   /   30 minutes per session',
                    style: pw.TextStyle(fontSize: 12, color: navy),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Completed on $issuedDate (IST)',
                    style: pw.TextStyle(fontSize: 12, color: navy),
                  ),
                  pw.SizedBox(height: 28),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 22,
                    ),
                    color: paid ? greenBg : blueBg,
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          paid ? 'Amount paid' : 'Amount due',
                          style: pw.TextStyle(
                            fontSize: 15,
                            fontWeight: pw.FontWeight.bold,
                            color: navy,
                          ),
                        ),
                        pw.Text(
                          'INR ${fmtInr(amount)}.00',
                          style: pw.TextStyle(
                            fontSize: 20,
                            fontWeight: pw.FontWeight.bold,
                            color: navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 20),
                  if (paid) ...[
                    pw.Row(
                      children: [
                        pw.Container(
                          width: 18,
                          height: 18,
                          decoration: pw.BoxDecoration(
                            color: green,
                            shape: pw.BoxShape.circle,
                          ),
                          alignment: pw.Alignment.center,
                          child: pw.Text(
                            '✓',
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.SizedBox(width: 8),
                        pw.Text(
                          'Bill Paid',
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            color: green,
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'Payment confirmed on $paidDate (IST)',
                      style: pw.TextStyle(fontSize: 12, color: muted),
                    ),
                  ] else
                    pw.Text(
                      'Payment has not been confirmed.',
                      style: pw.TextStyle(fontSize: 12, color: muted),
                    ),
                  pw.Spacer(),
                  pw.Text(
                    'Padmalaya Driving Training School',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  final bytes = await doc.save();
  await Printing.sharePdf(
    bytes: bytes,
    filename: 'Padmalaya-${paid ? 'Paid' : 'Bill'}-$number.pdf',
  );
}

/// Generates a real .xlsx file with text-formatted phone numbers, full dates,
/// bold headers, and auto-fitted column widths, then opens the share sheet.
Future<void> exportApprovedStudentsXlsx(
  List<Map<String, dynamic>> students,
) async {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  const sheetName = 'Approved Students';
  excel.rename(defaultSheet, sheetName);
  final sheet = excel[sheetName];

  const headers = ['Name', 'Phone number', 'Starting date', 'Address'];
  final headerStyle = CellStyle(bold: true);
  final widths = headers.map((h) => h.length).toList();

  for (var col = 0; col < headers.length; col++) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0),
    );
    cell.value = TextCellValue(headers[col]);
    cell.cellStyle = headerStyle;
  }

  for (var i = 0; i < students.length; i++) {
    final c = students[i];
    final student = (c['student'] as Map<String, dynamic>? ?? {});
    final values = [
      student['fullName']?.toString() ?? '',
      student['phoneNumber']?.toString() ?? '',
      fmtDate(c['startDate']?.toString()),
      student['address']?.toString() ?? '',
    ];
    for (var col = 0; col < values.length; col++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: i + 1),
      );
      cell.value = TextCellValue(values[col]);
      if (values[col].length > widths[col]) {
        widths[col] = values[col].length;
      }
    }
  }

  for (var col = 0; col < widths.length; col++) {
    sheet.setColumnWidth(col, (widths[col] + 4).clamp(12, 60).toDouble());
  }

  final bytes = excel.encode();
  if (bytes == null) throw ApiException('Failed to create Excel file', 500);
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/students.xlsx');
  await file.writeAsBytes(bytes, flush: true);

  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path)],
      fileNameOverrides: ['students.xlsx'],
      subject: 'Padmalaya Approved Students',
    ),
  );
}
