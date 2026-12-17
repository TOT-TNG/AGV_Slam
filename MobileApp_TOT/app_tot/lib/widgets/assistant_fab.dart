import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_tot/assistant_screen.dart';
import 'package:app_tot/services/api_service.dart';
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

class _AlertBubble {
  final String text;
  final String question;
  const _AlertBubble(this.text, this.question);
}

class _AssistantFabState extends State<AssistantFab> with WidgetsBindingObserver {
  // ── Xe báo lỗi về server -> TOTO hiện bong bóng cảnh báo (đọc trường "alert" của danh sách xe; bấm vào mới hỏi TOTO) ──
  final _seen = <String>{};
  final _prevOnline = <String>{};
  final _lastOff = <String, DateTime>{};
  Timer? _pollT, _hideT;
  bool _active = true, _polling = false;
  _AlertBubble? _bubble;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pollT = Timer(const Duration(seconds: 4), () {
      _poll();
      _pollT = Timer.periodic(const Duration(seconds: 10), (_) => _poll());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _active = state == AppLifecycleState.resumed;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollT?.cancel();
    _hideT?.cancel();
    _face.dispose();
    super.dispose();
  }

  Future<void> _poll() async {
    // chỉ khi đã đăng nhập (biểu tượng đang hiện), app đang mở, và không chồng nhiều lần gọi
    if (!_active || _polling || !mounted || AssistantFab._hidden.value > 0) return;
    _polling = true;
    try {
      final d = await ApiService.rawJson('GET', '/api/execute/agv-list', timeout: const Duration(seconds: 8));
      if (!mounted) return;
      final fresh = <List<String>>[]; // [agv, nội dung]
      for (final a in (d['agvs'] as List? ?? const []).whereType<Map>()) {
        final id = '${a['agv_id'] ?? ''}';
        if (!RegExp(r'^[A-Za-z0-9_-]{1,32}$').hasMatch(id)) continue;
        if (a['connection'] == 'ONLINE') _prevOnline.add(id);
        final al = a['alert'];
        if (al is! Map) continue;
        if (al['kind'] == 'OFFLINE') {
          // chỉ báo khi xe đang online rồi MẤT kết nối; xe vốn offline thì không báo; cách nhau tối thiểu 10 phút
          final last = _lastOff[id];
          if (!_prevOnline.contains(id) || (last != null && DateTime.now().difference(last) < const Duration(minutes: 10))) continue;
          _prevOnline.remove(id);
          _lastOff[id] = DateTime.now();
          fresh.add([id, 'Mất kết nối']);
          continue;
        }
        final key = '$id|${al['kind']}|${al['since']}'; // "since" xác định một lần xảy ra lỗi: báo đúng một lần
        if (_seen.add(key)) fresh.add([id, '${al['message'] ?? al['kind']}']);
      }
      if (fresh.isNotEmpty) _announce(fresh);
    } catch (_) {
      // mất mạng hay server tạm lỗi: im lặng, lần sau thử lại
    } finally {
      _polling = false;
    }
  }

  void _announce(List<List<String>> list) {
    final first = list.first;
    var msg = first[1];
    if (msg.length > 110) msg = '${msg.substring(0, 110)}…';
    final text = '${first[0]}: $msg${list.length > 1 ? ' (và ${list.length - 1} xe khác)' : ''}';
    final q = list.length > 1 ? 'Các xe đang báo lỗi là gì và tôi nên làm gì?' : '${first[0]} đang báo lỗi gì và tôi nên làm gì?';
    HapticFeedback.mediumImpact();
    _face.set(TotoMood.serious);
    _face.talk(1400);
    _face.calmAfter(5000);
    _hideT?.cancel();
    _hideT = Timer(const Duration(seconds: 45), () {
      if (mounted) setState(() => _bubble = null);
    });
    setState(() => _bubble = _AlertBubble(text, q));
  }

  void _openFromBubble() {
    final q = _bubble?.question;
    setState(() => _bubble = null);
    _hideT?.cancel();
    widget.navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => AssistantScreen(initialQuestion: q)));
  }

  Widget _bubbleWidget(double maxW) {
    final b = _bubble!;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxW),
      child: Material(
        color: const Color(0xFFFFF1F0),
        elevation: 6,
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16), bottomLeft: Radius.circular(16), bottomRight: Radius.circular(4)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _openFromBubble,
          child: Stack(children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 9, 32, 9),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFEF4444)),
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16), bottomLeft: Radius.circular(16), bottomRight: Radius.circular(4)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                const Text('TOTO · XE BÁO LỖI', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: Color(0xFFC01818))),
                const SizedBox(height: 2),
                Text(b.text, maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, height: 1.35, color: Color(0xFF5C1111))),
                const SizedBox(height: 3),
                const Text('Bấm để hỏi TOTO nên làm gì', style: TextStyle(fontSize: 11, color: Color(0xFF9A3412))),
              ]),
            ),
            Positioned(
              right: 2,
              top: 2,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  _hideT?.cancel();
                  setState(() => _bubble = null);
                },
                child: const Padding(padding: EdgeInsets.all(7), child: Icon(Icons.close, size: 16, color: Color(0xFF5B6B8C))),
              ),
            ),
          ]),
        ),
      ),
    );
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
        final fab = GestureDetector(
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
          );
        return Positioned.fill(
          child: Stack(children: [
            if (_bubble != null)
              Positioned(right: _right, bottom: _bottom + _size + 8, child: _bubbleWidget(math.min(300, size.width - 24))),
            Positioned(right: _right, bottom: _bottom, child: fab),
          ]),
        );
      },
    );
  }
}
