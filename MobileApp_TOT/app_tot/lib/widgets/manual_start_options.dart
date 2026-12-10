import 'package:flutter/material.dart';

/// Lựa chọn xuất phát thủ công khi gửi lệnh mới sau khi hủy lệnh: hướng đi đầu tiên + vị trí hiện tại của xe.
/// Không tích "Mở rộng" thì [enabled] = false và lệnh chạy như cũ.
class ManualStart {
  bool enabled = false;
  String dir = 'fwd'; // 'fwd' = Tiến, 'bwd' = Lùi
  String? node;       // null = giữ vị trí hiện có (xe không bị coi là di chuyển)

  bool get active => enabled;
}

/// Khối "Tùy chọn mở rộng" nhúng vào hộp thoại gửi lệnh / về sạc.
/// [nodes] là danh sách robot_points của bản đồ ({name_id, name}). [onChanged] gọi setState của hộp thoại cha.
class ManualStartOptions extends StatelessWidget {
  final ManualStart value;
  final List<Map<String, dynamic>> nodes;
  final VoidCallback onChanged;

  const ManualStartOptions({
    super.key,
    required this.value,
    required this.nodes,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        CheckboxListTile(
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          value: value.enabled,
          onChanged: (v) {
            value.enabled = v ?? false;
            onChanged();
          },
          title: const Text('Tùy chọn mở rộng', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          subtitle: const Text(
            'Tự chọn hướng đi đầu tiên và vị trí xe đang đứng (dùng sau khi hủy lệnh / đẩy xe sang chỗ khác). '
            'Không tích thì xe đi như cũ.',
            style: TextStyle(fontSize: 11),
          ),
        ),
        if (value.enabled)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Hướng đi đầu tiên', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'fwd', label: Text('Tiến'), icon: Icon(Icons.arrow_upward, size: 16)),
                    ButtonSegment(value: 'bwd', label: Text('Lùi'), icon: Icon(Icons.arrow_downward, size: 16)),
                  ],
                  selected: {value.dir},
                  onSelectionChanged: (s) {
                    value.dir = s.first;
                    onChanged();
                  },
                ),
                const SizedBox(height: 10),
                const Text('Vị trí hiện tại của xe (không chọn = giữ nguyên)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: InputDecoration(
                    hintText: 'Chọn node...',
                    border: const OutlineInputBorder(),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    suffixIcon: value.node != null
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              value.node = null;
                              onChanged();
                            })
                        : null,
                  ),
                  value: nodes.any((n) => n['name_id']?.toString() == value.node) ? value.node : null,
                  items: nodes.map((n) {
                    final id = n['name_id']?.toString() ?? '';
                    final name = n['name']?.toString() ?? '';
                    return DropdownMenuItem(
                        value: id, child: Text(name.isNotEmpty && name != id ? '$id — $name' : id, overflow: TextOverflow.ellipsis));
                  }).toList(),
                  onChanged: (v) {
                    value.node = v;
                    onChanged();
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  'Xe phải đã dừng (đã hủy lệnh). Chọn sai node thì xe sẽ chạy theo vị trí sai.',
                  style: TextStyle(fontSize: 11, color: Colors.orange[800]),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
