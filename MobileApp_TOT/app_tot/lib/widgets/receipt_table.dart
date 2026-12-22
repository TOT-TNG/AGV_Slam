import 'package:flutter/material.dart';

/// Một bảng nhập hàng của MỘT mã hàng: tiêu đề là mã hàng, các dòng nhập, và dòng "Tổng đã nhập" ở cuối.
/// Dùng chung cho thẻ xác nhận của TOT và màn hình Nhận hàng.
class ReceiptTable extends StatelessWidget {
  final String code;
  final List<String> columns; // tên cột (không gồm cột số lượng, luôn là cột thứ 3 trở đi)
  final List<List<String>> rows;
  final int total;
  final void Function(int index)? onRowTap;
  final VoidCallback? onDelete; // xóa cả bảng (mọi dòng của mã hàng này)
  final VoidCallback? onEdit; // sửa cả bảng
  final VoidCallback? onExport; // xuất bảng này ra Excel
  const ReceiptTable({super.key, required this.code, required this.columns, required this.rows, required this.total, this.onRowTap, this.onDelete, this.onEdit, this.onExport});

  // Chỉ cột "Thời gian" bị đẩy xuống cuối (dễ căn chỉnh); các cột còn lại giữ thứ tự gọi vào.
  List<int> _order() {
    final idx = [for (var i = 0; i < columns.length; i++) i];
    final t = columns.indexOf('Thời gian');
    if (t >= 0) {
      idx.remove(t);
      idx.add(t);
    }
    return idx;
  }

  static const double _gap = 6; // khoảng cách bên trái mỗi cột (trừ cột đầu)
  static const double _qtyPadRight = 6; // cột SL căn phải, chừa lề
  static const double _margin = 6; // dự phòng sai số đo chữ giữa các trình duyệt

  /// Độ rộng từng cột theo dữ liệu: cột nào chữ dài thì rộng, cột nào ngắn thì hẹp. Dư chỗ thì chia thêm theo tỉ lệ nội dung;
  /// thiếu chỗ thì chỉ các cột chữ (Người nhập, Màu, Cỡ) được co lại và xuống tối đa 2 dòng — Thời gian và SL luôn 1 dòng.
  List<double> _widths(BuildContext context, double avail, List<int> order, TextStyle head, TextStyle body) {
    final scaler = MediaQuery.textScalerOf(context);
    final base = DefaultTextStyle.of(context).style;
    head = base.merge(head);
    body = base.merge(body);
    double measure(String t, TextStyle st) {
      final tp = TextPainter(text: TextSpan(text: t, style: st), textDirection: TextDirection.ltr, textScaler: scaler, maxLines: 1)..layout();
      return tp.width;
    }

    final natural = <double>[];
    final minimum = <double>[];
    for (var k = 0; k < order.length; k++) {
      final c = order[k];
      final name = columns[c];
      var w = measure(columns[c], head);
      var longestWord = 0.0;
      for (final r in rows) {
        final t = r[c];
        w = w < measure(t, body) ? measure(t, body) : w;
        for (final word in t.split(RegExp(r'\s+'))) {
          final ww = measure(word, body);
          if (ww > longestWord) longestWord = ww;
        }
      }
      final pad = (k == 0 ? 0 : _gap) + (name == 'SL' ? _qtyPadRight : 0) + _margin;
      natural.add(w + pad);
      final canShrink = name != 'SL' && name != 'Thời gian';
      minimum.add(canShrink ? (longestWord + pad).clamp(0, w + pad).toDouble() : w + pad);
    }

    final total = natural.fold<double>(0, (a, b) => a + b);
    if (total <= avail) {
      final extra = avail - total;
      return [for (final n in natural) n + extra * (n / total)];
    }
    var deficit = total - avail;
    final out = List<double>.from(natural);
    for (var pass = 0; pass < 4 && deficit > 0.5; pass++) {
      final room = [for (var k = 0; k < out.length; k++) out[k] - minimum[k]];
      final sum = room.fold<double>(0, (a, b) => a + b);
      if (sum <= 0.5) break;
      final take = deficit < sum ? deficit : sum;
      for (var k = 0; k < out.length; k++) {
        out[k] -= take * (room[k] / sum);
      }
      deficit -= take;
    }
    if (deficit > 0.5) {
      final sum = out.fold<double>(0, (a, b) => a + b);
      for (var k = 0; k < out.length; k++) {
        out[k] -= deficit * (out[k] / sum);
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final head = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.blueGrey[700]);
    const body = TextStyle(fontSize: 12.5);
    final order = _order();

    Widget line(List<String> cells, List<double> w, {TextStyle? style}) {
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var k = 0; k < order.length; k++)
          SizedBox(
            width: w[k],
            child: Padding(
              padding: EdgeInsets.only(left: k == 0 ? 0 : _gap, right: columns[order[k]] == 'SL' ? _qtyPadRight : 0),
              child: Text(
                cells[order[k]],
                textAlign: columns[order[k]] == 'SL' ? TextAlign.right : TextAlign.left,
                maxLines: (columns[order[k]] == 'SL' || columns[order[k]] == 'Thời gian') ? 1 : 2,
                softWrap: columns[order[k]] != 'SL' && columns[order[k]] != 'Thời gian',
                overflow: TextOverflow.ellipsis,
                style: style ?? body,
              ),
            ),
          ),
      ]);
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 3, offset: const Offset(0, 1))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: Colors.blue[800], borderRadius: const BorderRadius.vertical(top: Radius.circular(11))),
          child: Row(children: [
            const Icon(Icons.inventory_2_outlined, size: 16, color: Colors.white),
            const SizedBox(width: 6),
            Expanded(child: Text('Mã hàng: $code', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))),
            if (onExport != null)
              InkWell(
                onTap: onExport,
                borderRadius: BorderRadius.circular(16),
                child: const Padding(padding: EdgeInsets.all(4), child: Tooltip(message: 'Xuất Excel bảng này', child: Icon(Icons.file_download_outlined, size: 20, color: Colors.white))),
              ),
            if (onEdit != null)
              InkWell(
                onTap: onEdit,
                borderRadius: BorderRadius.circular(16),
                child: const Padding(padding: EdgeInsets.all(4), child: Tooltip(message: 'Sửa bảng này', child: Icon(Icons.edit_outlined, size: 20, color: Colors.white))),
              ),
            if (onDelete != null)
              InkWell(
                onTap: onDelete,
                borderRadius: BorderRadius.circular(16),
                child: const Padding(padding: EdgeInsets.all(4), child: Tooltip(message: 'Xóa bảng này', child: Icon(Icons.delete_outline, size: 20, color: Colors.white))),
              ),
          ]),
        ),
        Container(
          color: Colors.blue[50],
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: LayoutBuilder(builder: (ctx, bc) => line(columns, _widths(ctx, bc.maxWidth, order, head, body), style: head)),
        ),
        for (var r = 0; r < rows.length; r++)
          InkWell(
            onTap: onRowTap == null ? null : () => onRowTap!(r),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade200))),
              child: LayoutBuilder(builder: (ctx, bc) => line(rows[r], _widths(ctx, bc.maxWidth, order, head, body))),
            ),
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: Colors.blue[50], borderRadius: const BorderRadius.vertical(bottom: Radius.circular(11))),
          child: Row(children: [
            const Expanded(child: Text('Tổng đã nhập', style: TextStyle(fontWeight: FontWeight.bold))),
            Text('$total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.blue[900])),
          ]),
        ),
      ]),
    );
  }
}

String receiptTime(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  final l = t.toLocal();
  return '${two(l.day)}/${two(l.month)}/${l.year % 100} ${two(l.hour)}:${two(l.minute)}';
}
