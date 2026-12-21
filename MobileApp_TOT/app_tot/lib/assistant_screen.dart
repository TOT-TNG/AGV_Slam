import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:app_tot/services/api_service.dart';
import 'package:app_tot/services/assistant_service.dart';
import 'package:app_tot/services/web_speech.dart';
import 'package:app_tot/widgets/assistant_fab.dart';
import 'package:app_tot/widgets/toto_face.dart';
import 'package:app_tot/widgets/receipt_table.dart';

/// Trợ lý ảo: hỏi cách dùng hệ thống, xem tình trạng nhà máy, và đề xuất thao tác (người dùng bấm Xác nhận mới gửi).
class AssistantScreen extends StatefulWidget {
  final String? initialQuestion; // vd. mở từ màn Nhận hàng: tự hỏi "Tôi muốn nhập hàng"
  const AssistantScreen({super.key, this.initialQuestion});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _Msg {
  final String role; // user | assistant | err
  final String text;
  final List<String> sources;
  final bool live;
  final ActionPlan? plan;
  _Msg(this.role, this.text, {this.sources = const [], this.live = false, this.plan});
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _msgs = <_Msg>[];
  final _ctl = TextEditingController();
  final _scroll = ScrollController();
  final _face = TotoFaceController();
  bool _busy = false;
  String _status = '';

  // ── Nhập bằng giọng nói ──
  final _stt = stt.SpeechToText();
  bool _sttReady = false; // đã khởi tạo được (có quyền micro + máy hỗ trợ)
  bool _sttTried = false;
  bool _listening = false;
  String _sttBase = ''; // phần chữ có sẵn trong ô trước khi bấm mic
  final _sttTrace = <String>[]; // vết trạng thái/lỗi của lần nghe hiện tại — hiện ra khi không thu được chữ nào để biết trình duyệt chặn ở đâu
  int _sttResults = 0;

  Future<bool> _initStt() async {
    if (_sttTried) return _sttReady;
    _sttTried = true;
    try {
      _sttReady = await _stt.initialize(
        onStatus: (s) {
          _sttTrace.add(s);
          if ((s == 'done' || s == 'notListening') && mounted && _listening) _stopListenUi();
        },
        onError: (SpeechRecognitionError e) {
          if (!mounted) return;
          _sttTrace.add('lỗi:${e.errorMsg}');
          _stopListenUi();
          // Android/iOS native: error_xxx ; trình duyệt (Web Speech API): not-allowed, no-speech, ...
          final m = e.errorMsg.replaceAll('-', '_').toLowerCase();
          if (m.contains('no_match') || m.contains('timeout') && !m.contains('network') || m == 'no_speech' || m == 'aborted') {
            if (m != 'aborted') _toast('Mình chưa nghe rõ, bạn thử nói lại nhé.');
          } else if (kIsWeb && m == 'service_not_allowed') {
            _toast('iPhone chưa cho nhận dạng giọng nói. Vào Cài đặt > Cài đặt chung > Bàn phím > bật "Đọc chính tả", và Cài đặt > Siri > bật Siri, rồi thử lại.');
          } else if (m.contains('permission') || m == 'not_allowed' || m == 'audio_capture') {
            _toast(kIsWeb
                ? 'Trình duyệt chưa cho dùng micro. Bấm biểu tượng ổ khóa cạnh địa chỉ trang, cho phép Micro rồi thử lại.'
                : 'Chưa được cấp quyền micro.');
          } else if (m.contains('language')) {
            _toast('Thiết bị chưa hỗ trợ nhận dạng tiếng Việt.');
          } else if (m.contains('network')) {
            _toast('Nhận dạng giọng nói cần có mạng.');
          } else if (m.contains('not_supported') || m.contains('not supported')) {
            _toast('Trình duyệt này không hỗ trợ nhập giọng nói. Hãy mở bằng Chrome (Android) hoặc Safari (iPhone).');
          } else {
            _toast('Nhập giọng nói gặp lỗi: ${e.errorMsg}');
          }
        },
      );
    } catch (_) {
      _sttReady = false;
    }
    if (mounted) setState(() {});
    return _sttReady;
  }

  void _toast(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t), duration: const Duration(seconds: 3)));
  }

  void _stopListenUi() {
    if (!mounted) return;
    final wasListening = _listening;
    setState(() => _listening = false);
    _face.set(TotoMood.neutral);
    // Nghe xong mà không có chữ nào và cũng không có lỗi cụ thể: nói rõ vết để người dùng/kỹ sư biết trình duyệt dừng ở bước nào
    if (wasListening && _sttResults == 0 && !_sttTrace.any((t) => t.startsWith('lỗi:'))) {
      _toast('Chưa thu được chữ nào (${_sttTrace.isEmpty ? 'trình duyệt không báo gì' : _sttTrace.join(' → ')}). Hãy nói ngay sau khi biểu tượng micro chuyển đỏ.');
    }
  }

  // ── Web (Chrome Android / Safari iPhone): gọi thẳng Web Speech API, mỗi lần bấm một bộ nhận dạng mới ──
  final _web = WebSpeech();

  bool _webWanted = false; // người dùng còn muốn nghe (chưa bấm dừng)
  int _webSessions = 0;
  bool _webGotInSession = false;
  bool _webSessionStarted = false;
  DateTime _webStartedAt = DateTime.now();

  void _toggleListenWeb() {
    // KHÔNG được có `await` trước web.start: Safari chỉ cho bắt đầu nghe khi còn trong thao tác chạm của người dùng.
    if (_listening) {
      _webWanted = false;
      _web.stop(); // vẫn nhận kết quả đã nghe; onEnd sẽ tắt trạng thái nghe
      return;
    }
    if (!WebSpeech.supported) {
      _toast('Trình duyệt này không hỗ trợ nhập giọng nói. Hãy mở bằng Chrome (Android) hoặc Safari (iPhone).');
      return;
    }
    FocusScope.of(context).unfocus();
    _sttTrace.clear();
    _sttResults = 0;
    _webSessions = 0;
    _webStartedAt = DateTime.now();
    _webWanted = true;
    if (_webStartSession()) {
      setState(() => _listening = true);
      _face.set(TotoMood.listening);
    } else {
      _webWanted = false;
      _toast('Không bắt đầu nghe được (${_sttTrace.join(' → ')}).');
    }
  }

  /// Safari/Chrome ở chế độ một-câu: nghe xong 1 câu là tự kết thúc. Để nói liền nhiều câu, hết phiên mà vừa có chữ thì mở phiên mới
  /// (bộ nhận dạng mới) và nối chữ vào sau phần đã có; im lặng cả phiên, bấm dừng, hoặc quá 90 giây thì dừng hẳn.
  bool _webStartSession() {
    _sttBase = _ctl.text.trim();
    _webGotInSession = false;
    _webSessionStarted = false;
    _webSessions++;
    final n = _webSessions;
    // Safari có thể nuốt im lặng lệnh mở phiên nối tiếp (không nằm trong thao tác chạm): không có sự kiện 'start' sau 1,5 giây thì dừng
    // hẳn, giữ chữ đã nhận, để người dùng bấm mic lại (mỗi lần bấm = một câu, luôn chạy được).
    if (n > 1) {
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (!mounted || !_webWanted || _webSessions != n || _webSessionStarted) return;
        _sttTrace.add('phiên $n không khởi động');
        _webWanted = false;
        _web.abort();
        _stopListenUi();
        _toast('Bấm mic lần nữa để nói tiếp.');
      });
    }
    return _web.start(
      lang: 'vi-VN',
      onEvent: (e) {
        _sttTrace.add(e);
        if (e == 'start') _webSessionStarted = true;
        if (mounted) setState(() {});
      },
      onText: (t, fin) {
        if (!mounted) return;
        final txt = t.trim();
        if (txt.isEmpty) return;
        _sttResults++;
        _webGotInSession = true;
        setState(() {
          _ctl.text = _sttBase.isEmpty ? txt : '$_sttBase $txt';
          _ctl.selection = TextSelection.collapsed(offset: _ctl.text.length);
        });
      },
      onEnd: () {
        if (!mounted) return;
        final tooLong = DateTime.now().difference(_webStartedAt).inSeconds > 90 || _webSessions >= 12;
        if (_webWanted && _webGotInSession && !tooLong) {
          if (_webStartSession()) return; // nghe tiếp, giữ nguyên trạng thái "đang nghe"
          _sttTrace.add('không mở lại được');
        }
        _webWanted = false;
        _stopListenUi();
      },
      onError: (code) {
        _sttTrace.add('lỗi:$code');
        if (!mounted) return;
        final m = code.replaceAll('-', '_').toLowerCase();
        if (m == 'no_speech') {
          if (_sttResults == 0) _toast('Mình chưa nghe thấy gì, bạn thử nói lại nhé.');
        } else if (m == 'aborted') {
          // do mình tự hủy
        } else if (_webSessions > 1 && (m == 'not_allowed' || m == 'service_not_allowed')) {
          // phiên nối tiếp bị Safari từ chối (không nằm trong thao tác chạm): chữ đã nhận vẫn giữ nguyên
          _webWanted = false;
          _toast('Bấm mic lần nữa để nói tiếp.');
        } else if (m == 'service_not_allowed') {
          _webWanted = false;
          _toast('iPhone chưa cho nhận dạng giọng nói. Vào Cài đặt > Cài đặt chung > Bàn phím > bật "Đọc chính tả", và Cài đặt > Siri > bật Siri, rồi thử lại.');
        } else if (m == 'not_allowed' || m == 'audio_capture') {
          _webWanted = false;
          _toast('Trình duyệt chưa cho dùng micro. Bấm biểu tượng ổ khóa/aA cạnh địa chỉ trang, cho phép Micro rồi thử lại.');
        } else if (m == 'language_not_supported') {
          _webWanted = false;
          _toast('Trình duyệt chưa hỗ trợ nhận dạng tiếng Việt.');
        } else if (m == 'network') {
          _webWanted = false;
          _toast('Nhận dạng giọng nói cần có mạng.');
        } else {
          _webWanted = false;
          _toast('Nhập giọng nói gặp lỗi: $code');
        }
      },
    );
  }

  Future<void> _toggleListen() async {
    if (_busy) return;
    if (kIsWeb) {
      _toggleListenWeb();
      return;
    }
    if (_listening) {
      await _stt.stop();
      _stopListenUi();
      return;
    }
    if (!await _initStt()) {
      _toast(kIsWeb
          ? 'Trình duyệt này không hỗ trợ hoặc chưa cho dùng micro. Hãy mở bằng Chrome (Android) hoặc Safari (iPhone) và cho phép Micro.'
          : 'Không dùng được micro. Hãy cấp quyền micro cho ứng dụng trong Cài đặt của máy.');
      return;
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    _sttBase = _ctl.text.trim();
    _sttTrace.clear();
    _sttResults = 0;
    setState(() => _listening = true);
    _face.set(TotoMood.listening);
    // Web: trình duyệt nhận mã 'vi-VN' (không dò danh sách ngôn ngữ được). Native: lấy mã tiếng Việt máy có.
    String locale = kIsWeb ? 'vi-VN' : 'vi_VN';
    if (!kIsWeb) {
      try {
        final ls = await _stt.locales();
        final vi = ls.where((l) => l.localeId.toLowerCase().replaceAll('-', '_').startsWith('vi'));
        if (vi.isNotEmpty) locale = vi.first.localeId;
      } catch (_) {}
    }
    try {
      await _stt.listen(
      localeId: locale,
      listenFor: const Duration(seconds: 40),
      pauseFor: const Duration(seconds: 5), // đủ lâu để người dùng kịp bấm Cho phép ở hộp xin quyền lần đầu
      // PHẢI để partialResults = true kể cả trên web: plugin speech_to_text bản web không bao giờ đánh dấu kết quả là "cuối cùng",
      // nên nếu tắt partialResults thì mọi kết quả bị bỏ và ô nhập không nhận được chữ nào. Tự dừng nhờ pauseFor (im lặng 3 giây).
      listenOptions: stt.SpeechListenOptions(partialResults: true, cancelOnError: true, listenMode: stt.ListenMode.dictation),
      onResult: (r) {
        if (!mounted) return;
        final txt = r.recognizedWords.trim();
        if (txt.isNotEmpty) _sttResults++;
        setState(() {
          _ctl.text = _sttBase.isEmpty ? txt : '$_sttBase $txt';
          _ctl.selection = TextSelection.collapsed(offset: _ctl.text.length);
        });
        if (r.finalResult) _stopListenUi(); // chỉ điền vào ô — người dùng xem lại rồi bấm gửi
      },
    );
    } catch (e) {
      // Safari/Chrome ném ngoại lệ nếu không cho bắt đầu nghe (vd. không nằm trong thao tác chạm của người dùng)
      _sttTrace.add('lỗi:$e');
      _stopListenUi();
      _toast('Không bắt đầu nghe được: $e');
    }
  }

  static const _chips = ['Nhập hàng', 'Hiện giờ xe nào đang chạy?', 'Xe nào pin thấp?', 'Hôm nay có lệnh nào thất bại không?', 'Thêm một AGV mới thế nào?'];

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      });

  Future<void> _send([String? preset]) async {
    final q0 = (preset ?? _ctl.text).trim();
    if (q0.isEmpty || _busy) return;
    final q = q0 == 'Nhập hàng' ? 'Tôi muốn nhập hàng' : q0;
    // Chỉ nói "nhập hàng" (chưa kèm thông tin): hiện form có sẵn các ô để điền, không cần hỏi AI
    if (RegExp(r'^(tôi |mình |em |cho tôi |cho mình )?(muốn |cần |xin )?nhập hàng[.!]?$', caseSensitive: false).hasMatch(q.trim())) {
      setState(() {
        _msgs.add(_Msg('user', q));
        _msgs.add(_Msg('form', ''));
        _ctl.clear();
      });
      _face.set(TotoMood.happy);
      _face.blink(wink: true);
      _face.calmAfter(2200);
      _toBottom();
      return;
    }
    final history = _msgs.where((m) => m.role != 'err' && m.role != 'form').toList();
    final h = history.length > 6 ? history.sublist(history.length - 6) : history;
    setState(() {
      _msgs.add(_Msg('user', q));
      _ctl.clear();
      _busy = true;
      _status = 'TOT đang suy nghĩ…';
    });
    _face.set(TotoMood.thinking);
    _toBottom();
    try {
      final r = await AssistantService.ask(q, [for (final m in h) {'role': m.role, 'text': m.text}], onStatus: (s) {
        if (mounted) setState(() => _status = s);
      });
      if (!mounted) return;
      ActionPlan? plan;
      String? planErr;
      if (r.proposal != null) {
        try {
          plan = await AssistantService.plan(r.proposal!);
        } on AssistantError catch (e) {
          planErr = e.message;
        } on ApiException catch (e) {
          planErr = 'Không kiểm tra được xe: ${e.message}';
        } catch (_) {
          planErr = 'Không kiểm tra được xe, thử lại sau.';
        }
      }
      if (!mounted) return;
      setState(() {
        _msgs.add(_Msg('assistant', r.answer, sources: r.sources, live: r.usedLive, plan: plan));
        if (planErr != null) _msgs.add(_Msg('err', planErr));
      });
      final speak = (r.answer.length * 28).clamp(1200, 5000).toInt();
      _face.set(plan != null ? TotoMood.serious : TotoMood.happy); // có thẻ lệnh: nghiêm túc
      _face.talk(speak);
      if (plan == null) _face.calmAfter(speak + 1800);
    } on AssistantError catch (e) {
      if (mounted) setState(() => _msgs.add(_Msg('err', e.message)));
      _face.set(TotoMood.sad);
      _face.calmAfter(4500);
    } catch (_) {
      if (mounted) setState(() => _msgs.add(_Msg('err', 'Có lỗi, thử lại sau.')));
      _face.set(TotoMood.sad);
      _face.calmAfter(4500);
    }
    if (mounted) setState(() => _busy = false);
    _toBottom();
  }

  /// Form nhập hàng -> cùng thẻ xác nhận có bảng như khi nhắn tự do. Trả về thông báo lỗi nếu chưa dựng được.
  Future<String?> _submitForm(List<Map<String, dynamic>> items) async {
    try {
      final plan = await AssistantService.plan({'action': 'goods_receipt', 'items': items});
      if (!mounted) return null;
      setState(() => _msgs.add(_Msg('assistant', 'Mình đã tổng hợp bảng nhập hàng bên dưới. Hãy kiểm tra kỹ rồi bấm Xác nhận ghi sổ.', plan: plan)));
      _face.set(TotoMood.serious);
      _face.talk(1800);
      _toBottom();
      return null;
    } on AssistantError catch (e) {
      return e.message;
    } catch (_) {
      return 'Không tổng hợp được, thử lại.';
    }
  }

  @override
  void initState() {
    super.initState();
    AssistantFab.hide();
    final iq = widget.initialQuestion;
    if (iq != null) WidgetsBinding.instance.addPostFrameCallback((_) => _send(iq));
  }

  @override
  void dispose() {
    AssistantFab.show();
    _stt.cancel();
    _web.abort();
    _face.dispose();
    _ctl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        toolbarHeight: 68,
        title: Row(children: [
          GestureDetector(onTap: () => _face.blink(wink: true), child: TotoFace(controller: _face, size: 56)),
          const SizedBox(width: 8),
          const Text('TOT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        ]),
        backgroundColor: Colors.blue[800],
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            tooltip: 'Cuộc trò chuyện mới',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: _busy ? null : () => setState(_msgs.clear),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              children: [
                _bubble(_Msg('assistant',
                    'Xin chào! Mình là TOT. Mình giải đáp cách dùng hệ thống TOT ACS và xem được tình trạng xe, lệnh, thống kê, thang máy hiện tại. '
                    'Mình chỉ đề xuất thao tác (về sạc, gửi xe tới Tổ, dừng, hủy lệnh); xe chỉ chạy khi bạn bấm Xác nhận. Bạn cũng có thể nhắn \"nhập hàng\" để ghi hàng vừa nhập vào sổ.')),
                for (final m in _msgs) m.role == 'form' ? _ReceiptForm(key: ObjectKey(m), onSubmit: _submitForm) : _bubble(m),
                if (_busy)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                      const SizedBox(width: 10),
                      Flexible(child: Text(_status, style: TextStyle(color: Colors.grey[700], fontSize: 13))),
                    ]),
                  ),
                if (_msgs.isEmpty && !_busy)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final c in _chips) ActionChip(label: Text(c, style: const TextStyle(fontSize: 12.5)), onPressed: () => _send(c)),
                    ]),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Dòng chẩn đoán nhập giọng nói (chỉ web): các bước trình duyệt đã đi qua ở lần nghe gần nhất
              if (kIsWeb && _sttTrace.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('mic: ${_sttTrace.join(' → ')}', style: TextStyle(fontSize: 10.5, color: Colors.grey[600])),
                ),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _ctl,
                    enabled: !_busy,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 600,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    onChanged: (_) {
                      if (!_busy) {
                        _face.set(TotoMood.listening);
                        _face.calmAfter(1800);
                      }
                    },
                    decoration: InputDecoration(hintText: _listening ? 'Đang nghe… hãy nói' : 'Hỏi trợ lý…', counterText: '', border: InputBorder.none),
                  ),
                ),
                IconButton(
                  tooltip: _listening ? 'Dừng nghe' : 'Nói để nhập',
                  icon: Icon(_listening ? Icons.mic : Icons.mic_none_rounded, color: _listening ? Colors.red[600] : Colors.blue[800]),
                  onPressed: _busy ? null : _toggleListen,
                ),
                IconButton(icon: Icon(Icons.send_rounded, color: Colors.blue[800]), onPressed: _busy ? null : () { if (_listening) { if (kIsWeb) { _webWanted = false; _web.abort(); } else { _stt.stop(); } _stopListenUi(); } _send(); }),
              ]),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(_Msg m) {
    final me = m.role == 'user', err = m.role == 'err';
    final bg = me ? Colors.blue[700]! : (err ? Colors.red[50]! : Colors.white);
    final fg = me ? Colors.white : Colors.black87;
    return Column(
      crossAxisAlignment: me ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.86),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: err ? Border.all(color: Colors.red.shade300) : null,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 3, offset: const Offset(0, 1))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _markdown(m.text, fg),
            if (m.sources.isNotEmpty || m.live)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Nguồn: ${m.sources.join(' · ')}${m.live ? '${m.sources.isEmpty ? '' : ' · '}dữ liệu trực tiếp từ nhà máy' : ''}',
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
              ),
          ]),
        ),
        if (m.plan != null) _ProposalCard(plan: m.plan!, face: _face),
      ],
    );
  }

  /// Markdown tối giản: **đậm**, `mã`, gạch đầu dòng, đánh số. Không chạy HTML.
  Widget _markdown(String text, Color fg) {
    final lines = text.split('\n');
    final out = <Widget>[];
    for (final raw in lines) {
      final line = raw.trimRight();
      if (line.trim().isEmpty) {
        out.add(const SizedBox(height: 4));
        continue;
      }
      final b = RegExp(r'^\s*[-*•]\s+(.*)$').firstMatch(line);
      final n = RegExp(r'^\s*(\d+)[.)]\s+(.*)$').firstMatch(line);
      final lead = b != null ? '•  ' : (n != null ? '${n.group(1)}.  ' : '');
      final body = b?.group(1) ?? n?.group(2) ?? line;
      out.add(Padding(
        padding: EdgeInsets.only(left: lead.isEmpty ? 0 : 6, bottom: 2),
        child: Text.rich(TextSpan(style: TextStyle(color: fg, fontSize: 14, height: 1.4), children: [TextSpan(text: lead), ..._inline(body, fg)])),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: out);
  }

  List<InlineSpan> _inline(String s, Color fg) {
    final spans = <InlineSpan>[];
    final re = RegExp(r'\*\*(.+?)\*\*|`([^`]+)`');
    var i = 0;
    for (final m in re.allMatches(s)) {
      if (m.start > i) spans.add(TextSpan(text: s.substring(i, m.start)));
      if (m.group(1) != null) {
        spans.add(TextSpan(text: m.group(1), style: const TextStyle(fontWeight: FontWeight.bold)));
      } else {
        spans.add(TextSpan(text: m.group(2), style: TextStyle(fontFamily: 'monospace', backgroundColor: fg.withOpacity(0.12))));
      }
      i = m.end;
    }
    if (i < s.length) spans.add(TextSpan(text: s.substring(i)));
    return spans;
  }
}

/// Thẻ xác nhận thao tác điều khiển: chỉ gửi lệnh khi bấm Xác nhận; bấm một lần; hết hạn sau 5 phút.
class _ProposalCard extends StatefulWidget {
  final ActionPlan plan;
  final TotoFaceController face;
  const _ProposalCard({required this.plan, required this.face});

  @override
  State<_ProposalCard> createState() => _ProposalCardState();
}

class _ProposalCardState extends State<_ProposalCard> {
  final _born = DateTime.now();
  bool _sending = false;
  String? _result;

  Future<void> _confirm() async {
    if (DateTime.now().difference(_born) > const Duration(minutes: 5)) {
      setState(() => _result = 'Đề xuất đã hết hạn, hãy hỏi lại.');
      widget.face.set(TotoMood.neutral);
      return;
    }
    setState(() => _sending = true);
    try {
      final r = await widget.plan.run();
      final st = r is Map ? r['status'] : null;
      setState(() => _result = widget.plan.doneText ?? (st == 'dispatched' ? 'Đã gửi lệnh, xe bắt đầu chạy.' : (st == 'queued' ? 'Đã đưa vào hàng đợi của xe.' : 'Đã gửi.')));
      widget.face.set(TotoMood.happy);
      widget.face.blink(wink: true);
      widget.face.calmAfter(2500);
    } on ApiException catch (e) {
      setState(() => _result = 'Không gửi được: ${e.message}');
      widget.face.set(TotoMood.sad);
      widget.face.calmAfter(3500);
    } catch (_) {
      setState(() => _result = 'Không gửi được: lỗi kết nối.');
      widget.face.set(TotoMood.sad);
      widget.face.calmAfter(3500);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.plan;
    final color = p.danger ? Colors.red : (p.receipts != null ? Colors.blue : Colors.orange);
    return Container(
      margin: const EdgeInsets.only(top: 2, bottom: 6),
      padding: const EdgeInsets.all(12),
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.92),
      decoration: BoxDecoration(color: color.withOpacity(0.10), border: Border.all(color: color.withOpacity(0.6)), borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Cần bạn xác nhận', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(p.text),
        if (p.receipts != null)
          for (final t in p.receipts!)
            ReceiptTable(code: t.code, columns: const ['Cỡ', 'Màu', 'SL', 'Thời gian'], rows: t.rows, total: t.total),
        if (p.state.isNotEmpty) ...[const SizedBox(height: 4), Text(p.state, style: TextStyle(fontSize: 12, color: Colors.grey[700]))],
        for (final n in p.notes) Padding(padding: const EdgeInsets.only(top: 4), child: Text(n, style: TextStyle(fontSize: 12, color: Colors.orange[900]))),
        const SizedBox(height: 8),
        if (_result != null)
          Text(_result!, style: const TextStyle(fontWeight: FontWeight.w600))
        else
          Row(children: [
            Expanded(
                child: OutlinedButton(
                    onPressed: _sending
                        ? null
                        : () {
                            setState(() => _result = 'Đã bỏ qua, chưa gửi gì.');
                            widget.face.set(TotoMood.neutral);
                          },
                    child: const Text('Bỏ qua'))),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: p.danger ? Colors.red : (p.receipts != null ? Colors.blue[700] : Colors.orange[700]), foregroundColor: Colors.white),
                onPressed: _sending ? null : _confirm,
                child: Text(_sending ? (p.receipts != null ? 'Đang ghi…' : 'Đang gửi…') : (p.receipts != null ? 'Xác nhận ghi sổ' : 'Xác nhận')),
              ),
            ),
          ]),
      ]),
    );
  }
}

/// Form nhập hàng có sẵn các đầu mục: người dùng chỉ điền phần chính.
class _FormRow {
  final code = TextEditingController();
  final size = TextEditingController();
  final color = TextEditingController();
  final qty = TextEditingController();
  DateTime? at; // null = bây giờ
  void dispose() {
    code.dispose();
    size.dispose();
    color.dispose();
    qty.dispose();
  }
}

class _ReceiptForm extends StatefulWidget {
  final Future<String?> Function(List<Map<String, dynamic>> items) onSubmit;
  const _ReceiptForm({super.key, required this.onSubmit});

  @override
  State<_ReceiptForm> createState() => _ReceiptFormState();
}

class _ReceiptFormState extends State<_ReceiptForm> {
  final _rows = <_FormRow>[_FormRow()];
  bool _closed = false, _busy = false, _cancelled = false;
  String? _error;

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Future<void> _pickTime(_FormRow r) async {
    final base = r.at ?? DateTime.now();
    final d = await showDatePicker(context: context, initialDate: base, firstDate: DateTime(base.year - 1), lastDate: DateTime.now().add(const Duration(days: 1)));
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(base));
    if (t == null || !mounted) return;
    setState(() => r.at = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  Future<void> _submit() async {
    final items = <Map<String, dynamic>>[];
    for (var i = 0; i < _rows.length; i++) {
      final r = _rows[i];
      final qty = int.tryParse(r.qty.text.trim());
      if (r.code.text.trim().isEmpty) return setState(() => _error = 'Dòng ${i + 1}: nhập mã hàng.');
      if (qty == null || qty < 1) return setState(() => _error = 'Dòng ${i + 1}: số lượng phải là số lớn hơn 0.');
      final a = r.at;
      items.add({
        'item_code': r.code.text.trim().toUpperCase(),
        'size': r.size.text.trim(),
        'color': r.color.text.trim(),
        'qty': qty,
        'received_at': a == null ? '' : '${a.year}-${_two(a.month)}-${_two(a.day)} ${_two(a.hour)}:${_two(a.minute)}',
      });
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await widget.onSubmit(items);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (err == null) {
        _closed = true;
      } else {
        _error = err;
      }
    });
  }

  InputDecoration _dec(String label, {bool req = false}) => InputDecoration(
        labelText: req ? '$label *' : label,
        isDense: true,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      );

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width * 0.94;
    if (_closed) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(12)),
        child: Text(_cancelled ? 'Đã hủy form nhập hàng.' : 'Đã điền form nhập hàng (${_rows.length} dòng). Kiểm tra bảng bên dưới.', style: TextStyle(color: Colors.blue[900], fontSize: 13)),
      );
    }
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      constraints: BoxConstraints(maxWidth: w),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.blue.shade200)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Nhập hàng: điền thông tin', style: TextStyle(fontWeight: FontWeight.bold)),
        Text('Mã hàng và số lượng là bắt buộc; cỡ, màu có thể bỏ trống.', style: TextStyle(fontSize: 12, color: Colors.grey[700])),
        for (var i = 0; i < _rows.length; i++) ...[
          const SizedBox(height: 10),
          Row(children: [
            Text('Dòng ${i + 1}', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.blue[800], fontSize: 13)),
            const Spacer(),
            if (_rows.length > 1)
              InkWell(
                onTap: _busy ? null : () => setState(() => _rows.removeAt(i).dispose()),
                child: Padding(padding: const EdgeInsets.all(4), child: Icon(Icons.close, size: 18, color: Colors.grey[600])),
              ),
          ]),
          const SizedBox(height: 6),
          TextField(controller: _rows[i].code, textCapitalization: TextCapitalization.characters, decoration: _dec('Mã hàng', req: true)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: _rows[i].size, decoration: _dec('Cỡ'))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _rows[i].color, decoration: _dec('Màu'))),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: _rows[i].qty, keyboardType: TextInputType.number, decoration: _dec('Số lượng', req: true))),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(42)),
                onPressed: _busy ? null : () => _pickTime(_rows[i]),
                icon: const Icon(Icons.schedule, size: 16),
                label: Text(_rows[i].at == null ? 'Bây giờ' : '${_two(_rows[i].at!.day)}/${_two(_rows[i].at!.month)} ${_two(_rows[i].at!.hour)}:${_two(_rows[i].at!.minute)}', style: const TextStyle(fontSize: 12.5)),
              ),
            ),
          ]),
        ],
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _busy || _rows.length >= 20
                ? null
                : () => setState(() {
                      final last = _rows.last, n = _FormRow();
                      n.code.text = last.code.text; // thường cùng mã hàng, khác cỡ/màu
                      n.at = last.at;
                      _rows.add(n);
                    }),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Thêm dòng'),
          ),
        ),
        if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12.5))),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: _busy ? null : () => setState(() { _closed = true; _cancelled = true; }), child: const Text('Hủy'))),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[700], foregroundColor: Colors.white),
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Đang tổng hợp…' : 'Tổng hợp bảng'),
            ),
          ),
        ]),
      ]),
    );
  }
}
