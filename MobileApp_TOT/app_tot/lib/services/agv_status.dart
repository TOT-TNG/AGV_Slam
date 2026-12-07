/// Quy tắc đọc trạng thái xe dùng chung cho các màn hình.

/// 'hook' | 'picking' | 'delivering' khi xe chờ người xác nhận (giống thanh xác nhận trên web).
String? confirmKind(Map<String, dynamic> agv) {
  final hookTarget = agv['agv_type_raw'] == 'tow' ? 'raised' : 'lowered';
  if (agv['hook_pending'] == 'pickup' && agv['hook_state'] != hookTarget) return 'hook';
  final lifecycle = agv['task_lifecycle'];
  if (lifecycle == 'picking' || lifecycle == 'delivering') return lifecycle as String;
  return null;
}

/// Xe đứng yên vì đang trong bước lấy/giao/móc hàng (không phải bị kẹt).
bool isWaitingConfirm(Map<String, dynamic> agv) => agv['hook_pending'] != null || confirmKind(agv) != null;

/// Theo dõi xe đứng yên khi đang có lệnh. Thời gian tính từ lúc app bắt đầu quan sát.
class StillTracker {
  StillTracker._();
  static final StillTracker instance = StillTracker._();

  final Map<String, (String, DateTime)> _since = {};

  void update(Map<String, dynamic> agv) {
    final id = agv['agv_id'].toString();
    final run = agv['running_cmd'] as Map?;
    if (run == null || agv['driving'] == true || agv['connection'] != 'ONLINE' || isWaitingConfirm(agv)) {
      _since.remove(id);
      return;
    }
    final key = '${run['cmd_id']}@${agv['current_node']}';
    if (_since[id]?.$1 != key) _since[id] = (key, DateTime.now());
  }

  Duration stillFor(String agvId) {
    final since = _since[agvId]?.$2;
    return since == null ? Duration.zero : DateTime.now().difference(since);
  }

  void clear() => _since.clear();
}

String formatDuration(Duration d) =>
    d.inMinutes > 0 ? '${d.inMinutes}p ${d.inSeconds % 60}s' : '${d.inSeconds}s';
