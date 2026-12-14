import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/services_community_models.dart';

class ReceiptPdfService {
  const ReceiptPdfService();

  Future<pw.ThemeData?> _loadInterTheme() async {
    try {
      final regularData = await rootBundle.load(
        'packages/hostelmate_design_system/assets/fonts/Inter-Regular.ttf',
      );
      final boldData = await rootBundle.load(
        'packages/hostelmate_design_system/assets/fonts/Inter-Bold.ttf',
      );
      return pw.ThemeData.withFont(
        base: pw.Font.ttf(regularData),
        bold: pw.Font.ttf(boldData),
      );
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List> buildReceiptPdf(FeeReceipt receipt) async {
    final theme = await _loadInterTheme();
    final doc = pw.Document(theme: theme);
    final dateFmt = DateFormat('MMM d, y');
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Padding(
          padding: const pw.EdgeInsets.all(32),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'HostelMate Official Payment Receipt',
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#00665B'),
                ),
              ),
              pw.SizedBox(height: 16),
              pw.Divider(),
              pw.SizedBox(height: 12),
              _row('Receipt Number', receipt.receiptNumber),
              _row('Details', receipt.details),
              if (receipt.studentName.isNotEmpty)
                _row('Resident', receipt.studentName),
              if (receipt.roomLabel.isNotEmpty) _row('Room', receipt.roomLabel),
              _row('Payment Date', dateFmt.format(receipt.paidAt)),
              _row(
                'Amount Paid',
                '${receipt.currencySymbol} ${receipt.amount.toStringAsFixed(2)}',
              ),
              pw.SizedBox(height: 24),
              pw.Text(
                'Generated from verified HostelMate fee ledger.',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
    return doc.save();
  }

  pw.Widget _row(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 6),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.Text(value),
        ],
      ),
    );
  }

  Future<void> downloadOrShareReceipt(FeeReceipt receipt) async {
    final bytes = await buildReceiptPdf(receipt);
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'HostelMate_${receipt.receiptNumber}.pdf',
    );
  }
}
