import 'package:flutter/material.dart';
import '../services/factory_info.dart';

/// Tiêu đề AppBar: tên màn hình + tên nhà máy đang điều khiển (đủ to để không nhầm nhà máy).
class FactoryTitle extends StatelessWidget {
  final String title;
  const FactoryTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: FactoryInfo.name,
      builder: (_, name, __) {
        final bad = name == null || name == FactoryInfo.invalidKey;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name ?? 'Chưa xác định nhà máy',
                style: TextStyle(
                  color: bad ? Colors.yellowAccent : Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
