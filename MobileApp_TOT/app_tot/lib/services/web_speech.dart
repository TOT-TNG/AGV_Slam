// Nhận dạng giọng nói trên TRÌNH DUYỆT (Chrome Android / Safari iPhone), gọi thẳng Web Speech API.
// Không dùng plugin speech_to_text cho web vì plugin dùng lại MỘT bộ nhận dạng cho mọi lần nghe và bật chế độ "continuous" —
// Safari iPhone khi đó chỉ nhận được lần đầu rồi im lặng. Ở đây mỗi lần bấm mic tạo bộ nhận dạng MỚI, không continuous.
export 'web_speech_stub.dart' if (dart.library.js_interop) 'web_speech_web.dart';
