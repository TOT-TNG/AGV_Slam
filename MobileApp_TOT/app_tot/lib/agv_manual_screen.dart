import 'dart:async';
import 'package:flutter/material.dart';
import 'services/api_service.dart';

/// Điều khiển thủ công MỘT Line AGV — tương đương tab "Điều khiển thủ công" của trang Quản lý AGV trên Web
/// (D-pad, tốc độ, Lidar, chạy thử tới thẻ, âm thanh/đèn, móc hàng, gán vị trí). Không có thang máy / cửa tự động.
class AgvManualScreen extends StatefulWidget {
  final Map<String, dynamic> agv;
  /// robot_points của bản đồ xe đang dùng: {name_id, name} — để chọn node khi gán vị trí.
  final List<Map<String, dynamic>> nodes;

  const AgvManualScreen({super.key, required this.agv, required this.nodes});

  @override
  State<AgvManualScreen> createState() => _AgvManualScreenState();
}

class _AgvManualScreenState extends State<AgvManualScreen> {
  static const _blue = Color(0xFF1565C0);

  late Map<String, dynamic> _agv = widget.agv;
  Timer? _poll;
  Timer? _hold;
  bool _manualOn = false;
  bool _advOpen = false;
  static const String _advPassword = 'TNG12345'; // đổi mật khẩu mở phần Nâng cao tại đây
  bool _cooldown = false;
  double _speed = 150;
  String _lidarMode = 'auto';
  String _status = '';
  Color _statusColor = Colors.grey;
  final _nodeCtrl = TextEditingController();
  String? _overrideNode;

  String get _id => _agv['agv_id']?.toString() ?? '';
  bool get _offline => _agv['connection'] == 'OFFLINE';

  @override
  void initState() {
    super.initState();
    _overrideNode = _agv['current_node']?.toString();
    if (!widget.nodes.any((n) => n['name_id']?.toString() == _overrideNode)) _overrideNode = null;
    _loadLidar();
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => _refresh());
  }

  @override
  void dispose() {
    _poll?.cancel();
    _hold?.cancel();
    _nodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final data = await ApiService.getAgvList();
      final all = List<Map<String, dynamic>>.from(data['agvs'] ?? []);
      final me = all.where((a) => a['agv_id']?.toString() == _id);
      if (me.isNotEmpty && mounted) setState(() => _agv = me.first);
    } catch (_) {}
  }

  Future<void> _toggleAdvanced() async {
    if (_advOpen) {
      setState(() => _advOpen = false);
      return;
    }
    final ctrl = TextEditingController();
    bool show = false;
    String? err;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        void submit() {
          if (ctrl.text.trim() == _advPassword) {
            Navigator.pop(ctx, true);
          } else {
            setD(() => err = 'Sai mật khẩu');
          }
        }

        return AlertDialog(
          title: const Text('Nhập mật khẩu'),
          content: TextField(
            controller: ctrl,
            obscureText: !show,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              hintText: 'Mật khẩu phần Nâng cao',
              errorText: err,
              suffixIcon: IconButton(
                icon: Icon(show ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setD(() => show = !show),
              ),
            ),
            onSubmitted: (_) => submit(),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
            FilledButton(onPressed: submit, child: const Text('Mở')),
          ],
        );
      }),
    );
    if (mounted && ok == true) setState(() => _advOpen = true);
  }

  Widget _advancedPanel(List<Widget> children) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(children: [
        ListTile(
          leading: Icon(_advOpen ? Icons.lock_open : Icons.lock, color: const Color(0xFF6A1B9A)),
          title: const Text('Nâng cao (Lidar, chạy thử)', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(_advOpen ? 'Bấm để thu gọn' : 'Cần mật khẩu để mở', style: const TextStyle(fontSize: 11)),
          trailing: Icon(_advOpen ? Icons.expand_less : Icons.expand_more),
          onTap: _toggleAdvanced,
        ),
        if (_advOpen) Padding(padding: const EdgeInsets.fromLTRB(8, 0, 8, 8), child: Column(children: children)),
      ]),
    );
  }

  Future<void> _loadLidar() async {
    try {
      final m = await ApiService.getManualLidar(_id);
      if (mounted) setState(() => _lidarMode = m);
    } catch (_) {}
  }

  void _say(String text, [Color color = Colors.grey]) {
    if (!mounted) return;
    setState(() { _status = text; _statusColor = color; });
  }

  String _err(Object e) => e is ApiException ? e.message : 'Mất kết nối';

  // ── D-pad: giữ nút = lặp lệnh mỗi 500 ms, giống Web ──────────────────────────
  static const _labels = {
    'up': '↑ Tiến', 'down': '↓ Lùi', 'left': '← Rẽ trái', 'right': '→ Rẽ phải', 'stop': '■ Dừng',
  };

  void _startHold(String action) {
    if (!_manualOn || _offline) return;
    _send(action);
    _hold?.cancel();
    _hold = Timer.periodic(const Duration(milliseconds: 500), (_) => _send(action));
  }

  void _stopHold() {
    _hold?.cancel();
    _hold = null;
  }

  Future<void> _send(String action) async {
    if (_cooldown && action != 'stop') return;
    _cooldown = true;
    _say(_labels[action] ?? action, _blue);
    try {
      await ApiService.manualControl(_id, action, _speed.round());
    } catch (e) {
      _say('✗ ${_err(e)}', Colors.red);
    }
    Future.delayed(const Duration(milliseconds: 350), () => _cooldown = false);
  }

  Future<void> _setLidar(String mode) async {
    try {
      await ApiService.setManualLidar(_id, mode);
      if (mounted) setState(() => _lidarMode = mode);
    } catch (e) {
      _say('✗ ${_err(e)}', Colors.red);
    }
  }

  Future<void> _testDrive() async {
    final node = _nodeCtrl.text.trim();
    if (node.isEmpty) { _say('Nhập số thẻ trước đã', Colors.red); return; }
    _say('→ Đang chạy tới thẻ $node…', _blue);
    try {
      await ApiService.testDriveToNode(_id, node, _speed.round());
    } catch (e) {
      _say('✗ ${_err(e)}', Colors.red);
    }
  }

  Future<void> _testDriveCancel() async {
    try {
      await ApiService.testDriveCancel(_id);
      _say('■ Đã dừng');
    } catch (e) {
      _say('✗ ${_err(e)}', Colors.red);
    }
  }

  Future<void> _action(int code, String label) async {
    _say('⟳ $label…', _blue);
    try {
      await ApiService.lineAction(_id, code);
      _say('✓ $label', Colors.green);
    } catch (e) {
      _say('✗ ${_err(e)}', Colors.red);
    }
  }

  Future<void> _override() async {
    final node = _overrideNode;
    if (node == null || node.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gán vị trí xe'),
        content: Text('Coi xe $_id đang đứng ở node $node?\nChỉ dùng khi xe thật sự đang ở đó.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Gán')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiService.overridePosition(_id, node);
      _say('✓ Đã gán vị trí → Node $node', Colors.green);
      _refresh();
    } catch (e) {
      _say('✗ ${_err(e)}', Colors.red);
    }
  }

  // ── UI ────────────────────────────────────────────────────────────────────────

  Widget _section(String title, IconData icon, Widget child) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 18, color: _blue),
            const SizedBox(width: 6),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ]),
          const SizedBox(height: 10),
          child,
        ]),
      );

  Widget _padBtn(String action, IconData icon, {Color? color}) {
    final enabled = _manualOn && !_offline;
    return Listener(
      onPointerDown: (_) => _startHold(action),
      onPointerUp: (_) => _stopHold(),
      onPointerCancel: (_) => _stopHold(),
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: enabled ? (color ?? _blue) : Colors.grey[300],
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Colors.white, size: 34),
        ),
      ),
    );
  }

  Widget _dpad() {
    return Opacity(
      opacity: _manualOn && !_offline ? 1 : 0.4,
      child: SizedBox(
        width: 240,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            const Spacer(),
            Expanded(child: _padBtn('up', Icons.arrow_upward)),
            const Spacer(),
          ]),
          Row(children: [
            Expanded(child: _padBtn('left', Icons.turn_left)),
            Expanded(child: _padBtn('stop', Icons.stop, color: Colors.red)),
            Expanded(child: _padBtn('right', Icons.turn_right)),
          ]),
          Row(children: [
            const Spacer(),
            Expanded(child: _padBtn('down', Icons.arrow_downward)),
            const Spacer(),
          ]),
        ]),
      ),
    );
  }

  Widget _btn(String label, IconData icon, VoidCallback? onTap, {Color color = _blue}) => OutlinedButton.icon(
        icon: Icon(icon, size: 16, color: color),
        label: Text(label, style: TextStyle(color: color, fontSize: 12)),
        style: OutlinedButton.styleFrom(side: BorderSide(color: color.withOpacity(0.5))),
        onPressed: _offline ? null : onTap,
      );

  Widget _grid(List<Widget> kids, int cols) => GridView.count(
        crossAxisCount: cols,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: cols == 3 ? 2.6 : 3.4,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        children: kids,
      );

  @override
  Widget build(BuildContext context) {
    final battery = (_agv['battery'] as num?)?.round();
    final node = _agv['current_node']?.toString();
    final lidarHint = const {
      'auto': 'Theo cấu hình "Tắt Lidar" của node xe đang đứng.',
      'on': 'Lidar BẬT liên tục cho tới khi bạn đổi.',
      'off': 'Lidar TẮT liên tục cho tới khi bạn bật lại. Khi hệ thống gửi lệnh chạy, Lidar tự bật lại.',
    }[_lidarMode]!;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F8),
      appBar: AppBar(
        backgroundColor: _blue,
        foregroundColor: Colors.white,
        title: Text('Thủ công — $_id'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // Trạng thái xe
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: _offline ? Colors.grey[200] : Colors.green[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(children: [
              Icon(_offline ? Icons.wifi_off : Icons.wifi, size: 16, color: _offline ? Colors.grey : Colors.green),
              const SizedBox(width: 6),
              Text(_offline ? 'Offline' : 'Online', style: const TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              const Icon(Icons.location_on, size: 15, color: Colors.grey),
              Text(' ${node == null || node == 'null' || node.isEmpty ? '—' : node}'),
              if (battery != null) ...[
                const SizedBox(width: 14),
                const Icon(Icons.battery_full, size: 15, color: Colors.grey),
                Text(' $battery%'),
              ],
              if (battery == null && !_offline) ...[
                const SizedBox(width: 14),
                Icon((_agv['battery_low'] == true || _agv['battery_blocking'] == true) ? Icons.battery_alert : Icons.battery_full,
                    size: 15,
                    color: (_agv['battery_low'] == true || _agv['battery_blocking'] == true) ? Colors.red : Colors.grey),
                Text((_agv['battery_low'] == true || _agv['battery_blocking'] == true) ? ' Pin yếu' : ' Pin bình thường'),
              ],
            ]),
          ),

          _section('Điều khiển thủ công', Icons.gamepad, Column(children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: _manualOn,
              title: Text(_manualOn ? 'TẮT điều khiển thủ công' : 'BẬT điều khiển thủ công',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              onChanged: _offline ? null : (v) {
                if (!v) { _stopHold(); }
                setState(() => _manualOn = v);
              },
            ),
            const SizedBox(height: 4),
            _dpad(),
            const SizedBox(height: 6),
            Text('Giữ nút để lặp lệnh · ↑ Tiến · ↓ Lùi · ← Rẽ trái · → Rẽ phải · ■ Dừng',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
            const SizedBox(height: 8),
            Text(_status.isEmpty ? ' ' : _status,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _statusColor)),
          ])),

          _section('Tốc độ', Icons.speed, Column(children: [
            Row(children: [
              Expanded(
                child: Slider(
                  min: 50, max: 255, divisions: 41,
                  value: _speed,
                  onChanged: (v) => setState(() => _speed = v),
                ),
              ),
              SizedBox(width: 36, child: Text('${_speed.round()}', style: const TextStyle(fontWeight: FontWeight.bold))),
            ]),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Chậm (50)', style: TextStyle(fontSize: 10, color: Colors.grey[600])),
              Text('Nhanh (255)', style: TextStyle(fontSize: 10, color: Colors.grey[600])),
            ]),
          ])),

          _advancedPanel(<Widget>[
          _section('Lidar khi lái thủ công', Icons.radar, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'auto', label: Text('Tự động')),
                  ButtonSegment(value: 'on', label: Text('BẬT')),
                  ButtonSegment(value: 'off', label: Text('TẮT')),
                ],
                selected: {_lidarMode},
                onSelectionChanged: _offline ? null : (s) => _setLidar(s.first),
              ),
            ),
            const SizedBox(height: 6),
            Text(lidarHint, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
          ])),

          _section('Chạy thử đến node', Icons.flag, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Nhập số thẻ cần dừng — xe chạy tiến tới khi đọc đúng thẻ đó thì tự dừng, không cần bản đồ/tuyến đường.',
                style: TextStyle(fontSize: 11, color: Colors.grey[600])),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _nodeCtrl,
                  decoration: const InputDecoration(
                      hintText: 'Số thẻ, vd: 16', isDense: true, border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                  icon: const Icon(Icons.play_arrow, size: 16),
                  label: const Text('Đi'),
                  onPressed: _offline ? null : _testDrive),
              const SizedBox(width: 6),
              FilledButton.icon(
                  icon: const Icon(Icons.stop, size: 16),
                  label: const Text('Dừng'),
                  style: FilledButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: _offline ? null : _testDriveCancel),
            ]),
          ])),
          ]),

          _section('Âm thanh / Đèn', Icons.volume_up, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Âm thanh', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            _grid([
              _btn('Bắt đầu', Icons.play_circle, () => _action(22, 'Bắt đầu nhạc')),
              _btn('Dừng nhạc', Icons.stop_circle, () => _action(23, 'Dừng nhạc')),
              _btn('Xin liễu', Icons.notifications, () => _action(24, 'Nhạc xin liễu')),
              _btn('Mở cửa', Icons.door_front_door, () => _action(25, 'Nhạc mở cửa')),
              _btn('Xin rẽ', Icons.turn_right, () => _action(26, 'Nhạc xin rẽ')),
              _btn('Tắt nhạc', Icons.volume_off, () => _action(27, 'Tắt nhạc'), color: Colors.red),
            ], 2),
            const SizedBox(height: 10),
            const Text('Đèn', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            _grid([
              _btn('Vàng', Icons.warning_amber, () => _action(32, 'Đèn vàng'), color: Colors.amber[800]!),
              _btn('Xanh', Icons.check_circle, () => _action(33, 'Đèn xanh'), color: Colors.green),
              _btn('Tắt', Icons.highlight_off, () => _action(34, 'Tắt đèn'), color: Colors.red),
            ], 3),
          ])),

          _section('Móc hàng', Icons.conveyor_belt, Row(children: [
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.arrow_upward),
                label: const Text('NÂNG móc'),
                style: FilledButton.styleFrom(backgroundColor: Colors.green, padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: _offline ? null : () => _action(30, 'Nâng móc'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.arrow_downward),
                label: const Text('HẠ móc'),
                style: FilledButton.styleFrom(backgroundColor: Colors.orange, padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: _offline ? null : () => _action(31, 'Hạ móc'),
              ),
            ),
          ])),

          _section('Gán lại vị trí xe', Icons.edit_location_alt, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Dùng khi xe bị đẩy sang chỗ khác hoặc server hiểu sai vị trí.',
                style: TextStyle(fontSize: 11, color: Colors.grey[600])),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _overrideNode,
                  decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                  hint: const Text('-- Chọn node --'),
                  items: widget.nodes.map((n) {
                    final id = n['name_id']?.toString() ?? '';
                    final name = (n['name']?.toString() ?? '').trim();
                    return DropdownMenuItem(
                        value: id, child: Text(name.isEmpty || name == id ? id : '$id — $name', overflow: TextOverflow.ellipsis));
                  }).toList(),
                  onChanged: (v) => setState(() => _overrideNode = v),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _offline || _overrideNode == null ? null : _override, child: const Text('Gán')),
            ]),
          ])),
        ],
      ),
    );
  }
}
