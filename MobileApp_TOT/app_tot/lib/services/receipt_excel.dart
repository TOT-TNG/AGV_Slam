import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:app_tot/widgets/receipt_table.dart';

/// Xuất sổ nhập hàng ra file Excel rồi mở bảng chia sẻ của điện thoại (lưu vào Files/Drive, gửi Zalo, mail...).
/// `code` có dạng của API /api/goods-receipts: {item_code, total, entries:[{size,color,qty,received_at,operator_name}]}.
class ReceiptExcel {
  static const _head = ['Cỡ', 'Màu', 'SL', 'Thời gian', 'Người nhập'];

  /// Tên sheet Excel: tối đa 31 ký tự, không chứa []:*?/\ và không trùng nhau.
  static String _sheetName(String raw, Set<String> used) {
    var n = raw.replaceAll(RegExp(r'[\[\]:*?/\\]'), '-').trim();
    if (n.isEmpty) n = 'Bảng';
    if (n.length > 31) n = n.substring(0, 31);
    var out = n, i = 2;
    while (used.contains(out.toLowerCase())) {
      final suf = ' ($i)';
      out = '${n.length + suf.length > 31 ? n.substring(0, 31 - suf.length) : n}$suf';
      i++;
    }
    used.add(out.toLowerCase());
    return out;
  }

  static String _fileSafe(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9_\-]+'), '_');

  static void _table(Sheet sh, Map<String, dynamic> c) {
    sh.appendRow(['Mã hàng: ${c['item_code']}']);
    sh.appendRow(_head);
    for (final e in (c['entries'] as List).cast<Map>()) {
      sh.appendRow([
        '${e['size']}',
        '${e['color']}',
        (e['qty'] as num).toInt(),
        receiptTime(DateTime.parse('${e['received_at']}')),
        '${e['operator_name']}',
      ]);
    }
    sh.appendRow(['Tổng đã nhập', '', (c['total'] as num).toInt()]);
  }

  static Future<void> _share(Excel x, String fileName) async {
    final bytes = x.encode();
    if (bytes == null) throw Exception('Không tạo được file Excel');
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$fileName');
    await f.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(f.path, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')], subject: fileName);
  }

  /// Một bảng (một mã hàng).
  static Future<void> exportTable(Map<String, dynamic> code) async {
    final x = Excel.createExcel();
    // Thư viện excel hiện tại không đổi tên/xóa được sheet mặc định, nên bảng nằm ngay trên sheet mặc định.
    _table(x[x.getDefaultSheet()!], code);
    await _share(x, 'NhapHang_${_fileSafe('${code['item_code']}')}.xlsx');
  }

  /// Tất cả các bảng của một ngày: sheet "Tổng hợp" + mỗi mã hàng một sheet.
  static Future<void> exportDay(DateTime day, List<Map<String, dynamic>> codes, int grand) async {
    final label = '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}/${day.year}';
    final x = Excel.createExcel();
    final used = <String>{};
    final def = x.getDefaultSheet()!;
    used.add(def.toLowerCase());
    final s = x[def]; // sheet mặc định dùng làm trang tổng hợp (thư viện không đổi tên được)
    s.appendRow(['Nhập hàng ngày $label']);
    s.appendRow(['Mã hàng', 'Số dòng', 'Tổng đã nhập']);
    for (final c in codes) {
      s.appendRow(['${c['item_code']}', (c['entries'] as List).length, (c['total'] as num).toInt()]);
    }
    s.appendRow(['Tổng cộng', '', grand]);
    for (final c in codes) {
      final n = _sheetName('${c['item_code']}', used);
      _table(x[n], c);
    }
    final d = '${day.year}${day.month.toString().padLeft(2, '0')}${day.day.toString().padLeft(2, '0')}';
    await _share(x, 'NhapHang_$d.xlsx');
  }
}
