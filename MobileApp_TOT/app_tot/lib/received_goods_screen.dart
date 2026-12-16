import 'package:flutter/material.dart';
import 'package:app_tot/assistant_screen.dart';
import 'package:app_tot/services/api_service.dart';
import 'package:app_tot/widgets/receipt_table.dart';

/// Nhận hàng = sổ nhập hàng. Dữ liệu do TOTO ghi (người dùng nhắn thông tin hàng vừa nhập, bấm Xác nhận).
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

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(context: context, firstDate: DateTime(now.year - 3), lastDate: now.add(const Duration(days: 1)), initialDateRange: _range);
    if (r != null) {
      setState(() => _range = r);
      _load();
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
        actions: [IconButton(tooltip: 'Tải lại', icon: const Icon(Icons.refresh), onPressed: _loading ? null : _load)],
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
            IconButton.filledTonal(tooltip: 'Lọc theo ngày', icon: const Icon(Icons.date_range), onPressed: _pickRange),
          ]),
        ),
        if (_range != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: InputChip(label: Text('${_d(_range!.start)} → ${_d(_range!.end)}'), onDeleted: () { setState(() => _range = null); _load(); }),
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
                            Text('Bấm "Nhập hàng", rồi nhắn cho TOTO mã hàng, cỡ, màu, số lượng và thời gian nhập. TOTO sẽ tổng hợp thành bảng để bạn xác nhận.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[600])),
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
                                onRowTap: (i) => _rowMenu(Map<String, dynamic>.from((c['entries'] as List)[i] as Map)),
                              ),
                          ]),
          ),
        ),
      ]),
    );
  }
}
