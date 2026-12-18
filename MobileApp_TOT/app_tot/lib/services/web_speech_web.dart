import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Web Speech API. Mỗi [start] tạo một bộ nhận dạng mới (Safari iPhone không dùng lại được ổn định).
class WebSpeech {
  JSObject? _rec;

  static JSFunction? _ctor() {
    for (final n in const ['SpeechRecognition', 'webkitSpeechRecognition']) {
      if (globalContext.has(n)) {
        final c = globalContext[n];
        if (c != null && c.isA<JSFunction>()) return c as JSFunction;
      }
    }
    return null;
  }

  static bool get supported => _ctor() != null;

  /// Phải gọi ĐỒNG BỘ trong thao tác chạm của người dùng (không `await` trước đó), nếu không Safari từ chối.
  bool start({
    required String lang,
    required void Function(String text, bool isFinal) onText,
    required void Function() onEnd,
    required void Function(String code) onError,
    required void Function(String ev) onEvent,
  }) {
    final ctor = _ctor();
    if (ctor == null) return false;
    abort();
    final JSObject rec;
    try {
      rec = ctor.callAsConstructor<JSObject>();
    } catch (e) {
      onError('constructor:$e');
      return false;
    }
    _rec = rec;
    rec['lang'] = lang.toJS;
    rec['continuous'] = false.toJS;
    rec['interimResults'] = true.toJS;
    rec['maxAlternatives'] = 1.toJS;

    void ev(String name, [void Function(JSObject)? extra]) {
      rec[name] = ((JSObject e) {
        if (!identical(_rec, rec)) return; // bộ nhận dạng cũ đã bị thay
        onEvent(name.substring(2)); // bỏ "on"
        extra?.call(e);
      }).toJS;
    }

    ev('onstart');
    ev('onaudiostart');
    ev('onspeechstart');
    ev('onnomatch');
    ev('onresult', (e) {
      final results = e['results'] as JSObject?;
      if (results == null) return;
      final n = (results['length'] as JSNumber).toDartInt;
      final sb = StringBuffer();
      var fin = true;
      for (var i = 0; i < n; i++) {
        final r = results.callMethod<JSObject?>('item'.toJS, i.toJS);
        if (r == null) continue;
        final alt = r.callMethod<JSObject?>('item'.toJS, 0.toJS);
        if (alt == null) continue;
        sb.write((alt['transcript'] as JSString).toDart);
        if (!((r['isFinal'] as JSBoolean?)?.toDart ?? false)) fin = false;
      }
      onText(sb.toString(), fin);
    });
    ev('onerror', (e) {
      final err = e['error'];
      onError(err == null ? 'unknown' : (err as JSString).toDart);
    });
    rec['onend'] = ((JSObject e) {
      if (!identical(_rec, rec)) return;
      _rec = null;
      onEvent('end');
      onEnd();
    }).toJS;

    try {
      rec.callMethod<JSAny?>('start'.toJS);
    } catch (e) {
      _rec = null;
      onError('start:$e');
      return false;
    }
    return true;
  }

  /// Kết thúc nghe nhưng vẫn trả kết quả đã nhận.
  void stop() {
    try {
      _rec?.callMethod<JSAny?>('stop'.toJS);
    } catch (_) {}
  }

  void abort() {
    final r = _rec;
    _rec = null;
    try {
      r?.callMethod<JSAny?>('abort'.toJS);
    } catch (_) {}
  }
}
