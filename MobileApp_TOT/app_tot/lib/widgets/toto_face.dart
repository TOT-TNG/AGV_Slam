import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Biểu cảm của TOTO. Cùng bộ với bản web.
enum TotoMood { neutral, happy, thinking, listening, serious, sad }

/// Điều khiển khuôn mặt: đổi biểu cảm, nháy mắt, mấp máy môi. Mỗi khuôn mặt hiển thị dùng một controller.
class TotoFaceController extends ChangeNotifier {
  TotoMood mood = TotoMood.neutral;
  bool closedL = false, closedR = false;
  int talkFrame = -1; // -1 = không nói
  double lookX = 0, lookY = 0;
  Timer? _talk, _blinkT, _lookT, _calm;
  final _rnd = math.Random();
  bool _disposed = false;
  final _timers = <Timer>{};

  void _after(int ms, void Function() fn) {
    late final Timer t;
    t = Timer(Duration(milliseconds: ms), () {
      _timers.remove(t);
      if (!_disposed) fn();
    });
    _timers.add(t);
  }
  bool animate = true; // false khi người dùng tắt hoạt ảnh hệ thống

  bool get active => mood == TotoMood.thinking || mood == TotoMood.listening || talkFrame >= 0;

  void set(TotoMood m) {
    mood = m;
    closedL = closedR = false;
    _poke();
  }

  void blink({bool wink = false}) {
    closedL = true;
    closedR = !wink;
    _poke();
    _after(wink ? 420 : 130, () {
      closedL = closedR = false;
      _poke();
    });
  }

  /// Mấp máy môi trong [ms] mili-giây.
  void talk(int ms) {
    _talk?.cancel();
    talkFrame = _rnd.nextInt(4);
    _talk = Timer.periodic(const Duration(milliseconds: 115), (_) {
      talkFrame = _rnd.nextInt(4);
      _poke();
    });
    _after(ms, () {
      _talk?.cancel();
      talkFrame = -1;
      _poke();
    });
    _poke();
  }

  /// Về biểu cảm bình thường sau [ms] mili-giây.
  void calmAfter(int ms) {
    _calm?.cancel();
    _calm = Timer(Duration(milliseconds: ms), () => set(TotoMood.neutral));
  }

  /// Nháy mắt ngẫu nhiên và liếc nhìn. Gọi khi khuôn mặt hiện ra.
  void startIdle() {
    stopIdle(); // gọi lại nhiều lần vẫn chỉ có một bộ hẹn giờ
    void schedule() {
      _blinkT = Timer(Duration(milliseconds: 2500 + _rnd.nextInt(3500)), () {
        if (_disposed) return;
        blink();
        if (_rnd.nextDouble() < .2) _after(260, blink);
        schedule();
      });
    }

    schedule();
    _lookT = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      if (!animate) return;
      final th = mood == TotoMood.thinking;
      lookX = th ? 4 : (_rnd.nextDouble() - .5) * 6;
      lookY = th ? -5 : (_rnd.nextDouble() - .5) * 4;
      _poke();
    });
  }

  void stopIdle() {
    _blinkT?.cancel();
    _lookT?.cancel();
  }

  void _poke() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _talk?.cancel();
    _blinkT?.cancel();
    _lookT?.cancel();
    _calm?.cancel();
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    super.dispose();
  }
}

/// Khuôn mặt TOTO. [compact]: chỉ đầu + mặt (dùng trong nút nổi); không compact: có tai nghe và huy hiệu logo TOT trên đỉnh đầu.
class TotoFace extends StatefulWidget {
  final TotoFaceController controller;
  final double size;
  final bool compact;
  const TotoFace({super.key, required this.controller, this.size = 64, this.compact = false});

  @override
  State<TotoFace> createState() => _TotoFaceState();
}

class _TotoFaceState extends State<TotoFace> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(seconds: 12));

  @override
  void initState() {
    super.initState();
    widget.controller.startIdle();
    _spin.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final off = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    widget.controller.animate = !off;
    if (off) {
      _spin.stop();
    } else if (!_spin.isAnimating) {
      _spin.repeat();
    }
  }

  @override
  void dispose() {
    widget.controller.stopIdle();
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size * (widget.compact ? 1 : 0.94),
        child: CustomPaint(painter: _FacePainter(widget.controller, _spin, widget.compact)),
      ),
    );
  }
}

class _FacePainter extends CustomPainter {
  final TotoFaceController c;
  final Animation<double> spin;
  final bool compact;
  _FacePainter(this.c, this.spin, this.compact) : super(repaint: Listenable.merge([c, spin]));

  static const _cyan = Color(0xFF38BDF8);
  static const _indigo = Color(0xFF818CF8);

  Paint _stroke(Color col, double w) => Paint()
    ..color = col
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Path _q(double x0, double y0, double cx, double cy, double x1, double y1) => Path()
    ..moveTo(x0, y0)
    ..quadraticBezierTo(cx, cy, x1, y1);

  // Lông mày: [x0,y0,cx,cy,x1,y1] trái / phải
  List<List<double>> _brows() {
    switch (c.mood) {
      case TotoMood.happy:
        return [[95, 112, 112, 102, 128, 112], [172, 112, 188, 102, 205, 112]];
      case TotoMood.thinking:
        return [[95, 120, 112, 116, 128, 120], [172, 110, 188, 102, 205, 112]];
      case TotoMood.listening:
        return [[95, 114, 112, 106, 128, 114], [172, 114, 188, 106, 205, 114]];
      case TotoMood.serious:
        return [[95, 112, 111, 116.5, 128, 121], [172, 121, 189, 116.5, 205, 112]];
      case TotoMood.sad:
        return [[95, 123, 111, 117.5, 128, 112], [172, 112, 189, 117.5, 205, 123]];
      default:
        return [[95, 118, 112, 111, 128, 118], [172, 118, 188, 111, 205, 118]];
    }
  }

  void _mouth(Canvas canvas) {
    final line = _stroke(_cyan, 5.5);
    final fill = Paint()
      ..color = _cyan.withOpacity(c.talkFrame >= 0 ? 0.35 : 1)
      ..style = PaintingStyle.fill;
    void glow(Path p, {bool filled = false, bool softFill = false}) {
      canvas.drawPath(p, _stroke(_cyan.withOpacity(.5), 5.5)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5));
      if (filled) canvas.drawPath(p, fill);
      if (softFill) canvas.drawPath(p, Paint()..color = _cyan.withOpacity(.35));
      canvas.drawPath(p, line);
    }

    if (c.talkFrame >= 0) {
      switch (c.talkFrame) {
        case 0:
          glow(Path()..moveTo(132, 191)..quadraticBezierTo(150, 212, 168, 191)..quadraticBezierTo(150, 200, 132, 191)..close(), softFill: true);
        case 1:
          glow(Path()..moveTo(128, 189)..quadraticBezierTo(150, 222, 172, 189)..quadraticBezierTo(150, 196, 128, 189)..close(), softFill: true);
        case 2:
          glow(Path()..moveTo(136, 187)..quadraticBezierTo(150, 224, 164, 187)..quadraticBezierTo(150, 183, 136, 187)..close(), softFill: true);
        default:
          glow(_q(126, 194, 150, 200, 174, 194));
      }
      return;
    }
    switch (c.mood) {
      case TotoMood.happy:
        glow(Path()..moveTo(124, 187)..quadraticBezierTo(150, 220, 176, 187)..close(), filled: true);
      case TotoMood.thinking:
        glow(_q(136, 196, 150, 192, 164, 198));
      case TotoMood.listening:
        glow(Path()..addOval(const Rect.fromLTRB(140, 187, 160, 203)));
      case TotoMood.serious:
        glow(Path()..moveTo(132, 197)..lineTo(168, 197));
      case TotoMood.sad:
        glow(_q(130, 202, 150, 188, 170, 202));
      default:
        glow(_q(130, 191, 150, 208, 170, 191));
    }
  }

  void _eye(Canvas canvas, double cx, bool closed) {
    final happy = c.mood == TotoMood.happy;
    if (closed) {
      canvas.drawPath(_q(cx - 16, 146, cx, 154, cx + 16, 146), _stroke(_cyan, 5));
      return;
    }
    if (happy) {
      canvas.drawPath(_q(cx - 16, 148, cx, 130, cx + 16, 148), _stroke(_cyan, 5.5));
      return;
    }
    final rect = Rect.fromCenter(center: Offset(cx, 144), width: 30, height: 36);
    final shader = const LinearGradient(colors: [_cyan, _indigo]).createShader(rect);
    canvas.drawOval(rect, Paint()..shader = shader..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5));
    canvas.drawOval(rect, Paint()..shader = shader);
    canvas.drawCircle(Offset(cx + 3 + c.lookX, 139 + c.lookY), 5.5, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(cx - 5, 149), 2.5, Paint()..color = Colors.white.withOpacity(.7));
  }

  void _badge(Canvas canvas) {
    canvas.drawCircle(const Offset(150, 52), 24, Paint()..color = const Color(0xFF0F172A));
    canvas.drawCircle(const Offset(150, 52), 24, _stroke(_cyan, 2));
    if (c.active) {
      canvas.drawCircle(const Offset(150, 52), 26, _stroke(_cyan.withOpacity(.7), 4)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    }
    canvas.save();
    canvas.translate(150, 52);
    canvas.rotate(c.animate ? spin.value * 2 * math.pi : 0);
    canvas.scale(.44);
    canvas.translate(-50, -50);
    const blue = Color(0xFF0834A6);
    canvas.drawCircle(const Offset(50, 50), 46, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(50, 50), 44, _stroke(blue, 6.5));
    final s = _stroke(blue, 7.2);
    canvas.drawPath(Path()..moveTo(61, 13)..lineTo(28, 46)..quadraticBezierTo(21, 53, 28, 60)..lineTo(32, 63), s);
    canvas.drawLine(const Offset(43, 17), const Offset(58, 32), s);
    canvas.drawPath(Path()..moveTo(39, 87)..lineTo(72, 54)..quadraticBezierTo(79, 47, 72, 40)..lineTo(68, 37), s);
    canvas.drawLine(const Offset(42, 68), const Offset(57, 83), s);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Khung nhìn như bản web: đủ mặt (kèm tai nghe + huy hiệu) hoặc chỉ đầu.
    final vb = compact ? const Rect.fromLTWH(40, 44, 220, 216) : const Rect.fromLTWH(8, 6, 284, 268);
    final sc = math.min(size.width / vb.width, size.height / vb.height);
    final floatDy = (!compact && c.animate) ? math.sin(spin.value * 2 * math.pi * 3) * 3 : 0.0;
    canvas.save();
    canvas.translate((size.width - vb.width * sc) / 2, (size.height - vb.height * sc) / 2 + floatDy * sc);
    canvas.scale(sc);
    canvas.translate(-vb.left, -vb.top);

    if (!compact) {
      for (final x in [30.0, 248.0]) {
        final r = RRect.fromRectAndRadius(Rect.fromLTWH(x, 122, 22, 60), const Radius.circular(11));
        canvas.drawRRect(r, Paint()..color = const Color(0xFF1E293B));
        canvas.drawRRect(r, _stroke(const Color(0xFF6366F1), 2));
      }
    }
    final head = RRect.fromRectAndRadius(const Rect.fromLTWH(48, 42, 204, 214), const Radius.circular(70));
    canvas.drawRRect(head, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, Color(0xFFE2E8F0), Color(0xFFCBD5E1)], stops: [0, .65, 1]).createShader(head.outerRect));
    canvas.drawRRect(head, _stroke(const Color(0xFF94A3B8), 3));
    canvas.drawPath(_q(88, 58, 105, 52, 120, 53), _stroke(Colors.white.withOpacity(.85), 4));
    canvas.drawPath(_q(180, 53, 195, 52, 212, 58), _stroke(Colors.white.withOpacity(.85), 4));
    final screen = RRect.fromRectAndRadius(const Rect.fromLTWH(68, 84, 164, 150), const Radius.circular(48));
    canvas.drawRRect(screen, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0F172A), Color(0xFF1E1B4B)]).createShader(screen.outerRect));
    canvas.drawRRect(screen, _stroke(const Color(0xFF334155), 3));
    if (!compact) _badge(canvas);

    final blush = Paint()..color = const Color(0xFFF472B6).withOpacity(c.mood == TotoMood.happy ? .55 : .25);
    canvas.drawOval(Rect.fromCenter(center: const Offset(96, 172), width: 24, height: 12), blush);
    canvas.drawOval(Rect.fromCenter(center: const Offset(204, 172), width: 24, height: 12), blush);
    final b = _brows();
    for (final e in b) {
      canvas.drawPath(_q(e[0], e[1], e[2], e[3], e[4], e[5]), _stroke(_cyan, 4.5));
    }
    _eye(canvas, 112, c.closedL);
    _eye(canvas, 188, c.closedR);
    _mouth(canvas);
    if (c.mood == TotoMood.thinking) {
      final d = Paint()..color = const Color(0xFFA5B4FC);
      canvas.drawCircle(const Offset(222, 91), 4, d);
      canvas.drawCircle(const Offset(235, 78), 6, d);
      canvas.drawCircle(const Offset(252, 62), 9, d);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FacePainter old) => old.compact != compact;
}
