import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/api_service.dart';
import 'widgets/factory_banner.dart';

/// Bản đồ vị trí xe trực tiếp (chỉ xem). Vẽ từ node + đường của bản đồ đã chọn.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  Map<String, dynamic>? _map;
  List<Map<String, dynamic>> _agvs = [];
  String? _mapId;
  String? _floorId;
  bool _schematic = false;
  String? _error;
  Timer? _timer;
  bool _fetching = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _mapId = prefs.getString('selected_map_id');
    if (!mounted) return;
    if (_mapId == null || _mapId!.isEmpty) {
      setState(() => _error = 'Chưa chọn nhà máy trong Cài đặt');
      return;
    }
    await _refresh();
    if (mounted) _timer = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
  }

  Future<void> _refresh() async {
    if (_fetching) return;
    _fetching = true;
    try {
      final map = _map ?? await ApiService.getMapDetail(_mapId!);
      final agvs = await ApiService.getAgvPositions(_mapId!);
      if (!mounted) return;
      setState(() {
        if (_map == null) {
          _map = map;
          // Cùng quy ước với web: toạ độ lớn = bản vẽ sơ đồ, nhỏ = toạ độ SLAM (đổi trục)
          _schematic = _list(map['robot_points']).any((p) => _num(p['x']).abs() > 100 || _num(p['y']).abs() > 100);
          final floors = _list(map['floors']);
          if (floors.isNotEmpty) _floorId = floors.first['id'].toString();
        }
        _agvs = agvs;
        _error = null;
      });
    } catch (e) {
      if (mounted) {
        // Không giữ vị trí cũ trên màn hình: dễ tưởng nhầm là vị trí hiện tại
        setState(() {
          _agvs = [];
          _error = 'Không tải được bản đồ: ${e is ApiException ? e.message : e}';
        });
      }
    } finally {
      _fetching = false;
    }
  }

  static List<Map<String, dynamic>> _list(dynamic v) => List<Map<String, dynamic>>.from(v ?? []);
  static double _num(dynamic v) => (v as num?)?.toDouble() ?? 0;

  @override
  Widget build(BuildContext context) {
    final map = _map;
    final floors = _list(map?['floors']);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        title: const Text('Bản đồ AGV', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(children: [
        const FactoryBanner(),
        if (_error != null)
          Container(
            width: double.infinity,
            color: Colors.red[50],
            padding: const EdgeInsets.all(10),
            child: Text(_error!, style: TextStyle(color: Colors.red[900])),
          ),
        if (floors.length > 1)
          Padding(
            padding: const EdgeInsets.all(6),
            child: Wrap(spacing: 6, children: [
              for (final f in floors)
                ChoiceChip(
                  label: Text('${f['name'] ?? f['id']}'),
                  selected: _floorId == f['id'].toString(),
                  onSelected: (_) => setState(() => _floorId = f['id'].toString()),
                ),
            ]),
          ),
        Expanded(
          child: map == null
              ? Center(child: _error == null ? const CircularProgressIndicator() : const SizedBox())
              : InteractiveViewer(
                  maxScale: 8,
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _MapPainter(map, _agvs, floors.length > 1 ? _floorId : null, _schematic),
                  ),
                ),
        ),
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('Xanh lá: đang chạy · Xanh dương: đang dừng · Đỏ: có cảnh báo · Xe offline không hiện',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.grey)),
        ),
      ]),
    );
  }
}

class _MapPainter extends CustomPainter {
  final Map<String, dynamic> map;
  final List<Map<String, dynamic>> agvs;
  final String? floorId; // null = bản đồ 1 tầng
  final bool schematic;
  _MapPainter(this.map, this.agvs, this.floorId, this.schematic);

  Offset _world(dynamic x, dynamic y) {
    final dx = (x as num?)?.toDouble() ?? 0, dy = (y as num?)?.toDouble() ?? 0;
    return schematic ? Offset(dx, dy) : Offset(dy, dx);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final floors = List<Map<String, dynamic>>.from(map['floors'] ?? []);
    final floorIds = floors.map((f) => f['id'].toString()).toSet();
    String floorOf(dynamic id) {
      final f = id?.toString() ?? '';
      return floorIds.contains(f) ? f : (floors.isEmpty ? '' : floors.first['id'].toString());
    }

    bool onFloor(Map p) => floorId == null || floorOf(p['floor_id']) == floorId;

    final allNodes = List<Map<String, dynamic>>.from(map['robot_points'] ?? []);
    final nodeFloor = {for (final n in allNodes) n['name_id'].toString(): floorOf(n['floor_id'])};
    final nodes = allNodes.where(onFloor).toList();
    if (nodes.isEmpty) return;

    final points = [for (final n in nodes) _world(n['x'], n['y'])];
    var bounds = Rect.fromPoints(points.first, points.first);
    for (final p in points) {
      bounds = bounds.expandToInclude(Rect.fromPoints(p, p));
    }
    const pad = 28.0;
    final scale = math.min((size.width - 2 * pad) / math.max(bounds.width, 1e-6),
        (size.height - 2 * pad) / math.max(bounds.height, 1e-6));
    final offset = size.center(Offset.zero) - bounds.center * scale;
    Offset at(Offset world) => world * scale + offset;

    final road = Paint()
      ..color = const Color(0xFFB0BEC5)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    for (final r in List<Map<String, dynamic>>.from(map['roads'] ?? []).where(onFloor)) {
      canvas.drawLine(at(_world(r['point_start_x'], r['point_start_y'])),
          at(_world(r['point_end_x'], r['point_end_y'])), road);
    }
    for (final b in List<Map<String, dynamic>>.from(map['benziers'] ?? []).where(onFloor)) {
      final p0 = at(_world(b['point_start_x'], b['point_start_y']));
      final c1 = at(_world(b['curve_point_start_x'], b['curve_point_start_y']));
      final c2 = at(_world(b['curve_point_end_x'], b['curve_point_end_y']));
      final p1 = at(_world(b['point_end_x'], b['point_end_y']));
      canvas.drawPath(
          Path()
            ..moveTo(p0.dx, p0.dy)
            ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p1.dx, p1.dy),
          road);
    }

    final dot = Paint()..color = const Color(0xFF607D8B);
    for (var i = 0; i < nodes.length; i++) {
      final p = at(points[i]);
      canvas.drawCircle(p, 3.5, dot);
      _text(canvas, nodes[i]['name_id'].toString(), p + const Offset(0, 10), 9, Colors.grey[700]!);
    }

    for (final a in agvs) {
      if (a['has_position'] != true) continue;
      if (floorId != null) {
        final f = a['floor_id']?.toString() ?? nodeFloor[a['current_node']?.toString()];
        if (f != null && f != floorId) continue;
      }
      final p = at(_world(a['x'], a['y']));
      final color = a['alert'] != null
          ? Colors.red
          : a['driving'] == true
              ? const Color(0xFF2E7D32)
              : const Color(0xFF1565C0);
      canvas.drawCircle(p, 11, Paint()..color = color.withOpacity(0.25));
      canvas.drawCircle(p, 7, Paint()..color = color);
      _text(canvas, a['agv_id'].toString(), p - const Offset(0, 18), 12, color, bold: true);
    }
  }

  void _text(Canvas canvas, String text, Offset center, double size, Color color, {bool bold = false}) {
    final painter = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(fontSize: size, color: color, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, center - Offset(painter.width / 2, painter.height / 2));
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.agvs != agvs || old.floorId != floorId || old.map != map;
}
