import 'package:flutter/material.dart';
import 'package:app_tot/services/api_service.dart';
import 'package:app_tot/services/assistant_service.dart';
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

  static const _chips = ['Nhập hàng', 'Hiện giờ xe nào đang chạy?', 'Xe nào pin thấp?', 'Hôm nay có lệnh nào thất bại không?', 'Thêm một AGV mới thế nào?'];

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      });

  Future<void> _send([String? preset]) async {
    final q0 = (preset ?? _ctl.text).trim();
    if (q0.isEmpty || _busy) return;
    final q = q0 == 'Nhập hàng' ? 'Tôi muốn nhập hàng' : q0;   // chip gợi ý: TOTO hỏi lại từng thông tin còn thiếu
    final history = _msgs.where((m) => m.role != 'err').toList();
    final h = history.length > 6 ? history.sublist(history.length - 6) : history;
    setState(() {
      _msgs.add(_Msg('user', q));
      _ctl.clear();
      _busy = true;
      _status = 'TOTO đang suy nghĩ…';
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
          const Text('TOTO', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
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
                    'Xin chào! Mình là TOTO. Mình giải đáp cách dùng hệ thống TOT ACS và xem được tình trạng xe, lệnh, thống kê, thang máy hiện tại. '
                    'Mình chỉ đề xuất thao tác (về sạc, gửi xe tới Tổ, dừng, hủy lệnh); xe chỉ chạy khi bạn bấm Xác nhận. Bạn cũng có thể nhắn \"nhập hàng\" để ghi hàng vừa nhập vào sổ.')),
                for (final m in _msgs) _bubble(m),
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
              child: Row(children: [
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
                    decoration: const InputDecoration(hintText: 'Hỏi trợ lý…', counterText: '', border: InputBorder.none),
                  ),
                ),
                IconButton(icon: Icon(Icons.send_rounded, color: Colors.blue[800]), onPressed: _busy ? null : () => _send()),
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
