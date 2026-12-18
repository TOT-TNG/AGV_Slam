/// Bản rỗng cho Android/iOS native (dùng plugin speech_to_text).
class WebSpeech {
  static bool get supported => false;
  bool start({
    required String lang,
    required void Function(String text, bool isFinal) onText,
    required void Function() onEnd,
    required void Function(String code) onError,
    required void Function(String ev) onEvent,
  }) =>
      false;
  void stop() {}
  void abort() {}
}
