import 'package:flutter/material.dart';
import '../services/factory_info.dart';

/// Dải tên nhà máy, to và căn giữa — để người vận hành không điều khiển nhầm nhà máy.
class FactoryBanner extends StatelessWidget {
  const FactoryBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: FactoryInfo.name,
      builder: (_, name, __) {
        final bad = name == null || name == FactoryInfo.invalidKey;
        final color = bad ? Colors.red[800]! : const Color(0xFF0D47A1);
        return Container(
          width: double.infinity,
          color: bad ? Colors.red[50] : const Color(0xFFE3F2FD),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.factory, color: color, size: 28),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                name ?? 'Chưa xác định nhà máy',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color),
              ),
            ),
          ]),
        );
      },
    );
  }
}
