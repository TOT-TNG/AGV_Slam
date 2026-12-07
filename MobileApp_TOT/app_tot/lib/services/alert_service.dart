import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'agv_status.dart';
import 'api_service.dart';

class AgvAlert {
  final String agvId;
  final String type; // confirm | stuck | offline | battery | system
  final String message;
  final String? confirm; // loại xác nhận khi type == 'confirm'
  const AgvAlert(this.agvId, this.type, this.message, {this.confirm});
  String get key => '$agvId|$type';
}

/// Theo dõi xe khi app đang mở và báo ngay khi phát sinh sự cố mới.
/// Không phải thông báo đẩy: tắt app thì không nhận được.
class AlertService extends ChangeNotifier {
  AlertService._();
  static final AlertService instance = AlertService._();

  /// Gắn vào MaterialApp để hiện cảnh báo trên mọi màn hình.
  static final messengerKey = GlobalKey<ScaffoldMessengerState>();

  static const stuckAfter = Duration(seconds: 60);

  Timer? _timer;
  bool _fetching = false;
  int _generation = 0;
  Set<String>? _known; // null = lần quét đầu, chỉ ghi nhận
  List<AgvAlert> alerts = const [];
  bool serverError = false;

  void start() {
    if (_timer != null) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => refresh());
    refresh();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    reset();
  }

  /// Gọi khi đổi nhà máy / máy chủ.
  void reset() {
    _generation++;
    _known = null;
    alerts = const [];
    serverError = false;
    StillTracker.instance.clear();
    notifyListeners();
  }

  Future<void> refresh() async {
    if (_fetching) return;
    _fetching = true;
    final generation = _generation;
    try {
      final prefs = await SharedPreferences.getInstance();
      final mapId = prefs.getString('selected_map_id');
      final data = await ApiService.getAgvList();
      if (generation != _generation) return; // kết quả của nhà máy cũ
      final found = <AgvAlert>[];
      for (final agv in List<Map<String, dynamic>>.from(data['agvs'] ?? [])) {
        if (mapId != null && mapId.isNotEmpty && agv['map_id']?.toString() != mapId) continue;
        StillTracker.instance.update(agv);
        found.addAll(_alertsOf(agv));
      }
      final fresh = _known == null ? const <AgvAlert>[] : found.where((a) => !_known!.contains(a.key)).toList();
      _known = found.map((a) => a.key).toSet();
      alerts = found;
      serverError = false;
      notifyListeners();
      if (fresh.isNotEmpty) _announce(fresh);
    } catch (_) {
      if (generation == _generation) {
        serverError = true;
        notifyListeners();
      }
    } finally {
      _fetching = false;
    }
  }

  List<AgvAlert> _alertsOf(Map<String, dynamic> agv) {
    final id = agv['agv_id'].toString();
    if (agv['connection'] != 'ONLINE') return [AgvAlert(id, 'offline', 'Mất kết nối')];
    final out = <AgvAlert>[];
    final kind = confirmKind(agv);
    if (kind != null) {
      final what = {'hook': 'móc hàng', 'picking': 'lấy hàng', 'delivering': 'giao hàng'}[kind];
      out.add(AgvAlert(id, 'confirm', 'Chờ xác nhận $what', confirm: kind));
    }
    final still = StillTracker.instance.stillFor(id);
    if (still >= stuckAfter) out.add(AgvAlert(id, 'stuck', 'Đứng yên ${formatDuration(still)} khi đang có lệnh'));
    final battery = agv['battery'] as num?;
    if (agv['battery_low'] == true) {
      out.add(AgvAlert(id, 'battery', 'Pin yếu${battery == null ? '' : ' (${battery.toInt()}%)'}'));
    }
    final system = (agv['alert'] as Map?)?['message']?.toString();
    if (system != null && system.isNotEmpty) out.add(AgvAlert(id, 'system', system));
    return out;
  }

  void _announce(List<AgvAlert> fresh) {
    final first = fresh.first;
    final more = fresh.length > 1 ? ' (+${fresh.length - 1} cảnh báo khác)' : '';
    messengerKey.currentState?.showSnackBar(SnackBar(
      content: Text('⚠ ${first.agvId}: ${first.message}$more'),
      backgroundColor: first.type == 'confirm' ? const Color(0xFF1565C0) : const Color(0xFFC62828),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 6),
    ));
  }
}
