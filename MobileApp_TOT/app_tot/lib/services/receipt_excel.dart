import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:app_tot/services/file_save.dart';
import 'package:app_tot/widgets/receipt_table.dart';

/// Xuất sổ nhập hàng ra file Excel: trên web tải file xuống, trên app điện thoại mở bảng chia sẻ.
/// `code` có dạng của API /api/goods-receipts: {item_code, total, entries:[{size,color,qty,received_at,operator_name}]}.
///
/// Một sheet duy nhất, một bảng liền mạch có kẻ viền: mỗi dòng nhập là một dòng Excel (Mã hàng, Cỡ, Màu, SL, Thời gian,
/// Người nhập); hết mỗi mã hàng có dòng "Tổng mã …", cuối cùng là "TỔNG CỘNG".
class ReceiptExcel {
  static const _cols = ['Mã hàng', 'Cỡ', 'Màu', 'SL', 'Thời gian', 'Người nhập'];
  static const _widths = [20.0, 9.0, 16.0, 9.0, 18.0, 22.0];
  static const _sheet = 'Nhập hàng';
  static const _mime = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  static const _blue = 'FF1565C0';
  static const _light = 'FFE3F2FD';
  static const _line = 'FF90A4AE';

  static Border get _b => Border(borderStyle: BorderStyle.Thin, borderColorHex: _line);

  static CellStyle _style({String bg = 'none', String fg = 'FF000000', bool bold = false, HorizontalAlign h = HorizontalAlign.Left, int? size}) => CellStyle(
        backgroundColorHex: bg,
        fontColorHex: fg,
        bold: bold,
        fontSize: size,
        horizontalAlign: h,
        verticalAlign: VerticalAlign.Center,
        leftBorder: _b,
        rightBorder: _b,
        topBorder: _b,
        bottomBorder: _b,
      );

  static String _fileSafe(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9_\-]+'), '_');
  static String _two(int n) => n.toString().padLeft(2, '0');
  static int _int(dynamic v) => (v as num).toInt();

  static void _put(Sheet sh, int col, int row, dynamic v, CellStyle st) =>
      sh.updateCell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row), v, cellStyle: st);

  /// Ghi một dải ô cùng kiểu rồi gộp lại (giá trị nằm ở ô đầu, các ô còn lại để trống nhưng vẫn có viền).
  static void _band(Sheet sh, int row, dynamic v, CellStyle st, {int from = 0, int to = 5}) {
    for (var c = from; c <= to; c++) {
      _put(sh, c, row, c == from ? v : '', st);
    }
    if (to > from) {
      sh.merge(CellIndex.indexByColumnRow(columnIndex: from, rowIndex: row), CellIndex.indexByColumnRow(columnIndex: to, rowIndex: row));
    }
  }

  static Excel _workbook(String title, List<Map<String, dynamic>> codes) {
    final x = Excel.createExcel();
    final sh = x[x.getDefaultSheet()!];
    for (var i = 0; i < _widths.length; i++) {
      sh.setColWidth(i, _widths[i]);
    }
    var lines = 0, grand = 0;
    for (final c in codes) {
      lines += (c['entries'] as List).length;
      grand += _int(c['total']);
    }
    var r = 0;
    _band(sh, r++, title, _style(bg: _blue, fg: 'FFFFFFFF', bold: true, h: HorizontalAlign.Center, size: 14));
    _band(sh, r++, codes.length < 2 ? '$lines dòng nhập · tổng $grand sản phẩm' : '${codes.length} mã hàng · $lines dòng nhập · tổng $grand sản phẩm', _style(bg: _light, h: HorizontalAlign.Center));
    final head = _style(bg: _blue, fg: 'FFFFFFFF', bold: true, h: HorizontalAlign.Center);
    for (var i = 0; i < _cols.length; i++) {
      _put(sh, i, r, _cols[i], head);
    }
    r++;
    final text = _style(), center = _style(h: HorizontalAlign.Center), num = _style(h: HorizontalAlign.Right);
    for (final c in codes) {
      for (final e in (c['entries'] as List).cast<Map>()) {
        _put(sh, 0, r, '${c['item_code']}', text);
        _put(sh, 1, r, '${e['size']}'.isEmpty ? '—' : '${e['size']}', center);
        _put(sh, 2, r, '${e['color']}'.isEmpty ? '—' : '${e['color']}', center);
        _put(sh, 3, r, _int(e['qty']), num);
        _put(sh, 4, r, receiptTime(DateTime.parse('${e['received_at']}')), center);
        _put(sh, 5, r, '${e['operator_name']}'.isEmpty ? '—' : '${e['operator_name']}', text);
        r++;
      }
      final sub = _style(bg: _light, bold: true);
      _band(sh, r, 'Tổng mã ${c['item_code']}', sub, to: 2);
      _put(sh, 3, r, _int(c['total']), _style(bg: _light, bold: true, h: HorizontalAlign.Right));
      _band(sh, r, '', sub, from: 4, to: 5);
      r++;
    }
    if (codes.length < 2) return x; // một mã hàng: dòng "Tổng mã" đã là tổng cuối
    final tot = _style(bg: _blue, fg: 'FFFFFFFF', bold: true);
    _band(sh, r, 'TỔNG CỘNG', tot, to: 2);
    _put(sh, 3, r, grand, _style(bg: _blue, fg: 'FFFFFFFF', bold: true, h: HorizontalAlign.Right));
    _band(sh, r, '', tot, from: 4, to: 5);
    return x;
  }

  /// Thư viện excel không đổi tên được sheet mặc định ("Sheet1"), nên đổi tên trực tiếp trong file .xlsx.
  static Uint8List _renameSheet(List<int> bytes) {
    try {
      final src = ZipDecoder().decodeBytes(bytes);
      final out = Archive();
      for (final f in src.files) {
        if (f.isFile && f.name == 'xl/workbook.xml') {
          final xml = utf8.decode(f.content as List<int>).replaceFirst('name="Sheet1"', 'name="$_sheet"');
          final data = Uint8List.fromList(utf8.encode(xml));
          out.addFile(ArchiveFile(f.name, data.length, data));
        } else {
          out.addFile(f);
        }
      }
      final enc = ZipEncoder().encode(out);
      if (enc != null) return Uint8List.fromList(enc);
    } catch (_) {
      // giữ tên mặc định nếu đổi tên thất bại — file vẫn dùng được
    }
    return Uint8List.fromList(bytes);
  }

  static Uint8List _bytes(Excel x) {
    final bytes = x.encode();
    if (bytes == null) throw Exception('Không tạo được file Excel');
    return _renameSheet(bytes);
  }

  static String _dayLabel(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';

  /// Nội dung file .xlsx của một bảng (một mã hàng) / của cả ngày.
  static Uint8List tableBytes(Map<String, dynamic> code) => _bytes(_workbook('NHẬP HÀNG — MÃ HÀNG ${code['item_code']}', [code]));
  static Uint8List dayBytes(DateTime day, List<Map<String, dynamic>> codes) => _bytes(_workbook('NHẬP HÀNG NGÀY ${_dayLabel(day)}', codes));

  /// Một bảng (một mã hàng).
  static Future<void> exportTable(Map<String, dynamic> code) =>
      saveBytes(tableBytes(code), 'NhapHang_${_fileSafe('${code['item_code']}')}.xlsx', _mime);

  /// Tất cả các bảng của một ngày.
  static Future<void> exportDay(DateTime day, List<Map<String, dynamic>> codes, int grand) =>
      saveBytes(dayBytes(day, codes), 'NhapHang_${day.year}${_two(day.month)}${_two(day.day)}.xlsx', _mime);
}
