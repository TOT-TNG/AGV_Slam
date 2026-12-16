import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized API client for AGVmqtt (TOT ACS) backend.
class ApiService {
  static const String _urlPrefKey     = 'acs_server_url';
  static const String _gatewayKeyPref = 'gateway_key';

  // Có thể ghi đè lúc build: flutter build web --dart-define=API_BASE_URL=https://...
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.0.200:8000',
  );

  static Future<String> get baseUrl async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getString(_urlPrefKey) ?? defaultBaseUrl).trimRight().replaceAll(RegExp(r'/$'), '');
  }

  static Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_urlPrefKey, url.trim());
  }

  static Future<String?> get gatewayKey async {
    final prefs = await SharedPreferences.getInstance();
    final k = prefs.getString(_gatewayKeyPref)?.trim();
    return (k == null || k.isEmpty) ? null : k;
  }

  static Future<void> setGatewayKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_gatewayKeyPref, key.trim());
  }

  /// Người đang đăng nhập — gửi kèm lệnh để server ghi vào lịch sử.
  static Future<({String name, String id})> get currentOperator async {
    final prefs = await SharedPreferences.getInstance();
    return (name: prefs.getString('name') ?? '', id: prefs.getString('maNS') ?? '');
  }

  /// Headers chung: thêm X-Gateway-Key nếu có.
  static Future<Map<String, String>> _headers({bool json = false}) async {
    final key = await gatewayKey;
    return {
      if (json) 'Content-Type': 'application/json',
      if (key != null) 'X-Gateway-Key': key,
    };
  }

  static Future<String> get wsUrl async {
    final base = await baseUrl;
    final key  = await gatewayKey;
    final url  = base.replaceFirst(RegExp(r'^http'), 'ws') + '/ws';
    return key != null ? '$url?key=${Uri.encodeComponent(key)}' : url;
  }

  // ── Auth ─────────────────────────────────────────────────────────────────

  /// Login: local network, no real auth. Any username is accepted.
  static Future<Map<String, dynamic>> login(String username) async {
    final base = await baseUrl;
    final response = await http
        .post(
          Uri.parse('$base/api/auth/login'),
          headers: await _headers(json: true),
          body: jsonEncode({'username': username}),
        )
        .timeout(const Duration(seconds: 8));
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// Quick connectivity check.
  static Future<bool> ping() async {
    try {
      final base = await baseUrl;
      final response = await http
          .get(Uri.parse('$base/api/execute/agv-list'), headers: await _headers())
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ── AGV ──────────────────────────────────────────────────────────────────

  /// GET /api/execute/agv-list → {agvs: [...], total: N}
  static Future<Map<String, dynamic>> getAgvList() async {
    final base = await baseUrl;
    final response = await http
        .get(Uri.parse('$base/api/execute/agv-list'), headers: await _headers())
        .timeout(const Duration(seconds: 10));
    _assertOk(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// POST /api/agv/cancel-order
  static Future<Map<String, dynamic>> cancelOrder(String agvId) async {
    final base = await baseUrl;
    final response = await http
        .post(
          Uri.parse('$base/api/agv/cancel-order'),
          headers: await _headers(json: true),
          body: jsonEncode({'agv_id': agvId, 'operator_name': (await currentOperator).name}),
        )
        .timeout(const Duration(seconds: 10));
    _assertOk(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// POST /api/agv/go-charge
  static Future<Map<String, dynamic>> goCharge(String agvId) async {
    final base = await baseUrl;
    final response = await http
        .post(
          Uri.parse('$base/api/agv/go-charge'),
          headers: await _headers(json: true),
          body: jsonEncode({'agv_id': agvId}),
        )
        .timeout(const Duration(seconds: 10));
    _assertOk(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// POST /api/agv/go-wait
  static Future<Map<String, dynamic>> goWait(String agvId) async {
    final base = await baseUrl;
    final response = await http
        .post(
          Uri.parse('$base/api/agv/go-wait'),
          headers: await _headers(json: true),
          body: jsonEncode({'agv_id': agvId}),
        )
        .timeout(const Duration(seconds: 10));
    _assertOk(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  // ── Tasks ────────────────────────────────────────────────────────────────

  /// POST /api/agv/resume-command → tiếp tục lệnh CHƯA bị huỷ từ vị trí hiện tại của xe
  static Future<Map<String, dynamic>> resumeCommand(String agvId,
      {bool manualEnabled = false, String? manualDir, String? manualNode}) async {
    final base = await baseUrl;
    final response = await http
        .post(
          Uri.parse('$base/api/agv/resume-command'),
          headers: await _headers(json: true),
          body: jsonEncode({
            'agv_id': agvId,
            if (manualEnabled) 'manual_enabled': true,
            if (manualEnabled && manualDir != null) 'manual_dir': manualDir,
            if (manualEnabled && manualNode != null) 'manual_node': manualNode,
          }),
        )
        .timeout(const Duration(seconds: 15));
    _assertOk(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// GET /api/tasks?limit=N&status=X
  static Future<List<Map<String, dynamic>>> getTasks({int limit = 200, String? status}) async {
    final base = await baseUrl;
    final params = <String, String>{'limit': '$limit'};
    if (status != null && status != 'all') params['status'] = status;
    final uri = Uri.parse('$base/api/tasks').replace(queryParameters: params);
    final response = await http.get(uri, headers: await _headers()).timeout(const Duration(seconds: 10));
    _assertOk(response);
    final body = jsonDecode(response.body);
    if (body is List) return List<Map<String, dynamic>>.from(body);
    return List<Map<String, dynamic>>.from((body as Map)['tasks'] ?? body);
  }

  /// POST /api/execute/dispatch → proper dispatch via task queue (same as web UI)
  /// command: 'go_to' | 'go_charge' | 'go_wait' | 'stop' | 'resume'
  static Future<Map<String, dynamic>> dispatchCommand({
    required String agvId,
    required String command,
    String? destNode,
    String? mapId,
    String? sessionId,
    String? sessionLabel,
    String? startNode,
    bool loaded = false,
    bool? cargo,       // go_charge: true = có hàng, false = không hàng, null = lệnh tự động
    String? mission,   // 'point' = đi tới điểm rồi dừng | 'delivery' = giao hàng (lấy hàng → giao → về thẳng trạm)
    bool manualEnabled = false, // tùy chọn mở rộng: tự chọn hướng đi đầu + vị trí hiện tại (chỉ gửi ở lệnh ĐẦU của lượt)
    String? manualDir,          // 'fwd' | 'bwd'
    String? manualNode,         // null = giữ vị trí hiện có
  }) async {
    final base = await baseUrl;
    final who = await currentOperator;
    final response = await http
        .post(
          Uri.parse('$base/api/execute/dispatch'),
          headers: await _headers(json: true),
          body: jsonEncode({
            'agv_id':  agvId,
            'command': command,
            if (destNode != null)     'dest_node':      destNode,
            if (mapId != null)        'map_id':         mapId,
            if (sessionId != null)    'session_id':     sessionId,
            if (sessionLabel != null) 'session_label':  sessionLabel,
            if (startNode != null)    'start_node':     startNode,
            if (loaded)               'loaded':         true,
            if (cargo != null)        'cargo':          cargo,
            if (mission != null)      'mission':        mission,
            if (manualEnabled)        'manual_enabled': true,
            if (manualEnabled && manualDir != null)  'manual_dir':  manualDir,
            if (manualEnabled && manualNode != null) 'manual_node': manualNode,
            if (who.name.isNotEmpty)  'operator_name':  who.name,
            if (who.id.isNotEmpty)    'operator_id':    who.id,
          }),
        )
        .timeout(const Duration(seconds: 15));
    _assertOk(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// POST /api/execute/lifecycle-ack/{agvId} → confirm pickup or delivery done
  static Future<Map<String, dynamic>> lifecycleAck(String agvId) async {
    final base = await baseUrl;
    final response = await http
        .post(Uri.parse('$base/api/execute/lifecycle-ack/${Uri.encodeComponent(agvId)}'),
              headers: await _headers())
        .timeout(const Duration(seconds: 10));
    _assertOk(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// POST /api/tasks → create task (legacy, kept for history screen)
  static Future<Map<String, dynamic>> createTask({
    required String agvId,
    required String destination,
    String? mapId,
    String notes = '',
    String? sessionId,
    bool returnToCharge = false,
  }) async {
    final base = await baseUrl;
    final prefs = await SharedPreferences.getInstance();
    final operatorName = prefs.getString('name') ?? '';
    final operatorId   = prefs.getString('maNS') ?? '';

    final response = await http
        .post(
          Uri.parse('$base/api/tasks'),
          headers: await _headers(json: true),
          body: jsonEncode({
            'agv_id': agvId,
            'destination': destination,
            if (mapId != null)     'map_id':           mapId,
            'notes':               notes,
            if (operatorName.isNotEmpty) 'operator_name': operatorName,
            if (operatorId.isNotEmpty)   'operator_id':   operatorId,
            if (sessionId != null) 'session_id':       sessionId,
            if (returnToCharge)    'return_to_charge': true,
          }),
        )
        .timeout(const Duration(seconds: 15));
    _assertOk(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// POST /api/tasks/{taskId}/cancel
  static Future<void> cancelTask(String taskId) async {
    final base = await baseUrl;
    final response = await http
        .post(Uri.parse('$base/api/tasks/$taskId/cancel'), headers: await _headers())
        .timeout(const Duration(seconds: 10));
    _assertOk(response);
  }

  // ── Hàng đợi lệnh (agv_task_queue) ───────────────────────────────────────

  /// GET /api/execute/queue-status/{agvId} → {running, queue: [...], queue_size}
  static Future<Map<String, dynamic>> getQueueStatus(String agvId) async {
    final base = await baseUrl;
    final response = await http
        .get(Uri.parse('$base/api/execute/queue-status/${Uri.encodeComponent(agvId)}'),
             headers: await _headers())
        .timeout(const Duration(seconds: 10));
    _assertOk(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// GET /api/execute/history → {history: [...]} (mới nhất trước)
  static Future<List<Map<String, dynamic>>> getCommandHistory({String? agvId, int limit = 200}) async {
    final base = await baseUrl;
    final uri = Uri.parse('$base/api/execute/history').replace(queryParameters: {
      'limit': '$limit',
      if (agvId != null) 'agv_id': agvId,
    });
    final response = await http.get(uri, headers: await _headers()).timeout(const Duration(seconds: 15));
    _assertOk(response);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(body['history'] ?? []);
  }

  /// DELETE /api/execute/cancel-all/{agvId} → huỷ lệnh đang chạy + hàng chờ, giải phóng giữ chỗ giao thông
  static Future<void> cancelAllCommands(String agvId) async {
    final base = await baseUrl;
    final response = await http
        .delete(Uri.parse('$base/api/execute/cancel-all/${Uri.encodeComponent(agvId)}')
                    .replace(queryParameters: {'by': (await currentOperator).name}),
                headers: await _headers())
        .timeout(const Duration(seconds: 10));
    _assertOk(response);
  }

  /// DELETE /api/execute/cancel-cmd/{cmdId} → huỷ 1 lệnh đang CHỜ
  static Future<void> cancelQueuedCommand(String cmdId) async {
    final base = await baseUrl;
    final response = await http
        .delete(Uri.parse('$base/api/execute/cancel-cmd/${Uri.encodeComponent(cmdId)}')
                    .replace(queryParameters: {'by': (await currentOperator).name}),
                headers: await _headers())
        .timeout(const Duration(seconds: 10));
    _assertOk(response);
  }

  /// POST /api/execute/hook-confirm → xác nhận đã đưa xe hàng vào, cho móc
  static Future<void> hookConfirm(String agvId) async {
    final base = await baseUrl;
    final response = await http
        .post(Uri.parse('$base/api/execute/hook-confirm'),
              headers: await _headers(json: true),
              body: jsonEncode({'agv_id': agvId}))
        .timeout(const Duration(seconds: 10));
    _assertOk(response);
  }

  /// GET /api/execute/agv-positions?map_id=X → vị trí xe trên bản đồ
  static Future<List<Map<String, dynamic>>> getAgvPositions(String mapId) async {
    final base = await baseUrl;
    final uri = Uri.parse('$base/api/execute/agv-positions').replace(queryParameters: {'map_id': mapId});
    final response = await http.get(uri, headers: await _headers()).timeout(const Duration(seconds: 10));
    _assertOk(response);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(body['positions'] ?? []);
  }

  // ── Map ──────────────────────────────────────────────────────────────────

  /// GET /api/maps/list → [{id, name}, ...]
  static Future<List<Map<String, dynamic>>> getMaps() async {
    final base = await baseUrl;
    final response = await http
        .get(Uri.parse('$base/api/maps/list'), headers: await _headers())
        .timeout(const Duration(seconds: 10));
    _assertOk(response);
    final body = jsonDecode(response.body);
    if (body is List) return List<Map<String, dynamic>>.from(body);
    return List<Map<String, dynamic>>.from((body as Map)['maps'] ?? []);
  }

  /// GET /api/execute/team-nodes?map_id=X → {teams: [{node_id, name, team, label}, ...]}
  static Future<List<Map<String, dynamic>>> getTeamNodes(String mapId) async {
    final base = await baseUrl;
    final uri = Uri.parse('$base/api/execute/team-nodes').replace(queryParameters: {'map_id': mapId});
    final response = await http.get(uri, headers: await _headers()).timeout(const Duration(seconds: 10));
    _assertOk(response);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(body['teams'] ?? []);
  }

  /// GET /api/maps/{mapId} → {robot_points: [{name_id, name, x, y, ...}], ...}
  static Future<Map<String, dynamic>> getMapDetail(String mapId) async {
    final base = await baseUrl;
    final response = await http
        .get(Uri.parse('$base/api/maps/$mapId'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    _assertOk(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  // ── Điều khiển thủ công Line AGV (giống tab "Điều khiển thủ công" trên Web) ──

  static Future<Map<String, dynamic>> _postJson(String path, Map<String, dynamic> body,
      {int timeoutSec = 8}) async {
    final base = await baseUrl;
    final response = await http
        .post(Uri.parse('$base$path'), headers: await _headers(json: true), body: jsonEncode(body))
        .timeout(Duration(seconds: timeoutSec));
    _assertOk(response);
    if (response.body.isEmpty) return {};
    final d = jsonDecode(response.body);
    return d is Map<String, dynamic> ? d : {};
  }

  /// POST /api/execute/manual-control — action: up | down | left | right | stop
  static Future<Map<String, dynamic>> manualControl(String agvId, String action, int speed) =>
      _postJson('/api/execute/manual-control', {'agv_id': agvId, 'action': action, 'speed': speed});

  /// GET /api/execute/manual-lidar/{agv} → mode: auto | on | off
  static Future<String> getManualLidar(String agvId) async {
    final base = await baseUrl;
    final response = await http
        .get(Uri.parse('$base/api/execute/manual-lidar/${Uri.encodeComponent(agvId)}'),
            headers: await _headers())
        .timeout(const Duration(seconds: 8));
    _assertOk(response);
    return (jsonDecode(response.body)['mode'] ?? 'auto').toString();
  }

  /// POST /api/execute/manual-lidar
  static Future<void> setManualLidar(String agvId, String mode) =>
      _postJson('/api/execute/manual-lidar', {'agv_id': agvId, 'mode': mode});

  /// POST /api/execute/test-drive-to-node — chạy tiến tới khi đọc đúng thẻ
  static Future<void> testDriveToNode(String agvId, String node, int speed) =>
      _postJson('/api/execute/test-drive-to-node',
          {'agv_id': agvId, 'target_node': node, 'speed': speed});

  /// POST /api/execute/test-drive-cancel/{agv}
  static Future<void> testDriveCancel(String agvId) =>
      _postJson('/api/execute/test-drive-cancel/${Uri.encodeComponent(agvId)}', {});

  /// POST /api/execute/line-action — âm thanh 22-27, móc 30-31, đèn 32-34
  static Future<void> lineAction(String agvId, int code, {int value = 0}) =>
      _postJson('/api/execute/line-action', {'agv_id': agvId, 'action_code': code, 'value': value});

  /// POST /api/execute/override-position — gán lại vị trí (node) của xe
  static Future<void> overridePosition(String agvId, String nodeId) =>
      _postJson('/api/execute/override-position', {'agv_id': agvId, 'node_id': nodeId});

  /// Gọi API tuỳ ý (trợ lý ảo): GET/POST/DELETE, trả về JSON đã giải mã. Lỗi → ApiException (kèm detail của server).
  static Future<dynamic> rawJson(String method, String path,
      {Object? body, Duration timeout = const Duration(seconds: 10)}) async {
    final base = await baseUrl;
    final uri = Uri.parse('$base$path');
    final h = await _headers(json: body != null);
    final http.Response r;
    switch (method) {
      case 'POST':
        r = await http.post(uri, headers: h, body: body == null ? null : jsonEncode(body)).timeout(timeout);
        break;
      case 'PUT':
        r = await http.put(uri, headers: h, body: body == null ? null : jsonEncode(body)).timeout(timeout);
        break;
      case 'DELETE':
        r = await http.delete(uri, headers: h).timeout(timeout);
        break;
      default:
        r = await http.get(uri, headers: h).timeout(timeout);
    }
    _assertOk(r);
    if (r.body.isEmpty) return <String, dynamic>{};
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  static void _assertOk(http.Response r) {
    if (r.statusCode < 200 || r.statusCode >= 300) {
      String detail = '';
      try {
        final body = jsonDecode(r.body);
        detail = body['detail'] ?? body['message'] ?? '';
      } catch (_) {}
      throw ApiException(r.statusCode, detail.isNotEmpty ? detail : 'HTTP ${r.statusCode}');
    }
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;
  const ApiException(this.statusCode, this.message);

  @override
  String toString() => 'ApiException($statusCode): $message';
}
