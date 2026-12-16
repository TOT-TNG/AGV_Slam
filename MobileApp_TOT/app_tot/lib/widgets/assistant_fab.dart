import 'package:flutter/material.dart';
import 'package:app_tot/assistant_screen.dart';
import 'package:app_tot/widgets/toto_face.dart';

/// Biểu tượng trợ lý ảo nổi ở góc màn hình (như trên web). Hiện trên mọi màn hình trừ Đăng nhập và chính màn hình trợ lý.
/// Kéo được để không che nút bên dưới.
class AssistantFab extends StatefulWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  const AssistantFab({super.key, required this.navigatorKey});

  /// Màn hình nào không muốn hiện biểu tượng thì gọi [hide] ở initState và [show] ở dispose.
  static final ValueNotifier<int> _hidden = ValueNotifier<int>(0);
  static void hide() => WidgetsBinding.instance.addPostFrameCallback((_) => _hidden.value++);
  static void show() => WidgetsBinding.instance.addPostFrameCallback((_) => _hidden.value--);

  @override
  State<AssistantFab> createState() => _AssistantFabState();
}

class _AssistantFabState extends State<AssistantFab> {
  @override
  void dispose() {
    _face.dispose();
    super.dispose();
  }

  static const double _size = 50;
  final _face = TotoFaceController();
  double _right = 12, _bottom = 90;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AssistantFab._hidden,
      builder: (context, hidden, _) {
        if (hidden > 0) return const SizedBox.shrink();
        final size = MediaQuery.of(context).size;
        return Positioned(
          right: _right,
          bottom: _bottom,
          child: GestureDetector(
            onPanUpdate: (d) => setState(() {
              _right = (_right - d.delta.dx).clamp(4.0, size.width - _size - 4);
              _bottom = (_bottom - d.delta.dy).clamp(4.0, size.height - _size - 40);
            }),
            child: Material(
              color: const Color(0xFFEAF3FF),
              elevation: 4,
              shape: const CircleBorder(side: BorderSide(color: Color(0xFF38BDF8), width: 2)),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => widget.navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => const AssistantScreen())),
                child: SizedBox(
                  width: _size,
                  height: _size,
                  child: Stack(alignment: Alignment.center, children: [
                    // dự phòng: nếu khuôn mặt không vẽ được trên một trình duyệt nào đó thì vẫn thấy biểu tượng
                    Icon(Icons.smart_toy_outlined, color: Colors.blue[800], size: 22),
                    TotoFace(controller: _face, size: 46),
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
