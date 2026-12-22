import 'package:flutter/material.dart';
import 'package:app_tot/assistant_screen.dart';
import 'package:app_tot/services/api_service.dart';
import 'package:app_tot/widgets/receipt_table.dart';
import 'package:app_tot/services/receipt_excel.dart';

/// Lịch/đồng hồ chỉ hai màu: xanh dương và trắng.
Widget _blueWhiteDatePicker(BuildContext context, Widget? child) {
  final blue = Colors.blue[800]!;
  final base = Theme.of(context);
  return Theme(
    data: base.copyWith(
      colorScheme: ColorScheme.light(primary: blue, onPrimary: Colors.white, surface: Colors.white, onSurface: Colors.black87),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: blue,
        headerForegroundColor: Colors.white,
        todayForegroundColor: WidgetStatePropertyAll(blue),
        todayBorder: BorderSide(color: blue),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: Colors.white,
        hourMinuteColor: WidgetStateColor.resolveWith((st) => st.contains(WidgetState.selected) ? blue : Colors.white),
        hourMinuteTextColor: WidgetStateColor.resolveWith((st) => st.contains(WidgetState.selected) ? Colors.white : blue),
        dialBackgroundColor: Colors.white,
        dialHandColor: blue,
        entryModeIconColor: blue,
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: blue)),
    ),
    child: child!,
  );
}

/// Nhận hàng = sổ nhập hàng. Dữ liệu do TOT ghi (người dùng nhắn thông tin hàng vừa nhập, bấm Xác nhận).
/// Mỗi mã hàng là một bảng, cuối bảng có dòng "Tổng đã nhập".
class ReceiveGoodsScreen extends StatefulWidget {
  const ReceiveGoodsScreen({Key? key}) : super(key: key);

  @override
  State<ReceiveGoodsScreen> createState() => _ReceiveGoodsScreenState();
}

class _ReceiveGoodsScreenState extends State<ReceiveGoodsScreen> {
  final _search = TextEditingController();
  DateTimeRange? _range;
  List<Map<String, dynamic>> _codes = [];
  int _grand = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _d(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final q = <String>[
        if (_search.text.trim().isNotEmpty) 'q=${Uri.encodeQueryComponent(_search.text.trim())}',
        if (_range != null) 'date_from=${_d(_range!.start)}',
        if (_range != null) 'date_to=${_d(_range!.end)}',
      ];
      final r = await ApiService.rawJson('GET', '/api/goods-receipts${q.isEmpty ? '' : '?${q.join('&')}'}');
      if (!mounted) return;
      setState(() {
        _codes = (r['codes'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _grand = (r['grand_total'] as num?)?.toInt() ?? 0;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.statusCode == 404 ? 'Máy chủ nhà máy chưa được cập nhật chức năng sổ nhập hàng.' : 'Không tải được: ${e.message}';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Không kết nối được máy chủ. Kéo xuống để thử lại.';
        });
      }
    }
  }

  void _snack(String m, [Color c = Colors.green]) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), backgroundColor: c));

  Future<void> _rowMenu(Map<String, dynamic> e) async {
    final act = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text('${e['item_code']} · ${e['size'] == '' ? '—' : e['size']} · ${e['color'] == '' ? '—' : e['color']} · SL ${e['qty']}', style: const TextStyle(fontWeight: FontWeight.bold))),
          ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Sửa dòng này'), onTap: () => Navigator.pop(ctx, 'edit')),
          ListTile(leading: const Icon(Icons.delete_outline, color: Colors.red), title: const Text('Xóa dòng này', style: TextStyle(color: Colors.red)), onTap: () => Navigator.pop(ctx, 'del')),
        ]),
      ),
    );
    if (act == 'edit') await _edit(e);
    if (act == 'del') await _delete(e);
  }

  Future<void> _edit(Map<String, dynamic> e) async {
    final code = TextEditingController(text: '${e['item_code']}');
    final size = TextEditingController(text: '${e['size']}');
    final color = TextEditingController(text: '${e['color']}');
    final qty = TextEditingController(text: '${e['qty']}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sửa dòng nhập'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: code, decoration: const InputDecoration(labelText: 'Mã hàng')),
            TextField(controller: size, decoration: const InputDecoration(labelText: 'Cỡ')),
            TextField(controller: color, decoration: const InputDecoration(labelText: 'Màu')),
            TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Số lượng')),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')), ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Lưu'))],
      ),
    );
    if (ok != true) return;
    final n = int.tryParse(qty.text.trim());
    if (code.text.trim().isEmpty || n == null || n < 1) {
      _snack('Cần có mã hàng và số lượng lớn hơn 0.', Colors.red);
      return;
    }
    try {
      await ApiService.rawJson('PUT', '/api/goods-receipts/${e['id']}', body: {'item_code': code.text.trim(), 'size': size.text.trim(), 'color': color.text.trim(), 'qty': n});
      _snack('Đã lưu.');
      _load();
    } on ApiException catch (x) {
      _snack('Không lưu được: ${x.message}', Colors.red);
    } catch (_) {
      _snack('Không lưu được: lỗi kết nối.', Colors.red);
    }
  }

  Future<void> _delete(Map<String, dynamic> e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa dòng nhập này?'),
        content: Text('${e['item_code']} · SL ${e['qty']} sẽ bị xóa khỏi sổ và không khôi phục được.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Giữ lại')), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), onPressed: () => Navigator.pop(ctx, true), child: const Text('Xóa'))],
      ),
    );
    if (ok != true) return;
    try {
      await ApiService.rawJson('DELETE', '/api/goods-receipts/${e['id']}');
      _snack('Đã xóa.');
      _load();
    } on ApiException catch (x) {
      _snack('Không xóa được: ${x.message}', Colors.red);
    } catch (_) {
      _snack('Không xóa được: lỗi kết nối.', Colors.red);
    }
  }

  Future<void> _deleteTable(Map<String, dynamic> c) async {
    final code = '${c['item_code']}';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Xóa cả bảng mã hàng $code?'),
        content: Text('Toàn bộ ${c['count']} dòng nhập (tổng ${c['total']}) của mã $code sẽ bị xóa khỏi sổ và không khôi phục được.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Giữ lại')), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), onPressed: () => Navigator.pop(ctx, true), child: const Text('Xóa cả bảng'))],
      ),
    );
    if (ok != true) return;
    try {
      final r = await ApiService.rawJson('DELETE', '/api/goods-receipts?item_code=${Uri.encodeQueryComponent(code)}');
      _snack('Đã xóa bảng $code (${r['deleted']} dòng).');
      _load();
    } on ApiException catch (x) {
      _snack('Không xóa được: ${x.message}', Colors.red);
    } catch (_) {
      _snack('Không xóa được: lỗi kết nối.', Colors.red);
    }
  }

  Future<void> _editTable(Map<String, dynamic> c) async {
    final saved = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => _EditTablePage(table: c)));
    if (saved == true) {
      _snack('Đã lưu bảng.');
      _load();
    }
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: now.add(const Duration(days: 1)),
      initialDate: _range?.start ?? now,
      builder: _blueWhiteDatePicker,
    );
    if (d != null) {
      setState(() => _range = DateTimeRange(start: d, end: d));
      _load();
    }
  }

  Future<void> _exportTable(Map<String, dynamic> c) async {
    try {
      await ReceiptExcel.exportTable(c);
    } catch (e) {
      _snack('Không xuất được file Excel: $e', Colors.red);
    }
  }

  /// File tổng: mọi bảng của ngày đang lọc (không lọc ngày thì lấy hôm nay), không phụ thuộc ô tìm kiếm.
  Future<void> _exportDay() async {
    final day = _range?.start ?? DateTime.now();
    try {
      final r = await ApiService.rawJson('GET', '/api/goods-receipts?date_from=${_d(day)}&date_to=${_d(day)}');
      final codes = (r['codes'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      if (codes.isEmpty) {
        _snack('Ngày ${_d(day)} chưa có hàng nào được nhập.', Colors.orange);
        return;
      }
      await ReceiptExcel.exportDay(day, codes, (r['grand_total'] as num?)?.toInt() ?? 0);
    } on ApiException catch (e) {
      _snack('Không tải được dữ liệu để xuất: ${e.message}', Colors.red);
    } catch (e) {
      _snack('Không xuất được file Excel: $e', Colors.red);
    }
  }

  void _openToto() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const AssistantScreen(initialQuestion: 'Tôi muốn nhập hàng')));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Nhận hàng'),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        actions: [IconButton(tooltip: 'Xuất Excel tổng (cả ngày)', icon: const Icon(Icons.download), onPressed: _loading ? null : _exportDay), IconButton(tooltip: 'Tải lại', icon: const Icon(Icons.refresh), onPressed: _loading ? null : _load)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        onPressed: _openToto,
        icon: const Icon(Icons.add),
        label: const Text('Nhập hàng'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _load(),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Tìm theo mã hàng',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.text.isEmpty ? null : IconButton(icon: const Icon(Icons.clear), onPressed: () { _search.clear(); _load(); }),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(tooltip: 'Lọc theo ngày', icon: const Icon(Icons.calendar_month), onPressed: _pickRange),
          ]),
        ),
        if (_range != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: InputChip(label: Text('Ngày ${_d(_range!.start)}'), onDeleted: () { setState(() => _range = null); _load(); }),
            ),
          ),
        if (!_loading && _error == null && _codes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
            child: Align(alignment: Alignment.centerLeft, child: Text('${_codes.length} mã hàng · tổng đã nhập $_grand', style: TextStyle(color: Colors.grey[700], fontSize: 12.5))),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _loading
                ? ListView(children: const [SizedBox(height: 120), Center(child: CircularProgressIndicator())])
                : _error != null
                    ? ListView(padding: const EdgeInsets.all(24), children: [const SizedBox(height: 60), Icon(Icons.cloud_off, size: 56, color: Colors.grey[400]), const SizedBox(height: 12), Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[700]))])
                    : _codes.isEmpty
                        ? ListView(padding: const EdgeInsets.all(24), children: [
                            const SizedBox(height: 60),
                            Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 12),
                            Text(_search.text.isNotEmpty || _range != null ? 'Không có dòng nhập nào khớp bộ lọc.' : 'Chưa có hàng nào được nhập.', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.grey[700])),
                            const SizedBox(height: 8),
                            Text('Bấm "Nhập hàng", rồi nhắn cho TOT mã hàng, cỡ, màu, số lượng và thời gian nhập. TOT sẽ tổng hợp thành bảng để bạn xác nhận.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[600])),
                          ])
                        : ListView(padding: const EdgeInsets.fromLTRB(12, 4, 12, 90), children: [
                            for (final c in _codes)
                              ReceiptTable(
                                code: '${c['item_code']}',
                                columns: const ['Cỡ', 'Màu', 'SL', 'Thời gian', 'Người nhập'],
                                rows: [
                                  for (final e in (c['entries'] as List).cast<Map>())
                                    [
                                      '${e['size']}'.isEmpty ? '—' : '${e['size']}',
                                      '${e['color']}'.isEmpty ? '—' : '${e['color']}',
                                      '${e['qty']}',
                                      receiptTime(DateTime.parse('${e['received_at']}')),
                                      '${e['operator_name']}'.isEmpty ? '—' : '${e['operator_name']}',
                                    ]
                                ],
                                total: (c['total'] as num).toInt(),
                                onExport: () => _exportTable(c),
                                onDelete: () => _deleteTable(c),
                                onEdit: () => _editTable(c),
                                onRowTap: (i) => _rowMenu(Map<String, dynamic>.from((c['entries'] as List)[i] as Map)),
                              ),
                          ]),
          ),
        ),
      ]),
    );
  }
}

/// Sửa cả bảng của một mã hàng: đổi mã hàng, sửa/xóa/thêm dòng, rồi Lưu một lần (server lưu trọn gói).
class _EditRow {
  final int? id; // null = dòng mới
  final size = TextEditingController();
  final color = TextEditingController();
  final qty = TextEditingController();
  late DateTime at;
  bool timeChanged = false;
  _EditRow({this.id, String size = '', String color = '', int? qty, DateTime? at}) {
    this.size.text = size;
    this.color.text = color;
    this.qty.text = qty == null ? '' : '$qty';
    this.at = at ?? DateTime.now();
    timeChanged = id == null; // dòng mới luôn gửi thời gian
  }
  void dispose() {
    size.dispose();
    color.dispose();
    qty.dispose();
  }
}

class _EditTablePage extends StatefulWidget {
  final Map<String, dynamic> table;
  const _EditTablePage({required this.table});

  @override
  State<_EditTablePage> createState() => _EditTablePageState();
}

class _EditTablePageState extends State<_EditTablePage> {
  late final TextEditingController _code;
  late final List<_EditRow> _rows;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _code = TextEditingController(text: '${widget.table['item_code']}');
    _rows = [
      for (final e in (widget.table['entries'] as List).cast<Map>())
        _EditRow(id: (e['id'] as num).toInt(), size: '${e['size']}', color: '${e['color']}', qty: (e['qty'] as num).toInt(), at: DateTime.parse('${e['received_at']}').toLocal())
    ];
  }

  @override
  void dispose() {
    _code.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');
  String _fmt(DateTime a) => '${_two(a.day)}/${_two(a.month)}/${a.year % 100} ${_two(a.hour)}:${_two(a.minute)}';

  Future<void> _pickTime(_EditRow r) async {
    final d = await showDatePicker(context: context, initialDate: r.at, firstDate: DateTime(DateTime.now().year - 3), lastDate: DateTime.now().add(const Duration(days: 1)), builder: _blueWhiteDatePicker);
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(r.at), builder: _blueWhiteDatePicker);
    if (t == null || !mounted) return;
    setState(() {
      r.at = DateTime(d.year, d.month, d.day, t.hour, t.minute);
      r.timeChanged = true;
    });
  }

  Future<void> _save() async {
    final code = _code.text.trim();
    if (code.isEmpty) return setState(() => _error = 'Cần có mã hàng.');
    if (_rows.isEmpty) return setState(() => _error = 'Bảng cần ít nhất một dòng. Muốn bỏ cả bảng thì quay lại và bấm biểu tượng thùng rác.');
    final rows = <Map<String, dynamic>>[];
    for (var i = 0; i < _rows.length; i++) {
      final r = _rows[i];
      final q = int.tryParse(r.qty.text.trim());
      if (q == null || q < 1) return setState(() => _error = 'Dòng ${i + 1}: số lượng phải là số lớn hơn 0.');
      rows.add({
        if (r.id != null) 'id': r.id,
        'size': r.size.text.trim(),
        'color': r.color.text.trim(),
        'qty': q,
        if (r.timeChanged) 'received_at': r.at.toUtc().toIso8601String(),
      });
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final who = await ApiService.currentOperator;
      await ApiService.rawJson('PUT', '/api/goods-receipts',
          timeout: const Duration(seconds: 15),
          body: {'item_code': '${widget.table['item_code']}', 'new_item_code': code, 'rows': rows, 'operator_name': who.name, 'operator_id': who.id});
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() { _busy = false; _error = 'Không lưu được: ${e.message}'; });
    } catch (_) {
      if (mounted) setState(() { _busy = false; _error = 'Không lưu được: lỗi kết nối.'; });
    }
  }

  InputDecoration _dec(String label) => InputDecoration(labelText: label, isDense: true, border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10));

  @override
  Widget build(BuildContext context) {
    final total = _rows.fold<int>(0, (a, r) => a + (int.tryParse(r.qty.text.trim()) ?? 0));
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('Sửa bảng ${widget.table['item_code']}'),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        actions: [TextButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Đang lưu…' : 'Lưu', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)))],
      ),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        TextField(controller: _code, textCapitalization: TextCapitalization.characters, decoration: _dec('Mã hàng')),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 4),
          child: Text('Đổi sang một mã đã có thì các dòng sẽ gộp vào bảng của mã đó.', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        ),
        for (var i = 0; i < _rows.length; i++)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blue.shade100)),
            child: Column(children: [
              Row(children: [
                Text(_rows[i].id == null ? 'Dòng ${i + 1} (mới)' : 'Dòng ${i + 1}', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.blue[800], fontSize: 13)),
                const Spacer(),
                InkWell(onTap: _busy ? null : () => setState(() => _rows.removeAt(i).dispose()), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.delete_outline, size: 20, color: Colors.red))),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: TextField(controller: _rows[i].size, decoration: _dec('Cỡ'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _rows[i].color, decoration: _dec('Màu'))),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: TextField(controller: _rows[i].qty, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: _dec('Số lượng'))),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(42)),
                    onPressed: _busy ? null : () => _pickTime(_rows[i]),
                    icon: const Icon(Icons.schedule, size: 16),
                    label: Text(_fmt(_rows[i].at), style: const TextStyle(fontSize: 12.5)),
                  ),
                ),
              ]),
            ]),
          ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _busy || _rows.length >= 200 ? null : () => setState(() => _rows.add(_EditRow(size: '', color: ''))),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Thêm dòng'),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(10)),
          child: Row(children: [const Expanded(child: Text('Tổng đã nhập', style: TextStyle(fontWeight: FontWeight.bold))), Text('$total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.blue[900]))]),
        ),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.red))),
        const SizedBox(height: 24),
      ]),
    );
  }
}
