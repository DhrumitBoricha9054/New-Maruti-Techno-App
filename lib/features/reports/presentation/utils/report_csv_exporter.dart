import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/reports/data/reports_repository.dart';

/// Builds RFC-4180 CSV strings and exports/shares them via the system share sheet.
abstract final class ReportCsvExporter {
  static String escapeCell(Object? value) {
    final text = (value ?? '').toString();
    if (text.contains(',') ||
        text.contains('"') ||
        text.contains('\n') ||
        text.contains('\r')) {
      return '"${text.replaceAll('"', '""')}"';
    }
    return text;
  }

  static String toCsv(List<String> headers, List<List<Object?>> rows) {
    final buf = StringBuffer();
    buf.writeln(headers.map(escapeCell).join(','));
    for (final row in rows) {
      buf.writeln(row.map(escapeCell).join(','));
    }
    return buf.toString();
  }

  static Future<Result<File>> exportAndShareCsv({
    required String fileName,
    required List<String> headers,
    required List<List<Object?>> rows,
    String? shareSubject,
  }) async {
    try {
      final dir = await getTemporaryDirectory();
      final sanitized = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final finalName =
          sanitized.endsWith('.csv') ? sanitized : '$sanitized.csv';
      final file = File('${dir.path}${Platform.pathSeparator}$finalName');
      await file.writeAsString(toCsv(headers, rows), flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: shareSubject ?? finalName,
        ),
      );
      return Success(file);
    } catch (e) {
      return FailureResult(ServerFailure('CSV export failed: $e'));
    }
  }

  static ({List<String> headers, List<List<Object?>> rows}) buildForTab(
    ReportType type,
    List<Map<String, dynamic>> rawRows, {
    String mode = 'both',
  }) {
    switch (type) {
      case ReportType.monthly:
        return (
          headers: const [
            'Month',
            'Inward Entries',
            'Inward Net Wt (kg)',
            'Outward Entries',
            'Outward Net Wt (kg)',
            'Pending Net Wt (kg)',
            'In CTN',
            'Out CTN',
          ],
          rows: rawRows
              .map(
                (r) => [
                  r['month'] ?? r['label'] ?? '',
                  r['inwardCount'] ?? 0,
                  r['inwardNetKg'] ?? r['inwardKg'] ?? 0,
                  r['outwardCount'] ?? 0,
                  r['outwardNetKg'] ?? r['outwardKg'] ?? 0,
                  r['pendingNetKg'] ?? r['pendingKg'] ?? 0,
                  r['inwardCtn'] ?? 0,
                  r['outwardCtn'] ?? 0,
                ],
              )
              .toList(),
        );
      case ReportType.customers:
        return (
          headers: const [
            'Customer',
            'Inward',
            'Inward Net Wt (kg)',
            'Outward',
            'Outward Net Wt (kg)',
            'Pending Net Wt (kg)',
          ],
          rows: rawRows
              .map(
                (r) => [
                  r['customerName'] ?? r['name'] ?? '',
                  r['inwardCount'] ?? 0,
                  r['inwardNetKg'] ?? r['inwardKg'] ?? 0,
                  r['outwardCount'] ?? 0,
                  r['outwardNetKg'] ?? r['outwardKg'] ?? 0,
                  r['pendingNetKg'] ?? r['pendingKg'] ?? 0,
                ],
              )
              .toList(),
        );
      case ReportType.items:
        return (
          headers: const [
            'Item',
            'Type',
            'Inward Net Wt (kg)',
            'Outward Net Wt (kg)',
            'Pending Net Wt (kg)',
            'PI Qty',
            'PI Value',
          ],
          rows: rawRows
              .map(
                (r) => [
                  r['itemName'] ?? r['name'] ?? '',
                  r['itemType'] ?? 'customer',
                  r['inwardNetKg'] ?? r['inwardKg'] ?? 0,
                  r['outwardNetKg'] ?? r['outwardKg'] ?? 0,
                  r['pendingNetKg'] ?? r['pendingKg'] ?? 0,
                  r['piQty'] ?? 0,
                  r['piValue'] ?? r['grandTotal'] ?? 0,
                ],
              )
              .toList(),
        );
      case ReportType.pi:
        return (
          headers: const [
            'Supplier',
            'Challans',
            'Subtotal',
            'GST Amount',
            'Grand Total',
          ],
          rows: rawRows
              .map(
                (r) => [
                  r['supplierName'] ?? r['name'] ?? '',
                  r['piCount'] ?? r['count'] ?? 0,
                  r['subtotal'] ?? 0,
                  r['gstAmount'] ?? r['gstTotal'] ?? 0,
                  r['grandTotal'] ?? 0,
                ],
              )
              .toList(),
        );
      case ReportType.matrix:
        return (
          headers: [
            'Customer',
            if (mode == 'inward' || mode == 'both') 'Inward PCS',
            if (mode == 'inward' || mode == 'both') 'Inward Net Wt (kg)',
            if (mode == 'outward' || mode == 'both') 'Outward PCS',
            if (mode == 'outward' || mode == 'both') 'Outward Net Wt (kg)',
            if (mode == 'both') 'Diff PCS',
            if (mode == 'both') 'Diff KG',
          ],
          rows: rawRows
              .map(
                (r) => [
                  r['customerName'] ?? r['name'] ?? '',
                  if (mode == 'inward' || mode == 'both')
                    r['inwardPcs'] ?? r['totalInwardPcs'] ?? 0,
                  if (mode == 'inward' || mode == 'both')
                    r['inwardKg'] ?? r['inwardNetKg'] ?? 0,
                  if (mode == 'outward' || mode == 'both')
                    r['outwardPcs'] ?? r['totalOutwardPcs'] ?? 0,
                  if (mode == 'outward' || mode == 'both')
                    r['outwardKg'] ?? r['outwardNetKg'] ?? 0,
                  if (mode == 'both')
                    (_num(r['inwardPcs'] ?? r['totalInwardPcs']) -
                        _num(r['outwardPcs'] ?? r['totalOutwardPcs'])),
                  if (mode == 'both')
                    (_num(r['inwardKg'] ?? r['inwardNetKg']) -
                        _num(r['outwardKg'] ?? r['outwardNetKg'])),
                ],
              )
              .toList(),
        );
      case ReportType.statement:
        return (
          headers: const ['Type', 'Voucher', 'Date', 'Party', 'Status'],
          rows: rawRows
              .map(
                (r) => [
                  r['type'] ?? '',
                  r['inwardNo'] ?? r['outwardNo'] ?? '',
                  r['entryDate'] ?? '',
                  r['customerName'] ?? '',
                  r['status'] ?? '',
                ],
              )
              .toList(),
        );
    }
  }

  static double _num(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0;
}
