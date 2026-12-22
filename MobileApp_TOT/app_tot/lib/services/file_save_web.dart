import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

/// Web: tạo Blob rồi bấm một thẻ <a download> ẩn để trình duyệt tải file xuống.
Future<void> saveBytes(Uint8List bytes, String fileName, String mime) async {
  final blobCtor = globalContext['Blob'] as JSFunction;
  final opts = JSObject()..['type'] = mime.toJS;
  final blob = blobCtor.callAsConstructor<JSObject>([bytes.toJS].toJS, opts);
  final url = (globalContext['URL'] as JSObject).callMethod<JSString>('createObjectURL'.toJS, blob).toDart;
  final doc = globalContext['document'] as JSObject;
  final a = doc.callMethod<JSObject>('createElement'.toJS, 'a'.toJS);
  a['href'] = url.toJS;
  a['download'] = fileName.toJS;
  a['style'] = 'display:none'.toJS;
  final body = doc['body'] as JSObject;
  body.callMethod<JSAny?>('appendChild'.toJS, a);
  a.callMethod<JSAny?>('click'.toJS);
  body.callMethod<JSAny?>('removeChild'.toJS, a);
  // Chờ một nhịp rồi mới thu hồi URL để trình duyệt kịp bắt đầu tải.
  await Future<void>.delayed(const Duration(seconds: 1));
  (globalContext['URL'] as JSObject).callMethod<JSAny?>('revokeObjectURL'.toJS, url.toJS);
}
