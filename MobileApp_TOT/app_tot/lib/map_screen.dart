import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/api_service.dart';
import 'widgets/factory_title.dart';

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
  bool _fullScreen = false;
  final _view = TransformationController();
  Size _viewSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _view.dispose();
    if (_fullScreen) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _setFullScreen(bool on) {
    SystemChrome.setEnabledSystemUIMode(on ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
    setState(() {
      _fullScreen = on;
      _view.value = Matrix4.identity(); // khung nhìn đổi kích thước → vẽ vừa khít lại
    });
  }

  /// Phóng to / thu nhỏ quanh tâm khung nhìn.
  void _zoom(double factor) {
    final scale = _view.value.getMaxScaleOnAxis();
    final target = (scale * factor).clamp(1.0, 8.0);
    if (target <= 1.0) {
      _view.value = Matrix4.identity();
      return;
    }
    final center = _viewSize.center(Offset.zero);
    _view.value = (Matrix4.identity()
          ..translate(center.dx, center.dy)
          ..scale(target / scale)
          ..translate(-center.dx, -center.dy)) *
        _view.value;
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
    final floors = _list(_map?['floors']);
    // Đang toàn màn hình thì nút Back chỉ thoát toàn màn hình
    return PopScope(
      canPop: !_fullScreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setFullScreen(false);
      },
      child: _fullScreen ? _buildFullScreen(floors) : _buildNormal(floors),
    );
  }

  Widget _buildNormal(List<Map<String, dynamic>> floors) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const FactoryTitle('Bản đồ AGV'),
        actions: [
          IconButton(
            tooltip: 'Toàn màn hình (xoay ngang)',
            icon: const Icon(Icons.fullscreen, size: 30),
            onPressed: _map == null ? null : () => _setFullScreen(true),
          ),
        ],
      ),
      body: Column(children: [
        if (_error != null) _errorBar(),
        if (floors.length > 1) _floorChips(floors),
        Expanded(child: _mapView(floors)),
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('Xanh lá: đang chạy · Xanh dương: đang dừng · Đỏ: có cảnh báo · Xe offline không hiện',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.grey)),
        ),
      ]),
    );
  }

  /// Màn hình đang dọc thì tự xoay nội dung 90° — chạy được cả trên bản web, nơi không khoá được hướng máy.
  Widget _buildFullScreen(List<Map<String, dynamic>> floors) {
    final portrait = MediaQuery.of(context).orientation == Orientation.portrait;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: RotatedBox(
          quarterTurns: portrait ? 1 : 0,
          child: Stack(children: [
            Positioned.fill(child: _mapView(floors)),
            if (_error != null) Positioned(left: 0, right: 0, bottom: 0, child: _errorBar()),
            if (floors.length > 1) Positioned(left: 8, top: 4, child: _floorChips(floors)),
            Positioned(
              right: 8,
              top: 8,
              child: IconButton.filled(
                tooltip: 'Thoát toàn màn hình',
                icon: const Icon(Icons.fullscreen_exit),
                onPressed: () => _setFullScreen(false),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _errorBar() => Container(
        width: double.infinity,
        color: Colors.red[50],
        padding: const EdgeInsets.all(10),
        child: Text(_error!, style: TextStyle(color: Colors.red[900])),
      );

  Widget _floorChips(List<Map<String, dynamic>> floors) => Padding(
        padding: const EdgeInsets.all(6),
        child: Wrap(spacing: 6, children: [
          for (final f in floors)
            ChoiceChip(
              label: Text('${f['name'] ?? f['id']}'),
              selected: _floorId == f['id'].toString(),
              onSelected: (_) => setState(() => _floorId = f['id'].toString()),
            ),
        ]),
      );

  Widget _mapView(List<Map<String, dynamic>> floors) {
    final map = _map;
    if (map == null) {
      return Center(child: _error == null ? const CircularProgressIndicator() : const SizedBox());
    }
    return LayoutBuilder(builder: (_, constraints) {
      _viewSize = constraints.biggest;
      return Stack(children: [
        Positioned.fill(
          child: InteractiveViewer(
            transformationController: _view,
            maxScale: 8,
            child: CustomPaint(
              size: constraints.biggest,
              painter: _MapPainter(map, _agvs, floors.length > 1 ? _floorId : null, _schematic),
            ),
          ),
        ),
        Positioned(
          right: 8,
          bottom: 8,
          child: Column(children: [
            IconButton.filledTonal(tooltip: 'Phóng to', icon: const Icon(Icons.add), onPressed: () => _zoom(1.5)),
            const SizedBox(height: 4),
            IconButton.filledTonal(
                tooltip: 'Thu nhỏ', icon: const Icon(Icons.remove), onPressed: () => _zoom(1 / 1.5)),
          ]),
        ),
      ]);
    });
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

    // Khu vực (hình khối vẽ trong trình chỉnh sửa): cùng toạ độ thế giới với node, chỉ để hiển thị
    // Khối lưu tầng ở trường 'floor' (node/đường thì 'floor_id'); thiếu cả hai thì xếp vào tầng đầu như node
    final zones = List<Map<String, dynamic>>.from(map['zones'] ?? [])
        .where((z) => floorId == null || floorOf(z['floor'] ?? z['floor_id']) == floorId)
        .toList();
    List<Offset> zonePts(Map z) =>
        [for (final q in (z['points'] as List? ?? const [])) _world((q as List)[0], q[1])];

    final points = [for (final n in nodes) _world(n['x'], n['y'])];
    var bounds = Rect.fromPoints(points.first, points.first);
    for (final p in points) {
      bounds = bounds.expandToInclude(Rect.fromPoints(p, p));
    }
    for (final z in zones) {
      for (final p in zonePts(z)) {
        bounds = bounds.expandToInclude(Rect.fromPoints(p, p));
      }
    }
    const pad = 28.0;
    final scale = math.min((size.width - 2 * pad) / math.max(bounds.width, 1e-6),
        (size.height - 2 * pad) / math.max(bounds.height, 1e-6));
    final offset = size.center(Offset.zero) - bounds.center * scale;
    Offset at(Offset world) => world * scale + offset;

    for (final z in zones) {
      _drawZone(canvas, z, [for (final p in zonePts(z)) at(p)], scale);   // dưới đường và node
    }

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

  static Color _hex(dynamic v) {
    final h = (v?.toString() ?? '').replaceFirst('#', '');
    final n = h.length == 6 ? int.tryParse(h, radix: 16) : null;
    return Color(0xFF000000 | (n ?? 0x3B82F6));
  }

  void _drawZone(Canvas canvas, Map z, List<Offset> pts, double scale) {
    final minPts = z['shape'] == 'poly' ? 3 : 2;
    if (pts.length < minPts) return;
    final color = _hex(z['color']);
    final style = z['style']?.toString() ?? 'fill';
    Path shape;
    Rect box;
    if (z['shape'] == 'poly') {
      shape = Path()..addPolygon(pts, true);
      box = shape.getBounds();
    } else {
      box = Rect.fromPoints(pts[0], pts[1]);
      shape = z['shape'] == 'ellipse'
          ? (Path()..addOval(box))
          : (Path()..addRRect(RRect.fromRectAndRadius(box, Radius.circular(math.min(12.0, math.min(box.width, box.height) / 4)))));
    }
    if (style == 'fill') {
      final a = ((z['fill'] as num?)?.toDouble() ?? 0.16).clamp(0.0, 1.0);
      canvas.drawPath(shape, Paint()..color = color.withOpacity(a));
    }
    if (style != 'text') {
      final line = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      if (style == 'dashed') {
        for (final m in shape.computeMetrics()) {
          for (double d = 0; d < m.length; d += 12) {
            canvas.drawPath(m.extractPath(d, math.min(d + 7, m.length)), line);
          }
        }
      } else {
        canvas.drawPath(shape, line);
      }
    }
    final text = z['text']?.toString() ?? '';
    if (text.isEmpty) return;
    final size = math.max(9.0, ((z['text_size'] as num?)?.toDouble() ?? 0) * scale);
    final lines = text.split('\n'), lh = size * 1.25;
    final pos = z['text_pos']?.toString() ?? 'mid';
    final y0 = pos == 'top'
        ? box.top + size * 1.1
        : pos == 'bottom'
            ? box.bottom - size * 0.9 - (lines.length - 1) * lh
            : box.center.dy - (lines.length - 1) * lh / 2;
    final textColor = Color.lerp(color, Colors.black87, 0.55)!;
    for (var i = 0; i < lines.length; i++) {
      _text(canvas, lines[i], Offset(box.center.dx, y0 + i * lh), size, textColor, bold: true);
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
