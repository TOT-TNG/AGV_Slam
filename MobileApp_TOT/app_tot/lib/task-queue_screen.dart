import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'services/api_service.dart';
import 'services/ws_service.dart';
import 'services/agv_status.dart';
import 'widgets/confirm_step.dart';

class TaskQueueScreen extends StatefulWidget {
  const TaskQueueScreen({super.key});

  @override
  State<TaskQueueScreen> createState() => _TaskQueueScreenState();
}

class _TaskQueueScreenState extends State<TaskQueueScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _tasks = [];
  bool _isLoading = true;
  String _lastUpdated = '';
  Timer? _refreshTimer;
  bool _fetching = false;
  bool _sending = false;        // đang gửi thao tác → khoá nút, tránh bấm 2 lần
  String? _error;

  // Trạng thái THẬT trên server — chỉ lệnh còn sống mới được hủy / chạy tiếp
  Map<String, Map<String, dynamic>> _agvs = {};
  final Map<String, List<String>> _queuedIds = {};

  static const _tabs = ['Tất cả', 'Chờ', 'Đang chạy', 'Hoàn thành', 'Thất bại'];
  static const _statusFilters = ['all', 'pending', 'running', 'done', 'failed'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() {});
    });
    _fetchTasks();
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) => _fetchTasks());
    WsService.instance.addListener(_onWsMessage);
    WsService.instance.start();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _refreshTimer?.cancel();
    WsService.instance.removeListener(_onWsMessage);
    super.dispose();
  }

  void _onWsMessage(Map<String, dynamic> msg) {
    Future.delayed(const Duration(milliseconds: 800), _fetchTasks);
  }

  /// Danh sách = lệnh trong hàng đợi (gửi từ app / web) + đơn từ hệ thống ngoài (WMS).
  Future<void> _fetchTasks() async {
    if (!mounted || _fetching) return;
    _fetching = true;
    try {
      final results = await Future.wait<dynamic>([
        ApiService.getCommandHistory(limit: 200),
        ApiService.getTasks(limit: 200),
        ApiService.getAgvList(),
      ]);
      final commands = results[0] as List<Map<String, dynamic>>;
      final external = results[1] as List<Map<String, dynamic>>;
      final agvs = <String, Map<String, dynamic>>{
        for (final a in List<Map<String, dynamic>>.from((results[2] as Map)['agvs'] ?? []))
          a['agv_id'].toString(): a,
      };

      final queued = <String, List<String>>{};
      await Future.wait(agvs.entries
          .where((e) => ((e.value['queue_size'] as num?) ?? 0) > 0)
          .map((e) async {
        final status = await ApiService.getQueueStatus(e.key);
        queued[e.key] = [for (final c in (status['queue'] as List? ?? [])) c['cmd_id'].toString()];
      }));
      if (!mounted) return;

      final now = DateTime.now();
      agvs.values.forEach(StillTracker.instance.update);

      final all = [...commands, ...external]
        ..sort((x, y) => _createdAt(y).compareTo(_createdAt(x)));
      setState(() {
        _tasks = all;
        _agvs = agvs;
        _queuedIds
          ..clear()
          ..addAll(queued);
        _isLoading = false;
        _error = null;
        _lastUpdated = DateFormat('HH:mm:ss').format(now);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Không tải được dữ liệu: ${_message(e)}';
      });
    } finally {
      _fetching = false;
    }
  }

  static double _createdAt(Map<String, dynamic> t) {
    final q = t['queued_at'];
    if (q is num) return q.toDouble();
    final d = DateTime.tryParse(t['created_at']?.toString() ?? '');
    return d == null ? 0 : d.millisecondsSinceEpoch / 1000;
  }

  static String _message(Object e) => e is ApiException ? e.message : e.toString();

  List<Map<String, dynamic>> get _visibleTasks {
    final filter = _statusFilters[_tabController.index];
    if (filter == 'all') return _tasks;
    const aliases = {
      'pending': {'pending', 'queued'},
      'running': {'running'},
      'done': {'done', 'completed'},
      'failed': {'failed', 'error'},
    };
    return _tasks.where((t) => aliases[filter]!.contains(t['status'])).toList();
  }

  /// Nút & ghi chú cho 1 dòng, dựa trên trạng thái thật của xe.
  _RowActions _actionsFor(Map<String, dynamic> task) {
    final agvId = task['agv_id']?.toString() ?? '';
    final status = task['status']?.toString() ?? '';
    final locked = _sending || _error != null;

    // Đơn từ hệ thống ngoài
    if (task['cmd_id'] == null) {
      final open = status == 'pending' || status == 'running';
      return _RowActions(onCancel: open && !locked ? () => _cancelExternal(task) : null);
    }

    final agv = _agvs[agvId];
    if (agv == null) return const _RowActions();
    final cmdId = task['cmd_id'].toString();
    final offline = agv['connection'] != 'ONLINE';
    final stopped = !offline && agv['driving'] != true && !isWaitingConfirm(agv);
    final running = (agv['running_cmd'] as Map?)?['cmd_id']?.toString() == cmdId;

    if (running) {
      final still = StillTracker.instance.stillFor(agvId);
      final kind = confirmKind(agv);
      final stuck = still.inSeconds >= 30;
      return _RowActions(
        note: offline
            ? 'Xe mất kết nối'
            : isWaitingConfirm(agv)
                ? 'Đang chờ xác nhận lấy/giao hàng'
                : stuck
                    ? 'Xe đứng yên ${formatDuration(still)}'
                    : null,
        onCancel: locked ? null : () => _cancelRunning(agvId),
        onResume: stopped && !locked ? () => _resume(agvId) : null,
        onConfirm: kind != null && !offline && !locked
            ? () async {
                if (await confirmAgvStep(context, agvId, kind)) _fetchTasks();
              }
            : null,
      );
    }

    final position = _queuedIds[agvId]?.indexOf(cmdId) ?? -1;
    if (position >= 0) {
      // Xe rảnh mà vẫn còn hàng chờ (vd sau khi server khởi động lại) → cho chạy lệnh đầu
      final canStart = position == 0 && agv['running_cmd'] == null && stopped;
      return _RowActions(
        note: 'Hàng chờ #${position + 1}',
        onCancel: locked ? null : () => _cancelQueued(agvId, cmdId),
        onResume: canStart && !locked ? () => _resume(agvId) : null,
      );
    }
    return const _RowActions();
  }

  Future<void> _confirmAndSend(
      String title, String content, String action, Color color, Future<String> Function() send) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Không')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _sending) return;
    setState(() => _sending = true);
    String message;
    var background = Colors.green;
    try {
      message = await send();
    } catch (e) {
      message = 'Lỗi: ${_message(e)}';
      background = Colors.red;
    }
    if (!mounted) return;
    setState(() => _sending = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: background));
    _fetchTasks();
  }

  Future<void> _cancelRunning(String agvId) => _confirmAndSend(
        'Hủy lệnh đang chạy',
        'Xe $agvId sẽ dừng. Lệnh đang chạy và TOÀN BỘ lệnh đang chờ của xe bị hủy.',
        'Hủy lệnh',
        Colors.red,
        () async {
          final r = await ApiService.cancelOrder(agvId); // gửi lệnh dừng xuống xe
          await ApiService.cancelAllCommands(agvId);     // nhả giữ chỗ giao thông
          if (r['had_command'] == false) return '$agvId: không còn lệnh để hủy';
          return r['success'] == false
              ? 'Đã xóa lệnh nhưng CHƯA gửi được lệnh dừng xuống $agvId — kiểm tra xe'
              : 'Đã hủy lệnh của $agvId';
        },
      );

  Future<void> _cancelQueued(String agvId, String cmdId) => _confirmAndSend(
        'Hủy lệnh đang chờ',
        'Chỉ hủy lệnh chờ này của $agvId.',
        'Hủy lệnh',
        Colors.red,
        () async {
          await ApiService.cancelQueuedCommand(cmdId);
          return 'Đã hủy lệnh chờ';
        },
      );

  Future<void> _cancelExternal(Map<String, dynamic> task) => _confirmAndSend(
        'Hủy đơn',
        'Hủy đơn của AGV ${task['agv_id']}? Xe sẽ nhận lệnh dừng, kể cả khi đang chạy lệnh khác.',
        'Hủy đơn',
        Colors.red,
        () async {
          await ApiService.cancelTask(task['task_id'].toString());
          return 'Đã hủy đơn';
        },
      );

  Future<void> _resume(String agvId) => _confirmAndSend(
        'Chạy tiếp $agvId',
        'Server lập lại lộ trình từ vị trí hiện tại của xe.\n\n'
            'Chỉ bấm khi đường trống và xe KHÔNG phải đang chờ nhường đường, chờ cửa hay chờ thang.',
        'Chạy tiếp',
        const Color(0xFF2E7D32),
        () async {
          final r = await ApiService.resumeCommand(agvId);
          return '$agvId tiếp tục từ node ${r['from_node']}';
        },
      );

  @override
  Widget build(BuildContext context) {
    final visible = _visibleTasks;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: const Text('Danh sách lệnh', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              setState(() => _isLoading = true);
              _fetchTasks();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: Column(
        children: [
          // Stats row
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Text(
                  'Tổng: ${visible.length} lệnh',
                  style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                ),
                const Spacer(),
                Text(
                  'Cập nhật: $_lastUpdated',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
          if (_error != null)
            Container(
              width: double.infinity,
              color: Colors.red[50],
              padding: const EdgeInsets.all(10),
              child: Text(_error!, style: TextStyle(color: Colors.red[900], fontSize: 12)),
            ),
          // Task list
          Expanded(
            child: _isLoading && _tasks.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _fetchTasks,
                    child: visible.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 80),
                              Center(child: Text('Không có lệnh nào', style: TextStyle(color: Colors.grey))),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                            itemCount: visible.length,
                            itemBuilder: (ctx, i) => _TaskCard(
                              task: visible[i],
                              actions: _actionsFor(visible[i]),
                            ),
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Task Card ─────────────────────────────────────────────────────────────────

class _RowActions {
  final String? note;
  final VoidCallback? onCancel;
  final VoidCallback? onResume;
  final VoidCallback? onConfirm;
  const _RowActions({this.note, this.onCancel, this.onResume, this.onConfirm});
}

class _TaskCard extends StatelessWidget {
  final Map<String, dynamic> task;
  final _RowActions actions;

  const _TaskCard({required this.task, required this.actions});

  Color _statusColor(String status) {
    switch (status) {
      case 'running':
        return Colors.blue;
      case 'done':
      case 'completed':
        return Colors.green;
      case 'failed':
      case 'error':
        return Colors.red;
      case 'cancelled':
        return Colors.grey;
      case 'pending':
      case 'queued':
        return Colors.orange;
      default:
        return Colors.blueGrey;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'running':
        return 'Đang chạy';
      case 'done':
      case 'completed':
        return 'Hoàn thành';
      case 'failed':
        return 'Thất bại';
      case 'error':
        return 'Lỗi';
      case 'cancelled':
        return 'Đã hủy';
      case 'pending':
      case 'queued':
        return 'Chờ';
      default:
        return status;
    }
  }

  String _formatTs(dynamic ts) {
    if (ts == null) return '—';
    try {
      if (ts is num) {
        return DateFormat('HH:mm:ss dd/MM').format(
          DateTime.fromMillisecondsSinceEpoch((ts * 1000).round()),
        );
      }
      final dt = DateTime.tryParse(ts.toString())?.toLocal();
      if (dt == null) return ts.toString();
      return DateFormat('HH:mm:ss dd/MM').format(dt);
    } catch (_) {
      return ts.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final agvId  = task['agv_id']?.toString() ?? '—';
    // dest_node của lệnh thang / "về sạc không hàng" là tham số nội bộ, không phải điểm đến
    final noCargo = task['command'] == 'go_charge' && task['dest_node'] == 'no_cargo';
    final hasDest = task['command'] == null || task['command'] == 'go_to';
    final dest   = task['destination']?.toString() ??
        (hasDest ? task['dest_node']?.toString() : null) ?? '—';
    final status = task['status']?.toString() ?? '';
    final cmdLabel  = (task['command_label']?.toString() ?? task['command']?.toString() ?? 'Đơn ngoài') +
        (noCargo ? ' (không hàng)' : '');
    final queuedAt  = _formatTs(task['queued_at'] ?? task['created_at']);
    final statusColor = _statusColor(status);

    final operatorName = (task['operator_name'] != null && task['operator_name'].toString().isNotEmpty)
        ? task['operator_name'].toString()
        : null;
    final operatorId = (task['operator_id'] != null && task['operator_id'].toString().isNotEmpty)
        ? task['operator_id'].toString()
        : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left accent bar
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
              ),
            ),

            // ── Task info (left column) ──────────────────────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Text(agvId,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(width: 6),
                      Icon(Icons.arrow_forward, size: 13, color: Colors.grey[400]),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(dest,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ]),
                    const SizedBox(height: 5),
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(_statusLabel(status),
                            style: TextStyle(fontSize: 11, color: statusColor, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(cmdLabel,
                            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ]),
                    const SizedBox(height: 5),
                    Text('Tạo lúc: $queuedAt',
                        style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                    if (actions.note != null) ...[
                      const SizedBox(height: 4),
                      Text(actions.note!,
                          style: TextStyle(fontSize: 12, color: Colors.deepOrange[800], fontWeight: FontWeight.w600)),
                    ],
                    // Lệnh đã hủy: hiện người hủy (server ghi trong notes)
                    if (status == 'cancelled' && (task['notes']?.toString() ?? '').contains('by user: '))
                      Text('Hủy bởi: ${task['notes'].toString().split('by user: ').last}',
                          style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                    if (actions.onCancel != null || actions.onResume != null || actions.onConfirm != null)
                      Wrap(spacing: 8, children: [
                        if (actions.onCancel != null)
                          TextButton.icon(
                            icon: const Icon(Icons.cancel_outlined, size: 18),
                            label: const Text('Hủy'),
                            style: TextButton.styleFrom(foregroundColor: Colors.red),
                            onPressed: actions.onCancel,
                          ),
                        if (actions.onConfirm != null)
                          TextButton.icon(
                            icon: const Icon(Icons.check_circle_outline, size: 18),
                            label: const Text('Xác nhận'),
                            onPressed: actions.onConfirm,
                          ),
                        if (actions.onResume != null)
                          TextButton.icon(
                            icon: const Icon(Icons.play_circle_outline, size: 18),
                            label: const Text('Chạy tiếp'),
                            style: TextButton.styleFrom(foregroundColor: const Color(0xFF2E7D32)),
                            onPressed: actions.onResume,
                          ),
                      ]),
                  ],
                ),
              ),
            ),

            // ── Operator column (right) ──────────────────────────────────
            if (operatorName != null || operatorId != null)
              Container(
                width: 110,
                decoration: BoxDecoration(
                  color: Colors.blueGrey[50],
                  border: Border(left: BorderSide(color: Colors.grey[200]!)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.person, size: 12, color: Colors.blueGrey[400]),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          operatorName ?? '—',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.blueGrey[700],
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                        ),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    Row(children: [
                      Icon(Icons.badge_outlined, size: 12, color: Colors.blueGrey[300]),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          operatorId ?? '—',
                          style: TextStyle(fontSize: 11, color: Colors.blueGrey[500]),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ]),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
