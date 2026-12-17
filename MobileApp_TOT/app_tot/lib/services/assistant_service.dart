import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_tot/services/api_service.dart';
import 'package:app_tot/widgets/receipt_table.dart';

/// Trợ lý ảo trên app điện thoại. Cùng giao thức với trợ lý ở web nhà máy:
///  - Mức 1: hỏi đáp theo tài liệu vận hành (dịch vụ trợ lý trên VPS).
///  - Mức 2: dịch vụ yêu cầu "xem X" → app tự gọi API chỉ-đọc của nhà máy (qua gateway, như mọi màn hình khác) rồi gửi kết quả lên.
///  - Mức 3: dịch vụ chỉ ĐỀ XUẤT thao tác; app hiện thẻ xác nhận, người dùng bấm Xác nhận thì mới gửi lệnh.
class AssistantService {
  static const String defaultUrl = String.fromEnvironment('ASSISTANT_URL', defaultValue: 'https://iot.tot360.com.vn/assistant');
  static const String _urlPref = 'assistant_url';
  /// Đặt false để tắt đề xuất thao tác (trợ lý chỉ hỏi đáp + xem số liệu).
  static const bool actionsEnabled = true;

  static Future<String> get url async {
    final p = await SharedPreferences.getInstance();
    final v = (p.getString(_urlPref) ?? defaultUrl).trim();
    return v.replaceAll(RegExp(r'/+$'), '');
  }

  // ── Công cụ chỉ-đọc ────────────────────────────────────────────────────────────────────────────
  static String _pad(int n) => n.toString().padLeft(2, '0');
  static String _day(DateTime d) => '${d.year}-${_pad(d.month)}-${_pad(d.day)}';
  static String? _stamp(dynamic t) {
    if (t is! num || t == 0) return null;
    final d = DateTime.fromMillisecondsSinceEpoch((t * 1000).round());
    return '${_day(d)} ${_pad(d.hour)}:${_pad(d.minute)}:${_pad(d.second)}';
  }

  static final RegExp _agvRe = RegExp(r'^[A-Za-z0-9_-]{1,32}$');
  static String _agv(Map a) {
    final v = '${a['agv_id'] ?? ''}'.trim();
    if (!_agvRe.hasMatch(v)) throw Exception('agv_id không hợp lệ');
    return v;
  }

  static const Map<String, String> toolLabels = {
    'get_fleet_status': 'Đang xem trạng thái các xe…',
    'get_agv_queue': 'Đang xem hàng đợi lệnh…',
    'get_recent_commands': 'Đang xem lịch sử lệnh…',
    'get_task_stats': 'Đang xem thống kê…',
    'get_elevators': 'Đang xem thang máy…',
    'get_goods_receipts': 'Đang xem sổ nhập hàng…',
  };

  /// Chạy một công cụ chỉ-đọc. Không gửi địa chỉ IP/cổng hay tên người thao tác lên dịch vụ trợ lý.
  static Future<dynamic> runTool(String name, Map args) async {
    switch (name) {
      case 'get_fleet_status':
        final d = await ApiService.rawJson('GET', '/api/execute/agv-list');
        return (d['agvs'] as List? ?? []).map((a) => {
              'agv_id': a['agv_id'], 'loai_xe': a['agv_type'], 'ket_noi': a['connection'], 'node_hien_tai': a['current_node'],
              'pin_phan_tram': a['battery'], 'pin_thap': a['battery_low'] == true, 'dang_chay': a['driving'] == true,
              'dang_ban': a['is_busy'] == true, 'tam_dung': a['paused'] == true, 'so_lenh_cho': a['queue_size'],
              'lenh_dang_chay': a['running_cmd'],
              'canh_bao': a['alert'] == null ? null : {'loai': a['alert']['kind'], 'noi_dung': a['alert']['message']},
              'che_do': a['op_mode'],
            }).toList();
      case 'get_agv_queue':
        return await ApiService.rawJson('GET', '/api/execute/queue-status/${Uri.encodeComponent(_agv(args))}');
      case 'get_recent_commands':
        final limit = (int.tryParse('${args['limit'] ?? ''}') ?? 10).clamp(1, 20).toInt();
        final want = (args['agv_id'] ?? '').toString().trim().isEmpty ? null : _agv(args);
        final d = await ApiService.rawJson('GET', '/api/execute/history?limit=${want != null ? 200 : limit}');
        return (d['history'] as List? ?? [])
            .where((h) => want == null || h['agv_id'] == want)
            .take(limit)
            .map((h) => {
                  'agv_id': h['agv_id'], 'lenh': h['command_label'] ?? h['command'], 'diem_den': h['dest_node'], 'trang_thai': h['status'],
                  'giao_luc': _stamp(h['queued_at']), 'bat_dau': _stamp(h['started_at']), 'xong_luc': _stamp(h['completed_at']), 'ghi_chu': h['notes'],
                }).toList();
      case 'get_task_stats':
        final p = '${args['period'] ?? 'month'}';
        final String path;
        if (p == 'today') {
          final t = _day(DateTime.now());
          path = '/api/statistics/tasks?period=custom&date_from=$t&date_to=$t';
        } else if (const ['week', 'month', 'quarter', 'year'].contains(p)) {
          path = '/api/statistics/tasks?period=$p';
        } else {
          throw Exception('period không hợp lệ');
        }
        final d = await ApiService.rawJson('GET', path);
        return {'tu_ngay': d['date_from'], 'den_ngay': d['date_to'], 'tong_quan': d['summary'], 'theo_trang_thai': d['by_status'], 'theo_xe': d['by_agv']};
      case 'get_goods_receipts':
        final q = '${args['q'] ?? ''}'.trim();
        final d = await ApiService.rawJson('GET', '/api/goods-receipts${q.isEmpty ? '' : '?q=${Uri.encodeQueryComponent(q)}'}');
        return {
          'tong_tat_ca': d['grand_total'],
          'ma_hang': [
            for (final c in (d['codes'] as List? ?? []).take(30).cast<Map>())
              {
                'ma_hang': c['item_code'], 'tong_da_nhap': c['total'],
                'cac_dong': [for (final e in (c['entries'] as List).cast<Map>().reversed.take(25)) {'co': e['size'], 'mau': e['color'], 'so_luong': e['qty'], 'luc_nhap': _stamp(e['received_at']), 'nguoi_nhap': e['operator_name']}],
              }
          ],
        };
      case 'get_elevators':
        final d = await ApiService.rawJson('GET', '/api/execute/elevators');
        return (d['elevators'] as List? ?? []).map((e) => {
              'id': e['id'], 'ten': e['name'], 'trang_thai': e['state'], 'tang': e['floor'], 'pha': e['phase'], 'so_xe_cho': (e['queue'] as List? ?? []).length,
            }).toList();
    }
    throw Exception('công cụ không có');
  }

  static String _trim(dynamic v) {
    var t = jsonEncode(v);
    if (t.length > 7000) t = '${t.substring(0, 7000)}…(đã cắt bớt)';
    return t;
  }

  // ── Hỏi trợ lý ─────────────────────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> _post(Map<String, dynamic> payload) async {
    final base = await url;
    http.Response r;
    try {
      r = await http
          .post(Uri.parse('$base/ask'), headers: {'Content-Type': 'application/json'}, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 60));
    } catch (_) {
      throw const AssistantNetworkError();
    }
    Map<String, dynamic> body = {};
    try {
      body = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {}
    if (r.statusCode != 200) {
      final d = body['detail'];
      throw AssistantError(d is String && d.isNotEmpty ? d : 'Có lỗi, thử lại sau.');
    }
    return body;
  }

  /// [history]: các lượt trước {role: user|assistant, text}. [onStatus]: báo công cụ đang chạy.
  static Future<AssistantReply> ask(String question, List<Map<String, String>> history, {void Function(String)? onStatus}) async {
    final n = DateTime.now();
    final payload = <String, dynamic>{
      'question': question, 'lang': 'vi', 'client': 'mobile', 'history': history,
      'can_tools': true, 'can_actions': actionsEnabled, 'now': '${_day(n)} ${_pad(n.hour)}:${_pad(n.minute)}',
    };
    var body = await _post(payload);
    var used = 0;
    for (var i = 0; i < 4 && body['tool_calls'] is List; i++) {
      final calls = (body['tool_calls'] as List).cast<Map>();
      onStatus?.call(toolLabels[calls.first['name']] ?? 'Đang xem dữ liệu…');
      used += calls.length;
      final results = <Map<String, dynamic>>[];
      for (final c in calls) {
        try {
          results.add({'result': _trim(await runTool('${c['name']}', (c['args'] as Map?) ?? {}))});
        } catch (e) {
          results.add({'error': 'Không lấy được dữ liệu nhà máy: ${e is ApiException ? e.message : e}'});
        }
      }
      body = await _post({...payload, 'state': body['state'], 'tool_results': results});
    }
    final answer = '${body['answer'] ?? ''}'.trim();
    if (answer.isEmpty) throw const AssistantError('Có lỗi, thử lại sau.');
    final src = (body['sources'] as List? ?? []).map((s) => '${(s as Map)['title']}').toList();
    final prop = body['proposal'] is Map ? Map<String, dynamic>.from(body['proposal'] as Map) : null;
    return AssistantReply(answer, src, used > 0, prop);
  }

  // ── Mức 3: thẻ xác nhận ────────────────────────────────────────────────────────────────────────
  /// Dựng kế hoạch từ đề xuất (đã kiểm tra lại ở đây). Trả null + [error] nếu không đề xuất được.
  /// Lệnh được dựng từ các trường đã kiểm tra (xe, node, Tổ), không dùng chữ nào của AI.
  static Future<ActionPlan> plan(Map<String, dynamic> p) async {
    final act = '${p['action']}';
    if (act == 'goods_receipt') return _receiptPlan(p);
    final id = '${p['agv_id']}'.trim();
    if (!_agvRe.hasMatch(id)) throw const AssistantError('Đề xuất không hợp lệ.');
    final d = await ApiService.rawJson('GET', '/api/execute/agv-list');
    final agv = (d['agvs'] as List? ?? []).cast<Map>().firstWhere((a) => a['agv_id'] == id, orElse: () => <dynamic, dynamic>{});
    if (agv.isEmpty) throw AssistantError('Không thấy xe "$id" trong hệ thống nên không đề xuất được.');
    final who = await ApiService.currentOperator;
    final operator = who.name.isEmpty ? 'Trợ lý ảo' : '${who.name} (qua trợ lý ảo)';
    final notes = <String>[];
    if (agv['connection'] != 'ONLINE') {
      notes.add('Xe đang OFFLINE: lệnh sẽ nằm trong hàng đợi tới khi xe online lại (riêng dừng khẩn có thể không tới được xe).');
    } else if (agv['is_busy'] == true || agv['running_cmd'] != null || (agv['queue_size'] ?? 0) != 0) {
      notes.add('Xe đang bận (${agv['running_cmd'] != null ? 'đang chạy 1 lệnh, ' : ''}${agv['queue_size'] ?? 0} lệnh chờ).');
    }
    final state = '$id · ${agv['connection'] ?? '?'}${agv['current_node'] != null ? ' · node ${agv['current_node']}' : ''}${agv['battery'] is num ? ' · ${agv['battery']}%' : ''}';
    Map<String, dynamic> dispatch(Map<String, dynamic> extra) =>
        {'agv_id': id, 'session_label': 'Lệnh từ trợ lý ảo', 'operator_name': operator, if (who.id.isNotEmpty) 'operator_id': who.id, ...extra};

    switch (act) {
      case 'go_to':
        final node = '${p['dest_node']}';
        if (!RegExp(r'^[0-9]{1,6}$').hasMatch(node)) throw const AssistantError('Đề xuất không hợp lệ.');
        return ActionPlan('Cho $id đi tới node $node rồi dừng', false, state, notes,
            () => ApiService.rawJson('POST', '/api/execute/dispatch', body: dispatch({'command': 'go_to', 'dest_node': node, 'mission': 'point'}), timeout: const Duration(seconds: 15)));
      case 'go_charge':
        return ActionPlan('Cho $id về trạm sạc', false, state, notes,
            () => ApiService.rawJson('POST', '/api/execute/dispatch', body: dispatch({'command': 'go_charge'}), timeout: const Duration(seconds: 15)));
      case 'stop':
        return ActionPlan('DỪNG KHẨN CẤP $id', true, state, notes,
            () => ApiService.rawJson('POST', '/api/execute/dispatch', body: dispatch({'command': 'stop', 'dest_node': null}), timeout: const Duration(seconds: 15)));
      case 'cancel_all':
        return ActionPlan('Hủy lệnh đang chạy và toàn bộ hàng chờ của $id', true, state, notes,
            () => ApiService.rawJson('DELETE', '/api/execute/cancel-all/${Uri.encodeComponent(id)}?by=${Uri.encodeComponent(operator)}'));
      case 'send_to_team':
        final team = int.tryParse('${p['team']}') ?? 0;
        if (team < 1 || team > 999) throw const AssistantError('Đề xuất không hợp lệ.');
        final teams = await ApiService.rawJson('GET', '/api/execute/team-nodes?map_id=${Uri.encodeComponent('${agv['map_id'] ?? ''}')}');
        final t = (teams['teams'] as List? ?? []).cast<Map>().firstWhere((x) => '${x['team']}' == '$team', orElse: () => <dynamic, dynamic>{});
        if (t.isEmpty) throw AssistantError('Không tìm thấy Tổ $team trên bản đồ của xe này nên không đề xuất được.');
        final node = '${t['node_id']}';
        final loaded = p['loaded'] == true;
        // Giống nút "Gửi lệnh" chọn Tổ trong app: HAI lệnh cùng một lượt (go_to tới Tổ + go_charge, mission=delivery); server tự lập đủ quy trình theo loại xe
        final text = loaded
            ? 'Gọi $id lên Tổ $team (xe ĐÃ CÓ HÀNG): xe đi thẳng tới Tổ $team giao hàng rồi về trạm sạc, không ghé điểm lấy hàng'
            : 'Gọi $id lên Tổ $team: chạy đủ quy trình giao hàng (lấy hàng, đem tới Tổ $team, rồi về trạm sạc). Có bước cần bạn xác nhận lấy/giao hàng';
        return ActionPlan(text, false, state, notes, () async {
          final sid = '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${Random().nextInt(1 << 30).toRadixString(36)}';
          final label = 'Mobile (trợ lý ảo) → Tổ $team';
          final base = {'session_id': sid, 'session_label': label, 'loaded': loaded, 'mission': 'delivery'};
          final r = await ApiService.rawJson('POST', '/api/execute/dispatch',
              body: dispatch({'command': 'go_to', 'dest_node': node, ...base}), timeout: const Duration(seconds: 15));
          try {
            await ApiService.rawJson('POST', '/api/execute/dispatch',
                body: dispatch({'command': 'go_charge', ...base}), timeout: const Duration(seconds: 15));
          } catch (e) {
            throw ApiException(0, 'Đã gửi lệnh tới Tổ nhưng CHƯA gửi được lệnh về sạc, hãy kiểm tra xe: ${e is ApiException ? e.message : 'lỗi kết nối'}');
          }
          return r;
        });
    }
    throw const AssistantError('Đề xuất không hợp lệ.');
  }

  /// Đề xuất ghi sổ nhập hàng: dựng lại từng dòng từ các trường đã kiểm tra; mỗi mã hàng một bảng, có dòng tổng.
  static Future<ActionPlan> _receiptPlan(Map<String, dynamic> p) async {
    final items = (p['items'] as List? ?? []).whereType<Map>().toList();
    if (items.isEmpty || items.length > 20) throw const AssistantError('Đề xuất không hợp lệ.');
    final who = await ApiService.currentOperator;
    final body = <Map<String, dynamic>>[];
    final byCode = <String, List<Map<String, dynamic>>>{};
    for (final it in items) {
      final code = '${it['item_code'] ?? ''}'.trim();
      final qty = int.tryParse('${it['qty']}') ?? 0;
      if (code.isEmpty || code.length > 40 || qty < 1 || qty > 1000000) throw const AssistantError('Đề xuất không hợp lệ.');
      final w = RegExp(r'^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})$').firstMatch('${it['received_at'] ?? ''}');
      final t = w == null ? DateTime.now() : DateTime(int.parse(w[1]!), int.parse(w[2]!), int.parse(w[3]!), int.parse(w[4]!), int.parse(w[5]!));
      final row = {'item_code': code, 'size': '${it['size'] ?? ''}'.trim(), 'color': '${it['color'] ?? ''}'.trim(), 'qty': qty, 'received_at': t.toUtc().toIso8601String(), 't': t};
      body.add(row);
      byCode.putIfAbsent(code, () => []).add(row);
    }
    final tables = [
      for (final e in byCode.entries)
        ReceiptPreview(e.key, [for (final r in e.value) [r['size'] == '' ? '—' : '${r['size']}', r['color'] == '' ? '—' : '${r['color']}', '${r['qty']}', receiptTime(r['t'] as DateTime)]],
            e.value.fold<int>(0, (a, r) => a + (r['qty'] as int)))
    ];
    final total = tables.fold<int>(0, (a, t) => a + t.total);
    final text = tables.length == 1 ? 'Ghi vào sổ nhập hàng: mã ${tables.first.code}, ${body.length} dòng, tổng $total' : 'Ghi vào sổ nhập hàng: ${tables.length} mã hàng, ${body.length} dòng, tổng $total';
    return ActionPlan(text, false, '', const [], () => ApiService.rawJson('POST', '/api/goods-receipts', timeout: const Duration(seconds: 15), body: {
          'items': [for (final r in body) {'item_code': r['item_code'], 'size': r['size'], 'color': r['color'], 'qty': r['qty'], 'received_at': r['received_at']}],
          'operator_name': who.name,
          'operator_id': who.id,
        }),
        receipts: tables, doneText: 'Đã ghi vào sổ nhập hàng. Xem ở mục Nhận Hàng trên trang chủ.');
  }
}

class ReceiptPreview {
  final String code;
  final List<List<String>> rows; // cỡ, màu, số lượng, thời gian
  final int total;
  const ReceiptPreview(this.code, this.rows, this.total);
}

class AssistantReply {
  final String answer;
  final List<String> sources;
  final bool usedLive;
  final Map<String, dynamic>? proposal;
  const AssistantReply(this.answer, this.sources, this.usedLive, this.proposal);
}

class ActionPlan {
  final String text;
  final bool danger;
  final String state;
  final List<String> notes;
  final Future<dynamic> Function() run;
  final List<ReceiptPreview>? receipts; // bảng nhập hàng xem trước (mỗi mã một bảng)
  final String? doneText;
  const ActionPlan(this.text, this.danger, this.state, this.notes, this.run, {this.receipts, this.doneText});
}

class AssistantError implements Exception {
  final String message;
  const AssistantError(this.message);
  @override
  String toString() => message;
}

class AssistantNetworkError extends AssistantError {
  const AssistantNetworkError()
      : super('Không kết nối được trợ lý. Kiểm tra điện thoại có internet không; nếu vẫn lỗi, báo quản trị viên kiểm tra dịch vụ trợ lý.');
}
