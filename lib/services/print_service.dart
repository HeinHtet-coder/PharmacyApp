import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../models/order.dart';

class PrintService {
  static Future<void> printReceipt({
    required Order order,
    required String staffName,
  }) async {
    // Load Myanmar-compatible font
    final myanmarFont = await PdfGoogleFonts.padaukRegular();
    
    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: myanmarFont,
        bold: await PdfGoogleFonts.padaukBold(),
      ),
    );
    
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text('PHARMACY POS', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18)),
              ),
              pw.Center(child: pw.Text('Quality Healthcare for You')),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.Text('Order ID: ${order.id.substring(0, 8)}'),
              pw.Text('Date: ${dateFormat.format(order.date)}'),
              pw.Text('Staff: $staffName'),
              pw.Divider(),
              pw.Table(
                columnWidths: {
                  0: const pw.FlexColumnWidth(3),
                  1: const pw.FlexColumnWidth(0.8),
                  2: const pw.FlexColumnWidth(1.8),
                },
                children: [
                  pw.TableRow(
                    children: [
                      pw.Text('Item', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text('Qty', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text('Total', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                  ...order.items.map((item) => pw.TableRow(
                    children: [
                      pw.Text(item.productName),
                      pw.Text(item.quantity.toString()),
                      pw.Text('\$${(item.price * item.quantity).toStringAsFixed(2)}'),
                    ],
                  )),
                ],
              ),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('TOTAL', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                  pw.Text('\$${order.totalAmount.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                ],
              ),
              pw.SizedBox(height: 20),
              pw.Center(child: pw.Text('Thank you for coming!')),
              pw.Center(child: pw.Text('Please visit us again.')),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Receipt_${order.id.substring(0, 8)}',
    );
  }
}
