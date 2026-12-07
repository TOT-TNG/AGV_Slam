import 'package:flutter/material.dart';
import '../services/agv_status.dart';
import '../services/api_service.dart';

/// Hỏi lại rồi gửi xác nhận móc / lấy / giao hàng. Trả true nếu đã gửi thành công.
Future<bool> confirmAgvStep(BuildContext context, String agvId, String kind) async {
  final (title, content) = switch (kind) {
    'hook' => ('Xác nhận móc hàng', 'Đã đưa xe hàng vào đúng vị trí móc của $agvId?'),
    'picking' => ('Xác nhận lấy hàng', '$agvId đã được lấy hàng xong, cho xe đi tiếp?'),
    _ => ('Xác nhận giao hàng', '$agvId đã giao hàng xong, cho xe đi tiếp?'),
  };
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(content),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Không')),
        ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xác nhận')),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    // Trạng thái có thể đã đổi trong lúc hộp thoại mở (vd ai đó bấm trên xe)
    final list = await ApiService.getAgvList();
    final agv = List<Map<String, dynamic>>.from(list['agvs'] ?? [])
        .firstWhere((a) => a['agv_id'] == agvId, orElse: () => <String, dynamic>{});
    if (agv.isEmpty || confirmKind(agv) != kind) {
      messenger.showSnackBar(SnackBar(content: Text('$agvId: bước này đã được xác nhận hoặc đã thay đổi')));
      return false;
    }
    if (kind == 'hook') {
      await ApiService.hookConfirm(agvId);
    } else {
      await ApiService.lifecycleAck(agvId);
    }
    messenger.showSnackBar(SnackBar(content: Text('$agvId: đã xác nhận'), backgroundColor: Colors.green));
    return true;
  } catch (e) {
    final message = e is ApiException ? e.message : e.toString();
    messenger.showSnackBar(SnackBar(content: Text('$agvId: $message'), backgroundColor: Colors.red));
    return false;
  }
}
