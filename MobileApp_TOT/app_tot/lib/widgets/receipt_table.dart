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
  const ReceiptTable({super.key, required this.code, required this.columns, required this.rows, required this.total, this.onRowTap, this.onDelete, this.onEdit});

  @override
  Widget build(BuildContext context) {
    final head = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.blueGrey[700]);
    // Cột nhỏ (Cỡ, Màu, SL) chỉ rộng vừa đủ điền số; Thời gian đủ rộng để nằm trên 1 dòng;
    // Người nhập lấy phần còn lại (chỉ tên rất dài mới xuống 2 dòng).
    final hasWho = columns.contains('Người nhập');
    Widget cell(String t, int col, {TextStyle? style}) {
      final name = columns[col];
      final isQty = name == 'SL';
      final isTime = name == 'Thời gian';
      final isWho = name == 'Người nhập';
      final text = Padding(
        padding: EdgeInsets.only(left: col == 0 ? 0 : 6, right: isQty ? 6 : 0),
        child: Text(
          t,
          textAlign: isQty ? TextAlign.right : TextAlign.left,
          maxLines: isWho ? 2 : 1,
          softWrap: isWho,
          overflow: TextOverflow.ellipsis,
          style: style ?? const TextStyle(fontSize: 12.5),
        ),
      );
      double? w;
      if (name == 'Cỡ') w = 30;
      if (name == 'Màu') w = 42;
      if (isQty) w = 42;
      if (isTime && hasWho) w = 106; // "dd/mm/yy hh:mm" trên 1 dòng
      if (w != null) return SizedBox(width: w, child: text);
      return Expanded(flex: isWho ? 1 : 3, child: text);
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
          child: Row(children: [for (var i = 0; i < columns.length; i++) cell(columns[i], i, style: head)]),
        ),
        for (var r = 0; r < rows.length; r++)
          InkWell(
            onTap: onRowTap == null ? null : () => onRowTap!(r),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade200))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (var i = 0; i < columns.length; i++) cell(rows[r][i], i)]),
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
