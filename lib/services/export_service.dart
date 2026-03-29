import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../models/staff.dart';
import '../models/order.dart';
import 'package:intl/intl.dart';

class ExportService {
  /// Exports Categories, Products, and Staff into separate sheets of one Excel file.
  /// Returns the saved file path on success, or throws on error.
  static Future<String> exportAll({
    required List<Category> categories,
    required List<Product> products,
    required List<Staff> staff,
    required List<Order> orders,
    bool showStaff = false,
  }) async {
    // ── Permission check for Android ──────────────────────────
    if (Platform.isAndroid) {
      // First try standard storage permission
      var status = await Permission.storage.request();
      
      // On Android 11+ (SDK 30+), standard storage permission often isn't enough for root access
      if (!status.isGranted) {
        // Request "All Files Access" if needed for root writing
        await Permission.manageExternalStorage.request();
      }
    }

    final excel = Excel.createExcel();

    // ── Categories sheet ────────────────────────────────────────────
    final catSheet = excel['Categories'];
    _addStyledHeader(catSheet, ['#', 'Name', 'Description']);
    for (int i = 0; i < categories.length; i++) {
      final cat = categories[i];
      catSheet.appendRow([
        TextCellValue((i + 1).toString()),
        TextCellValue(cat.name),
        TextCellValue(cat.description),
      ]);
    }

    // ── Products sheet ───────────────────────────────────────────────
    final productSheet = excel['Products'];
    _addStyledHeader(productSheet, ['#', 'Category', 'Name', 'Description', 'Price', 'Stock']);
    for (int i = 0; i < products.length; i++) {
      final p = products[i];
      final catName = categories.where((c) => c.id == p.categoryId).firstOrNull?.name ?? '—';
      productSheet.appendRow([
        TextCellValue((i + 1).toString()),
        TextCellValue(catName),
        TextCellValue(p.name),
        TextCellValue(p.description ?? ''),
        DoubleCellValue(p.price),
        IntCellValue(p.stockQuantity),
      ]);
    }

    // ── Staff sheet ──────────────────────────────────────────────────
    if (showStaff) {
      final staffSheet = excel['Staff'];
      _addStyledHeader(staffSheet, ['#', 'Name', 'Role']);
      for (int i = 0; i < staff.length; i++) {
        final s = staff[i];
        staffSheet.appendRow([
          TextCellValue((i + 1).toString()),
          TextCellValue(s.name),
          TextCellValue(s.role),
        ]);
      }
    }

    // ── Sales sheet ──────────────────────────────────────────────────
    final salesSheet = excel['Sales'];
    final staffMap = {for (final s in staff) s.id: s.name};
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');
    _addStyledHeader(salesSheet, [
      'Date', 
      'Order ID', 
      'Staff', 
      'Product', 
      'Quantity', 
      'Price', 
      'Subtotal'
    ]);
    
    for (final order in orders) {
      final staffName = staffMap[order.staffId] ?? 'Unknown';
      for (final item in order.items) {
        salesSheet.appendRow([
          TextCellValue(dateFormat.format(order.date)),
          TextCellValue(order.id.substring(0, 8)), // Short ID for readability
          TextCellValue(staffName),
          TextCellValue(item.productName),
          TextCellValue(item.quantity.toString()),
          TextCellValue(item.price.toStringAsFixed(2)),
          TextCellValue(item.subtotal.toStringAsFixed(2)),
        ]);
      }
    }

    // Remove the default "Sheet1" that excel package creates automatically
    if (excel.sheets.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    // ── Save to directory ────────────────────────────────────────────
    final dir = await _getSaveDirectory();
    final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
    final filePath = '${dir.path}/PharmacyExport_$timestamp.xlsx';

    final fileBytes = excel.encode();
    if (fileBytes == null) throw Exception('Failed to encode Excel data.');

    final file = File(filePath);
    await file.writeAsBytes(fileBytes);

    return filePath;
  }

  static void _addStyledHeader(Sheet sheet, List<String> headers) {
    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());
  }

  static Future<Directory> _getSaveDirectory() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      return await getApplicationDocumentsDirectory();
    } else if (Platform.isAndroid) {
      // Tier 1: Try root PharmacyApp folder (requires Manage External Storage)
      try {
        final rootDir = Directory('/storage/emulated/0/PharmacyApp');
        if (!await rootDir.exists()) await rootDir.create(recursive: true);
        return rootDir;
      } catch (_) {
        // Tier 2: Try Download/PharmacyApp (standard visibility)
        try {
          final downloadDir = Directory('/storage/emulated/0/Download/PharmacyApp');
          if (!await downloadDir.exists()) await downloadDir.create(recursive: true);
          return downloadDir;
        } catch (_) {
          // Tier 3: Fallback to app data
          return await getApplicationDocumentsDirectory();
        }
      }
    } else {
      return await getApplicationDocumentsDirectory();
    }
  }
}
