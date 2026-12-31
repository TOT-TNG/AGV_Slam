/* Trợ lý ảo TOT ACS — nút chat nổi, hỏi đáp về cách dùng hệ thống.
   Gọi dịch vụ trợ lý trên VPS (assistant/assistant.py). Chỉ tra cứu tài liệu: không xem dữ liệu xe, không điều khiển được gì.
   Đổi địa chỉ dịch vụ: window.ASSISTANT_URL = '...' trước khi nạp file này, hoặc localStorage.assistantUrl (để thử). */
(function () {
  if (window.__tmAssistant) return;
  try { if (window.top !== window.self) return; } catch (e) { return; }      // trang nhúng trong khung khác: để trang cha lo
  window.__tmAssistant = true;

  const URL_BASE = (window.ASSISTANT_URL || (function () { try { return localStorage.getItem('assistantUrl'); } catch (e) { return null; } })() || 'https://iot.tot360.com.vn/assistant').replace(/\/+$/, '');
  const KEY = 'assistantChat';

  const T = {
    vi: { title: 'TOT', ph: 'Nhập câu hỏi…', send: 'Gửi', open: 'Mở TOT', close: 'Đóng', clear: 'Cuộc trò chuyện mới',
      hello: 'Xin chào! Mình là TOT. Mình giải đáp cách dùng hệ thống TOT ACS và xem được tình trạng xe, lệnh, thống kê, thang máy hiện tại để giải thích. Mình chỉ đề xuất thao tác điều khiển (đi tới node, về sạc, dừng, hủy lệnh); xe chỉ chạy khi bạn bấm Xác nhận.',
      thinking: 'TOT đang suy nghĩ…', fbUp: 'Câu trả lời hữu ích', fbDown: 'Câu trả lời chưa đúng', fbAsk: 'Cách xử lý đúng là gì? (nếu bạn biết, kỹ sư quản trị sẽ xem và bổ sung vào kho kiến thức)', fbSend: 'Gửi', fbSkip: 'Bỏ qua', fbThanks: 'Cảm ơn bạn đã phản hồi.', fbFail: 'Chưa gửi được phản hồi, thử lại sau.', source: 'Nguồn', live: 'dữ liệu trực tiếp từ nhà máy', net: 'Không kết nối được trợ lý. Kiểm tra máy đang mở web có ra internet không; nếu vẫn lỗi, báo quản trị viên kiểm tra dịch vụ trợ lý trên VPS.', err: 'Có lỗi, thử lại sau.', hint: 'Gợi ý' },
    en: { title: 'TOT', ph: 'Type your question…', send: 'Send', open: 'Open TOT', close: 'Close', clear: 'New conversation',
      hello: 'Hi! I am TOT. I answer questions about using TOT ACS and can look at the current state of vehicles, commands, statistics and elevators to explain things. I can only propose control actions (go to node, charge, stop, cancel); a vehicle moves only after you press Confirm.',
      thinking: 'TOT is thinking…', fbUp: 'Helpful answer', fbDown: 'Wrong answer', fbAsk: 'What is the correct fix? (if you know it, an administrator engineer will review it and add it to the knowledge base)', fbSend: 'Send', fbSkip: 'Skip', fbThanks: 'Thanks for your feedback.', fbFail: 'Could not send feedback, try again later.', source: 'Sources', live: 'live factory data', net: 'Cannot reach the assistant. Check that this computer has internet; if it still fails, ask the administrator to check the assistant service on the VPS.', err: 'Something went wrong, try again later.', hint: 'Suggestions' },
  };
  const SUGGEST = {
    vi: { map: ['Kiểm tra giúp mình cấu hình trước khi chạy', 'Làm sao vẽ khu vực và căn ngang các khối?', 'Cấm một loại xe đi vào khu vực thế nào?'], agv: ['Kiểm tra giúp mình cấu hình trước khi chạy', 'Xe nào đang offline?', 'Thêm một AGV mới thế nào?'],
      tasklist: ['Quy trình đã lưu có chứa điểm đến không?', 'Làm sao sửa hoặc xóa một quy trình?'], taskcreate: ['Tạo quy trình tác vụ thế nào?', 'Có những bước nào trong quy trình?'],
      statistics: ['Tháng này xe chạy được bao nhiêu chuyến?', 'Đọc biểu đồ thống kê thế nào?'], journal: ['Xem lại lịch sử lệnh ở đâu?', 'Logs dùng để làm gì?'],
      settings: ['Kết nối WMS/ERP thế nào?', 'Chọn broker cục bộ hay đám mây?'], elevator: ['Thang máy hiện đang ở trạng thái nào?', 'Thang báo lỗi thì làm gì?'],
      simfleet: ['Hướng dẫn mình thực hành với mô phỏng', 'Mô phỏng Fleet dùng để làm gì?', 'Mô phỏng có ghi vào dữ liệu thật không?'],
      def: ['Kiểm tra giúp mình cấu hình trước khi chạy', 'Hiện giờ xe nào đang chạy?', 'Xe nào pin thấp?', 'Hôm nay có lệnh nào thất bại không?'] },
    en: { map: ['Check my configuration before running', 'How do I draw zones and align shapes?', 'How do I keep a vehicle type out of an area?'], agv: ['Check my configuration before running', 'Which vehicles are offline?', 'How do I add a new AGV?'],
      tasklist: ['Does a saved workflow contain destinations?', 'How do I rename or delete a workflow?'], taskcreate: ['How do I create a task workflow?', 'Which steps can a workflow have?'],
      statistics: ['How many trips did the vehicles run this month?', 'How do I read the statistics charts?'], journal: ['Where is the command history?', 'What are the Logs for?'],
      settings: ['How do I connect WMS/ERP?', 'Local or cloud broker?'], elevator: ['What state are the elevators in right now?', 'What if the elevator shows an error?'],
      simfleet: ['Guide me through practicing with the simulation', 'What is Fleet Simulation for?', 'Does simulation write real data?'],
      def: ['Check my configuration before running', 'Which vehicles are running now?', 'Which vehicles have low battery?', 'Did any command fail today?'] },
  };

  /* ── Công cụ CHỈ-ĐỌC chạy ngay tại trình duyệt, trong mạng nhà máy ──────────────────────────
     Trợ lý (trên VPS) chỉ nói "cần xem X"; trình duyệt tự gọi API của nhà máy rồi gửi kết quả đã lược bớt lên.
     Chỉ GET, chỉ các đường dẫn dưới đây. Không gửi địa chỉ IP/cổng và tên người thao tác. Không có công cụ nào ghi hay điều khiển. */
  const FACTORY_API = location.protocol + '//' + (location.hostname || 'localhost') + ':8000';
  const pad = (n) => String(n).padStart(2, '0');
  const iso = (d) => d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate());
  const stamp = (t) => { if (!t) return null; const d = new Date(t * 1000); return iso(d) + ' ' + pad(d.getHours()) + ':' + pad(d.getMinutes()) + ':' + pad(d.getSeconds()); };
  const getJson = async (path) => {
    const ctl = new AbortController(); const timer = setTimeout(() => ctl.abort(), 8000);
    try { const r = await fetch(FACTORY_API + path, { signal: ctl.signal }); if (!r.ok) throw new Error('HTTP ' + r.status); return await r.json(); }
    finally { clearTimeout(timer); }
  };
  const agvId = (a) => { const v = String((a && a.agv_id) || '').trim(); if (!/^[A-Za-z0-9_-]{1,32}$/.test(v)) throw new Error('agv_id không hợp lệ'); return v; };
  const TOOLS = {
    get_fleet_status: { vi: 'Đang xem trạng thái các xe…', en: 'Checking vehicle status…', run: async () => {
      const d = await getJson('/api/execute/agv-list');
      return (d.agvs || []).map((a) => ({ agv_id: a.agv_id, loai_xe: a.agv_type, ket_noi: a.connection, node_hien_tai: a.current_node, pin_phan_tram: a.battery, pin_thap: !!a.battery_low,
        dang_chay: !!a.driving, dang_ban: !!a.is_busy, tam_dung: !!a.paused, so_lenh_cho: a.queue_size, lenh_dang_chay: a.running_cmd, canh_bao: a.alert ? { loai: a.alert.kind, noi_dung: a.alert.message } : null,
        che_do: a.operating_mode || a.op_mode, thay_doi_lan_cuoi: typeof a.last_seen === 'number' ? stamp(a.last_seen) : a.last_seen }));
    } },
    get_agv_queue: { vi: 'Đang xem hàng đợi lệnh…', en: 'Checking the command queue…', run: async (a) => getJson('/api/execute/queue-status/' + encodeURIComponent(agvId(a))) },
    get_recent_commands: { vi: 'Đang xem lịch sử lệnh…', en: 'Checking recent commands…', run: async (a) => {
      const limit = Math.max(1, Math.min(20, parseInt(a && a.limit, 10) || 10));
      const want = a && a.agv_id ? agvId(a) : null;
      const d = await getJson('/api/execute/history?limit=' + (want ? 200 : limit) + (want ? '&agv_id=' + encodeURIComponent(want) : ''));
      return (d.history || []).filter((h) => !want || h.agv_id === want).slice(0, limit).map((h) => ({ agv_id: h.agv_id, lenh: h.command_label || h.command, diem_den: h.dest_node,
        trang_thai: h.status, giao_luc: stamp(h.queued_at), bat_dau: stamp(h.started_at), xong_luc: stamp(h.completed_at), ghi_chu: h.notes }));
    } },
    get_task_stats: { vi: 'Đang xem thống kê…', en: 'Checking statistics…', run: async (a) => {
      const p = String((a && a.period) || 'month'); let url;
      if (p === 'today') { const t = iso(new Date()); url = '/api/statistics/trips?period=custom&date_from=' + t + '&date_to=' + t; }
      else if (['week', 'month', 'quarter', 'year'].includes(p)) url = '/api/statistics/trips?period=' + p;
      else throw new Error('period không hợp lệ');
      const d = await getJson(url);
      // Đơn vị là CHUYẾN ĐI (1 chuỗi lệnh cùng session hoàn tất), KHÔNG phải số lệnh lẻ
      const sm = d.summary || {};
      return { don_vi: 'chuyến đi (mỗi chuyến = 1 chuỗi lệnh cùng lượt; không phải số lệnh lẻ)', tu_ngay: d.date_from, den_ngay: d.date_to,
        tong_chuyen: sm.total, chuyen_hoan_thanh: sm.completed, chuyen_that_bai: sm.failed, chuyen_da_huy: sm.cancelled, chuyen_dang_chay: sm.running,
        thoi_gian_TB_1_chuyen_giay: d.avg_trip_duration_s, so_lenh_TB_moi_chuyen: d.avg_steps_per_trip,
        theo_trang_thai_chuyen: d.by_status, theo_xe: (d.by_agv || []).map((x) => ({ agv_id: x.agv_id, tong_chuyen: x.total, hoan_thanh: x.completed, that_bai: x.failed })) };
    } },
    get_elevators: { vi: 'Đang xem thang máy…', en: 'Checking elevators…', run: async () => {
      const d = await getJson('/api/execute/elevators');
      return (d.elevators || []).map((e) => ({ id: e.id, ten: e.name, trang_thai: e.state, tang: e.floor, pha: e.phase, so_xe_cho: (e.queue || []).length,
        thiet_bi_ket_noi: Object.fromEntries(Object.entries(e.devices || {}).map(([k, v]) => [k, v && v.connection])) }));
    } },
  };
  // Rà soát cấu hình (assistant_check.js, nạp khi cần) và chẩn đoán một xe: chỉ GET, đã lược bớt IP/mật khẩu trước khi gửi lên
  const loadScript = (src) => new Promise((ok, no) => { const el = document.createElement('script'); el.src = src; el.onload = ok; el.onerror = () => no(new Error('không nạp được ' + src)); document.head.appendChild(el); });
  const scrub = (t) => String(t == null ? '' : t).replace(/\b\d{1,3}(?:\.\d{1,3}){3}(?::\d+)?\b/g, '[ip]').replace(/(password|passwd|mật khẩu|token|api[_ -]?key)\s*[:=]\s*\S+/gi, '$1=[ẩn]').replace(/[\x00-\x1f]/g, ' ').slice(0, 240);
  TOOLS.check_config = { vi: 'Đang rà soát cấu hình…', en: 'Checking the configuration…', run: async () => {
    if (!window.TOTO_CHECK) await loadScript('/app/assistant_check.js');
    return window.TOTO_CHECK.run(getJson);
  } };
  TOOLS.diagnose_agv = { vi: 'Đang thu thập thông tin chẩn đoán…', en: 'Collecting diagnostic data…', run: async (a) => {
    const id = agvId(a);
    const [list, queue, hist, logs] = await Promise.all([
      getJson('/api/execute/agv-list'), getJson('/api/execute/queue-status/' + encodeURIComponent(id)).catch(() => null),
      getJson('/api/execute/history?limit=200&agv_id=' + encodeURIComponent(id)).catch(() => ({})), getJson('/api/journal/logs?limit=500').catch(() => ({})),
    ]);
    const x = (list.agvs || []).find((v) => v.agv_id === id);
    if (!x) throw new Error('không thấy xe ' + id);
    const lines = (logs.logs || []).filter((l) => String(l.m || '').includes(id)).slice(0, 25).reverse().map((l) => stamp(l.t).slice(11) + ' ' + scrub(l.m));
    return {
      xe: { agv_id: x.agv_id, loai_xe: x.agv_type_raw || x.agv_type, ket_noi: x.connection, thay_doi_lan_cuoi: typeof x.last_seen === 'string' ? x.last_seen.replace('T', ' ').slice(0, 19) : x.last_seen, node_hien_tai: x.current_node, pin_phan_tram: x.battery, dang_chay: !!x.driving, tam_dung: !!x.paused,
            che_do: x.operating_mode, giai_doan: x.task_lifecycle, so_lenh_cho: x.queue_size, lenh_dang_chay: x.running_cmd, ban_do: x.map_id || null },
      canh_bao: x.alert ? { loai: x.alert.kind, noi_dung: scrub(x.alert.message), ke_tu_giay: x.alert.elapsed_sec } : null,
      hang_doi: queue, lenh_gan_day: (hist.history || []).slice(0, 5).map((h) => ({ lenh: h.command_label || h.command, diem_den: h.dest_node, trang_thai: h.status, giao_luc: stamp(h.queued_at), xong_luc: stamp(h.completed_at), ghi_chu: scrub(h.notes) })),
      nhat_ky_gan_nhat_nhac_toi_xe: lines.length ? lines : 'không có dòng nhật ký nào gần đây nhắc tới xe này',
    };
  } };
  const trim = (v) => { let t = JSON.stringify(v); if (t.length > 7000) t = t.slice(0, 7000) + '…(đã cắt bớt)'; return t; };

  const q = new URLSearchParams(location.search);
  const kept = (k) => { try { return localStorage.getItem(k); } catch (e) { return null; } };
  let lang = (q.get('lang') || kept('glassLang')) === 'en' ? 'en' : 'vi';
  const L = () => T[lang];
  const page = (location.pathname.split('/').pop() || '').replace('.html', '');

  let chat = [];
  try { chat = JSON.parse(sessionStorage.getItem(KEY) || '[]'); } catch (e) { chat = []; }
  const save = () => { try { sessionStorage.setItem(KEY, JSON.stringify(chat.slice(-30))); } catch (e) {} };

  const css = document.createElement('style');
  css.textContent = `
#tma, #tma * { box-sizing: border-box; font-family: Arial, 'Segoe UI', sans-serif; }
#tma { --tma-bg: rgba(20,36,72,.92); --tma-fg: #eef3ff; --tma-mute: #a9b8d6; --tma-line: rgba(140,180,255,.25); --tma-me: linear-gradient(135deg,#0ea5c6,#2563eb); --tma-bot: rgba(255,255,255,.08); --tma-acc: #22d3ee; --tma-in: rgba(9,18,40,.6); }
html[data-theme="day"] #tma { --tma-bg: rgba(244,248,244,.96); --tma-fg: #1e2925; --tma-mute: #63736c; --tma-line: rgba(30,41,37,.15); --tma-me: linear-gradient(135deg,#1f9a88,#177b6e); --tma-bot: rgba(30,41,37,.07); --tma-acc: #177b6e; --tma-in: rgba(255,255,255,.8); }
#tma-fab { position: fixed; right: var(--tr, 22px); bottom: var(--tb, 22px); touch-action: none; z-index: 9000; width: 62px; height: 62px; padding: 0; border-radius: 50%; border: 2px solid #38bdf8; background: radial-gradient(circle at 32% 24%, #ffffff, #d6e9ff 62%, #a9cffa); cursor: pointer; display: grid; place-items: center; overflow: hidden; box-shadow: 0 10px 30px -8px rgba(0,0,0,.6), 0 0 22px -3px rgba(56,189,248,.7); transition: transform .2s; }
#tma-fab:hover { transform: scale(1.07); }
#tma-fab .tma-face { width: 58px; height: 58px; }
.tma-face { display: block; line-height: 0; } .tma-face svg { width: 100%; height: 100%; display: block; overflow: visible; }
.tma-face.float { animation: tma-float 4s ease-in-out infinite; }
@keyframes tma-float { 0%, 100% { transform: translateY(0); } 50% { transform: translateY(-3px); } }
.tma-face .tma-logo { transform-box: fill-box; transform-origin: center; animation: tma-spin 12s linear infinite; }
.tma-face.act .tma-logo { animation: tma-spin 5s linear infinite, tma-glow 1.4s ease-in-out infinite; }
@keyframes tma-spin { to { transform: rotate(360deg); } }
@keyframes tma-glow { 0%, 100% { filter: drop-shadow(0 0 3px rgba(56,189,248,.7)); } 50% { filter: drop-shadow(0 0 9px rgba(56,189,248,1)); } }
#tma-head .tma-face svg, #tma-fab .tma-face svg { width: 100%; height: 100%; fill: initial; stroke: initial; stroke-width: initial; stroke-linecap: initial; stroke-linejoin: initial; }
#tma-hface { width: 74px; height: 70px; flex: none; cursor: pointer; margin: -4px 0 -6px; }
#tma-box { position: fixed; right: var(--tr, 22px); bottom: calc(var(--tb, 22px) + 72px); z-index: 9001; width: min(390px, calc(100vw - 24px)); height: min(560px, max(260px, calc(100vh - var(--tb, 22px) - 94px))); display: none; flex-direction: column; border-radius: 22px; border: 1px solid var(--tma-line); background: var(--tma-bg); color: var(--tma-fg); backdrop-filter: blur(22px); box-shadow: 0 28px 70px -18px rgba(0,0,0,.65); overflow: hidden; }
#tma-box.on { display: flex; animation: tma-in .22s ease-out; }
@keyframes tma-in { from { opacity: 0; transform: translateY(14px) scale(.97); } }
@media (prefers-reduced-motion: reduce) { #tma-box.on { animation: none; } #tma-fab { transition: none; } .tma-face.float, .tma-face .tma-logo, .tma-face.act .tma-logo { animation: none; } }
#tma-head { display: flex; align-items: center; gap: 10px; padding: 12px 14px 10px 12px; border-bottom: 1px solid var(--tma-line); }
#tma-head b { display: block; font-size: 18px; letter-spacing: .06em; }
#tma-head div { flex: 1; min-width: 0; }
#tma-head button { width: 30px; height: 30px; border-radius: 9px; border: 0; background: var(--tma-bot); color: var(--tma-fg); cursor: pointer; display: grid; place-items: center; }
#tma-head button:hover { background: var(--tma-line); }
#tma-head svg { width: 16px; height: 16px; fill: none; stroke: currentColor; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round; }
#tma-msgs { flex: 1; overflow-y: auto; padding: 14px; display: flex; flex-direction: column; gap: 10px; scrollbar-width: thin; }
.tma-m { max-width: 88%; padding: 9px 12px; border-radius: 14px; font-size: 13.5px; line-height: 1.5; word-wrap: break-word; }
.tma-m.bot { align-self: flex-start; background: var(--tma-bot); border-bottom-left-radius: 4px; }
.tma-m.me { align-self: flex-end; background: var(--tma-me); color: #fff; border-bottom-right-radius: 4px; }
.tma-m.err { align-self: flex-start; background: rgba(239,68,68,.16); color: var(--tma-fg); border: 1px solid rgba(239,68,68,.4); }
.tma-m p { margin: 0 0 6px; } .tma-m p:last-child { margin: 0; }
.tma-m ol, .tma-m ul { margin: 4px 0 6px; padding-left: 20px; }
.tma-m code { background: rgba(127,127,127,.22); padding: 1px 5px; border-radius: 5px; font-family: Consolas, monospace; font-size: 12px; }
.tma-src { margin-top: 7px; padding-top: 6px; border-top: 1px dashed var(--tma-line); font-size: 11px; color: var(--tma-mute); }
.tma-fb { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; margin-top: 6px; }
.tma-fb button { border: 1px solid var(--tma-line); background: transparent; color: var(--tma-mute); border-radius: 999px; padding: 2px 9px; font-size: 13px; cursor: pointer; line-height: 1.5; }
.tma-fb button:hover { color: var(--tma-acc); border-color: var(--tma-acc); }
.tma-fb button.on { color: var(--tma-acc); border-color: var(--tma-acc); }
.tma-fb textarea { width: 100%; min-height: 54px; resize: vertical; padding: 7px 9px; border-radius: 10px; border: 1px solid var(--tma-line); background: var(--tma-in); color: var(--tma-fg); font-size: 12px; }
.tma-fb .note { font-size: 11px; color: var(--tma-mute); }
.tma-card { align-self: flex-start; max-width: 92%; padding: 11px 12px; border-radius: 14px; border: 1px solid rgba(245,158,11,.55); background: rgba(245,158,11,.12); font-size: 13px; line-height: 1.5; }
.tma-card.danger { border-color: rgba(239,68,68,.6); background: rgba(239,68,68,.12); }
.tma-card b.t { display: block; margin-bottom: 4px; }
.tma-card .st { margin-top: 5px; font-size: 12px; color: var(--tma-mute); }
.tma-card .warn { margin-top: 5px; font-size: 12px; color: #f59e0b; }
.tma-card .row { display: flex; gap: 8px; margin-top: 9px; }
.tma-card button { flex: 1; padding: 7px 10px; border-radius: 10px; border: 1px solid var(--tma-line); background: transparent; color: var(--tma-fg); font: inherit; font-weight: 600; cursor: pointer; }
.tma-card button.go { background: #f59e0b; border-color: #f59e0b; color: #1a1205; }
.tma-card.danger button.go { background: #ef4444; border-color: #ef4444; color: #fff; }
.tma-card button:disabled { opacity: .5; cursor: default; }
.tma-card .res { margin-top: 8px; font-weight: 600; }
.tma-dots span { display: inline-block; width: 6px; height: 6px; margin-right: 3px; border-radius: 50%; background: var(--tma-mute); animation: tma-b 1s infinite; }
.tma-dots span:nth-child(2) { animation-delay: .15s; } .tma-dots span:nth-child(3) { animation-delay: .3s; }
@keyframes tma-b { 0%, 80%, 100% { opacity: .25; transform: translateY(0); } 40% { opacity: 1; transform: translateY(-3px); } }
#tma-tip { position: fixed; right: calc(var(--tr, 22px) + 6px); bottom: calc(var(--tb, 22px) + 72px); z-index: 9002; max-width: 270px; display: none; padding: 10px 30px 10px 13px; border-radius: 16px 16px 4px 16px; border: 1px solid #38bdf8; background: #f4f9ff; color: #16294d; font-size: 13px; line-height: 1.45; cursor: pointer; box-shadow: 0 14px 34px -10px rgba(0,0,0,.55); }
#tma-tip.on { display: block; animation: tma-in .25s ease-out; }
#tma-tip small { display: block; margin-bottom: 2px; font-size: 10.5px; font-weight: 700; letter-spacing: .08em; color: #0a6fa8; }
#tma-tip:hover { background: #fff; }
#tma-tip.err { border-color: #ef4444; background: #fff1f0; color: #5c1111; box-shadow: 0 14px 34px -10px rgba(239,68,68,.6); max-width: 300px; }
#tma-tip.err small { color: #c01818; }
#tma-tip.err em { display: block; margin-top: 3px; font-style: normal; font-size: 11px; color: #9a3412; }
#tma-fab.alert { animation: tma-alert 1.1s ease-in-out 4; }
@keyframes tma-alert { 0%, 100% { transform: scale(1); box-shadow: 0 10px 30px -8px rgba(0,0,0,.6), 0 0 0 0 rgba(239,68,68,.7); } 50% { transform: scale(1.08); box-shadow: 0 10px 30px -8px rgba(0,0,0,.6), 0 0 0 12px rgba(239,68,68,0); } }
@media (prefers-reduced-motion: reduce) { #tma-fab.alert { animation: none; } }
#tma-tip i { position: absolute; top: 6px; right: 7px; width: 20px; height: 20px; border-radius: 50%; display: grid; place-items: center; font-style: normal; font-size: 14px; line-height: 1; color: #5b6b8c; }
#tma-tip i:hover { background: rgba(22,41,77,.1); }
@media (prefers-reduced-motion: reduce) { #tma-tip.on { animation: none; } }
#tma-chips { display: flex; flex-wrap: wrap; gap: 6px; padding: 0 14px 8px; }
#tma-chips button { border: 1px solid var(--tma-line); background: transparent; color: var(--tma-fg); border-radius: 999px; padding: 5px 11px; font-size: 12px; cursor: pointer; }
#tma-chips button:hover { border-color: var(--tma-acc); color: var(--tma-acc); }
#tma-form { display: flex; gap: 8px; padding: 10px 12px 12px; border-top: 1px solid var(--tma-line); }
#tma-in { flex: 1; resize: none; max-height: 90px; min-height: 38px; padding: 9px 12px; border-radius: 12px; border: 1px solid var(--tma-line); background: var(--tma-in); color: var(--tma-fg); font-size: 13.5px; outline: none; }
#tma-in:focus { border-color: var(--tma-acc); }
#tma-send { width: 40px; border-radius: 12px; border: 0; background: var(--tma-me); color: #fff; cursor: pointer; display: grid; place-items: center; }
#tma-send:disabled { opacity: .45; cursor: not-allowed; }
#tma-send svg { width: 18px; height: 18px; fill: none; stroke: currentColor; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round; }`;
  document.head.appendChild(css);

  const root = document.createElement('div');
  root.id = 'tma';
  root.innerHTML = `
<svg width="0" height="0" style="position:absolute" aria-hidden="true"><defs><g id="tma-logo"><circle cx="50" cy="50" r="46" fill="#fff"/><circle cx="50" cy="50" r="44" fill="none" stroke="#0834a6" stroke-width="6.5"/><path d="M 61 13 L 28 46 Q 21 53 28 60 L 32 63" fill="none" stroke="#0834a6" stroke-width="7.2" stroke-linecap="round" stroke-linejoin="round"/><line x1="43" y1="17" x2="58" y2="32" stroke="#0834a6" stroke-width="7.2" stroke-linecap="round"/><path d="M 39 87 L 72 54 Q 79 47 72 40 L 68 37" fill="none" stroke="#0834a6" stroke-width="7.2" stroke-linecap="round" stroke-linejoin="round"/><line x1="42" y1="68" x2="57" y2="83" stroke="#0834a6" stroke-width="7.2" stroke-linecap="round"/></g></defs></svg>
<button type="button" id="tma-fab"><span id="tma-ffacehost"></span></button>
<div id="tma-tip" role="button" tabindex="0"><small>TOT</small><span id="tma-tip-t"></span><i id="tma-tip-x" title="×">×</i></div>
<section id="tma-box" role="dialog" aria-modal="false">
  <div id="tma-head"><span id="tma-hface"></span><div><b id="tma-title"></b></div>
    <button type="button" id="tma-clear"><svg viewBox="0 0 24 24"><path d="M3 12a9 9 0 1 0 3-6.7M3 4v5h5"/></svg></button>
    <button type="button" id="tma-close"><svg viewBox="0 0 24 24"><path d="M6 6l12 12M18 6L6 18"/></svg></button></div>
  <div id="tma-msgs" aria-live="polite"></div>
  <div id="tma-chips"></div>
  <form id="tma-form"><textarea id="tma-in" rows="1" maxlength="600"></textarea>
    <button type="submit" id="tma-send"><svg viewBox="0 0 24 24"><path d="M22 2L11 13M22 2l-7 20-4-9-9-4z"/></svg></button></form>
</section>`;
  document.body.appendChild(root);
  const $ = (id) => root.querySelector('#' + id);
  const box = $('tma-box'), msgs = $('tma-msgs'), input = $('tma-in'), send = $('tma-send');

  /* ── Khuôn mặt TOT (SVG): nháy mắt, liếc, biểu cảm theo trạng thái thật, mấp máy môi khi trả lời ─────────────
     Dùng chung cho nút nổi (compact) và đầu khung chat. Không phụ thuộc thư viện ngoài. */
  const REDUCED = window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches;
  const MOUTH = {
    neutral: 'M 130 191 Q 150 208 170 191', happy: 'M 124 187 Q 150 220 176 187 Z', thinking: 'M 136 196 Q 150 192 164 198',
    listening: 'M 140 195 A 10 8 0 1 0 160 195 A 10 8 0 1 0 140 195', serious: 'M 132 197 L 168 197', sad: 'M 130 202 Q 150 188 170 202',
    talk: ['M 132 191 Q 150 212 168 191 Q 150 200 132 191 Z', 'M 128 189 Q 150 222 172 189 Q 150 196 128 189 Z', 'M 136 187 Q 150 224 164 187 Q 150 183 136 187 Z', 'M 126 194 Q 150 200 174 194'],
  };
  const BROWS = {
    neutral: ['M 95 118 Q 112 111 128 118', 'M 172 118 Q 188 111 205 118'], happy: ['M 95 112 Q 112 102 128 112', 'M 172 112 Q 188 102 205 112'],
    thinking: ['M 95 120 Q 112 116 128 120', 'M 172 110 Q 188 102 205 112'], listening: ['M 95 114 Q 112 106 128 114', 'M 172 114 Q 188 106 205 114'],
    serious: ['M 95 112 L 128 121', 'M 172 121 L 205 112'], sad: ['M 95 123 L 128 112', 'M 172 112 L 205 123'],
  };
  const faces = [];
  let faceN = 0;
  function makeFace(host, compact) {
    const u = 'tf' + (++faceN);
    host.classList.add('tma-face');
    host.innerHTML = `<svg viewBox="${compact ? '40 44 220 216' : '8 6 284 268'}" aria-hidden="true">
<defs>
<linearGradient id="${u}h" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff"/><stop offset=".65" stop-color="#e2e8f0"/><stop offset="1" stop-color="#cbd5e1"/></linearGradient>
<linearGradient id="${u}s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0f172a"/><stop offset="1" stop-color="#1e1b4b"/></linearGradient>
<linearGradient id="${u}n" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#38bdf8"/><stop offset="1" stop-color="#818cf8"/></linearGradient>
<filter id="${u}g" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="3.5" result="b"/><feComposite in="SourceGraphic" in2="b" operator="over"/></filter>
</defs>
${compact ? '' : '<rect x="30" y="122" width="22" height="60" rx="11" fill="#1e293b" stroke="#6366f1" stroke-width="2"/><rect x="248" y="122" width="22" height="60" rx="11" fill="#1e293b" stroke="#6366f1" stroke-width="2"/>'}
<rect x="48" y="42" width="204" height="214" rx="70" fill="url(#${u}h)" stroke="#94a3b8" stroke-width="3"/>
<path d="M 88 58 Q 105 52 120 53" stroke="#fff" stroke-width="4" stroke-linecap="round" fill="none" opacity=".85"/><path d="M 180 53 Q 195 52 212 58" stroke="#fff" stroke-width="4" stroke-linecap="round" fill="none" opacity=".85"/>
<rect x="68" y="84" width="164" height="150" rx="48" fill="url(#${u}s)" stroke="#334155" stroke-width="3"/>
${compact ? '' : `<g transform="translate(128,30)"><circle cx="22" cy="22" r="24" fill="#0f172a" stroke="#38bdf8" stroke-width="2"/><g class="tma-logo"><svg x="0" y="0" width="44" height="44" viewBox="0 0 100 100"><use href="#tma-logo"/></svg></g></g>`}
<ellipse data-k="bl" cx="96" cy="172" rx="12" ry="6" fill="#f472b6" opacity=".25"/><ellipse data-k="br" cx="204" cy="172" rx="12" ry="6" fill="#f472b6" opacity=".25"/>
<path data-k="wl" d="${BROWS.neutral[0]}" stroke="#38bdf8" stroke-width="4.5" stroke-linecap="round" fill="none"/><path data-k="wr" d="${BROWS.neutral[1]}" stroke="#38bdf8" stroke-width="4.5" stroke-linecap="round" fill="none"/>
<g data-k="ol"><ellipse cx="112" cy="144" rx="15" ry="18" fill="url(#${u}n)" filter="url(#${u}g)"/><circle data-k="pl" cx="115" cy="139" r="5.5" fill="#fff"/><circle cx="107" cy="149" r="2.5" fill="#fff" opacity=".7"/></g>
<g data-k="or"><ellipse cx="188" cy="144" rx="15" ry="18" fill="url(#${u}n)" filter="url(#${u}g)"/><circle data-k="pr" cx="191" cy="139" r="5.5" fill="#fff"/><circle cx="183" cy="149" r="2.5" fill="#fff" opacity=".7"/></g>
<path data-k="cl" d="M 96 146 Q 112 154 128 146" stroke="#38bdf8" stroke-width="5" stroke-linecap="round" fill="none" opacity="0"/><path data-k="cr" d="M 172 146 Q 188 154 204 146" stroke="#38bdf8" stroke-width="5" stroke-linecap="round" fill="none" opacity="0"/>
<path data-k="hl" d="M 96 148 Q 112 130 128 148" stroke="#38bdf8" stroke-width="5.5" stroke-linecap="round" fill="none" opacity="0"/><path data-k="hr" d="M 172 148 Q 188 130 204 148" stroke="#38bdf8" stroke-width="5.5" stroke-linecap="round" fill="none" opacity="0"/>
<path data-k="m" d="${MOUTH.neutral}" stroke="#38bdf8" stroke-width="5.5" stroke-linecap="round" fill="none" filter="url(#${u}g)"/>
<g data-k="dots" opacity="0"><circle cx="222" cy="91" r="4" fill="#a5b4fc"/><circle cx="235" cy="78" r="6" fill="#a5b4fc"/><circle cx="252" cy="62" r="9" fill="#a5b4fc"/></g>
</svg>`;
    const e = {}; host.querySelectorAll('[data-k]').forEach((n) => { e[n.dataset.k] = n; });
    const op = (n, v) => n.setAttribute('opacity', v);
    const f = { host, mood: 'neutral', timer: null,
      eyes(closedL, closedR) {                                   // mắt mở / cười cong / nhắm
        const happy = this.mood === 'happy';
        op(e.ol, closedL || happy ? 0 : 1); op(e.or, closedR || happy ? 0 : 1);
        op(e.hl, !closedL && happy ? 1 : 0); op(e.hr, !closedR && happy ? 1 : 0);
        op(e.cl, closedL ? 1 : 0); op(e.cr, closedR ? 1 : 0);
      },
      mouth() { e.m.setAttribute('d', MOUTH[this.mood] || MOUTH.neutral); e.m.setAttribute('fill', this.mood === 'happy' ? '#38bdf8' : 'none'); },
      set(m) {
        this.mood = m; host.dataset.mood = m; this.eyes(false, false);
        e.wl.setAttribute('d', (BROWS[m] || BROWS.neutral)[0]); e.wr.setAttribute('d', (BROWS[m] || BROWS.neutral)[1]);
        const b = m === 'happy' ? .55 : .25; op(e.bl, b); op(e.br, b); op(e.dots, m === 'thinking' ? 1 : 0);
        host.classList.toggle('act', m === 'thinking' || m === 'listening');
        if (!this.timer) this.mouth();
      },
      blink(wink) { this.eyes(true, !wink); setTimeout(() => this.eyes(false, false), wink ? 420 : 130); },
      look() {
        if (REDUCED) return;
        const th = this.mood === 'thinking', dx = th ? 4 : (Math.random() - .5) * 6, dy = th ? -5 : (Math.random() - .5) * 4;
        e.pl.setAttribute('cx', 115 + dx); e.pl.setAttribute('cy', 139 + dy); e.pr.setAttribute('cx', 191 + dx); e.pr.setAttribute('cy', 139 + dy);
      },
      talk(ms) {                                                   // mấp máy môi trong ms mili-giây
        clearInterval(this.timer); host.classList.add('act');
        this.timer = setInterval(() => { const k = Math.floor(Math.random() * MOUTH.talk.length); e.m.setAttribute('d', MOUTH.talk[k]); e.m.setAttribute('fill', k === 3 ? 'none' : 'rgba(56,189,248,.35)'); }, 115);
        setTimeout(() => { clearInterval(this.timer); this.timer = null; host.classList.toggle('act', this.mood === 'thinking' || this.mood === 'listening'); this.mouth(); }, ms);
      } };
    faces.push(f); f.set('neutral');
    return f;
  }
  const visible = (f) => f.host.offsetParent !== null && !document.hidden;
  (function idle() {                                               // nháy mắt ngẫu nhiên 2,5–6 giây, thỉnh thoảng nháy đôi
    setTimeout(() => { faces.forEach((f) => { if (visible(f)) { f.blink(false); if (Math.random() < .2) setTimeout(() => f.blink(false), 260); } }); idle(); }, 2500 + Math.random() * 3500);
  })();
  setInterval(() => faces.forEach((f) => { if (visible(f)) f.look(); }), 2200);
  const setMood = (m) => faces.forEach((f) => f.set(m));
  const talkAll = (ms) => faces.forEach((f) => f.talk(ms));
  let calmTimer = null;
  const calmLater = (ms) => { clearTimeout(calmTimer); calmTimer = setTimeout(() => { if (!busy) setMood('neutral'); }, ms); };


  const faceFab = makeFace($('tma-ffacehost'), false);
  const faceHead = makeFace($('tma-hface'), false);
  $('tma-hface').classList.add('float');
  $('tma-hface').title = '';
  $('tma-hface').onclick = () => faceHead.blink(true);              // chạm vào mặt: nháy một mắt

  const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
  // a small, safe subset of markdown: **bold**, `code`, numbered and bullet lists, paragraphs
  function md(text) {
    const inline = (s) => esc(s).replace(/\*\*([^*]+)\*\*/g, '<b>$1</b>').replace(/`([^`]+)`/g, '<code>$1</code>');
    const out = []; let list = null;
    const close = () => { if (list) { out.push('</' + list + '>'); list = null; } };
    for (const raw of text.split('\n')) {
      const line = raw.trimEnd();
      let m;
      if ((m = line.match(/^\s*(\d+)[.)]\s+(.*)/))) { if (list !== 'ol') { close(); out.push('<ol>'); list = 'ol'; } out.push('<li>' + inline(m[2]) + '</li>'); }
      else if ((m = line.match(/^\s*[-*•]\s+(.*)/))) { if (list !== 'ul') { close(); out.push('<ul>'); list = 'ul'; } out.push('<li>' + inline(m[1]) + '</li>'); }
      else if (!line.trim()) close();
      else { close(); out.push('<p>' + inline(line) + '</p>'); }
    }
    close();
    return out.join('');
  }

  function add(role, html, extra) {
    const d = document.createElement('div');
    d.className = 'tma-m ' + role;
    d.innerHTML = html + (extra || '');
    msgs.appendChild(d);
    msgs.scrollTop = msgs.scrollHeight;
    return d;
  }
  function render() {
    msgs.innerHTML = '';
    add('bot', '<p>' + esc(L().hello) + '</p>');
    chat.forEach((m, i) => {
      if (m.role === 'user') add('me', '<p>' + esc(m.text) + '</p>');
      else { const d = add(m.err ? 'err' : 'bot', md(m.text), (m.sources && m.sources.length) || m.live ? `<div class="tma-src">${L().source}: ${(m.sources || []).map((s) => esc(s.title)).join(' · ')}${m.live ? ' · ' + L().live : ''}</div>` : ''); if (!m.err) feedbackRow(d, m, i); }
    });
    chips();
  }
  // Thích / Không thích: gửi về hàng chờ của kỹ sư quản trị (không tự đổi kho kiến thức)
  function feedbackRow(div, m, i) {
    const c = L(), row = document.createElement('div'); row.className = 'tma-fb';
    div.appendChild(row);
    const prevQ = () => { for (let k = i - 1; k >= 0; k--) if (chat[k].role === 'user') return chat[k].text; return ''; };
    const post = async (rating, correction) => {
      const r = await fetch(URL_BASE + '/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ rating, question: prevQ().slice(0, 600), answer: m.text.slice(0, 3000), correction: (correction || '').slice(0, 800), page, lang }) });
      if (!r.ok) throw new Error('HTTP ' + r.status);
    };
    const done = (txt) => { row.innerHTML = `<span class="note">${esc(txt)}</span>`; };
    if (m.fb) { done(c.fbThanks); return; }
    row.innerHTML = `<button type="button" class="up" title="${esc(c.fbUp)}">👍</button><button type="button" class="dn" title="${esc(c.fbDown)}">👎</button>`;
    const finish = (rating) => { m.fb = rating; save(); done(c.fbThanks); };
    row.querySelector('.up').onclick = async () => { try { await post('up'); finish('up'); } catch (e) { done(c.fbFail); } };
    row.querySelector('.dn').onclick = () => {
      row.innerHTML = `<div class="note" style="width:100%">${esc(c.fbAsk)}</div><textarea maxlength="800"></textarea><button type="button" class="ok">${esc(c.fbSend)}</button><button type="button" class="skip">${esc(c.fbSkip)}</button>`;
      const ta = row.querySelector('textarea'); ta.focus();
      const go = async (withText) => { try { await post('down', withText ? ta.value : ''); finish('down'); } catch (e) { done(c.fbFail); } };
      row.querySelector('.ok').onclick = () => go(true);
      row.querySelector('.skip').onclick = () => go(false);
    };
  }
  function chips() {
    const list = (SUGGEST[lang][page] || SUGGEST[lang].def);
    $('tma-chips').innerHTML = chat.length ? '' : list.map((s) => `<button type="button">${esc(s)}</button>`).join('');
  }
  function texts() {
    $('tma-title').textContent = L().title; input.placeholder = L().ph;
    $('tma-fab').title = $('tma-fab').ariaLabel = L().open; $('tma-close').title = L().close; $('tma-clear').title = L().clear; send.title = L().send;
  }

  /* ── Mức 3: thao tác điều khiển — AI chỉ ĐỀ XUẤT, người dùng bấm Xác nhận thì mới gửi ──────────────────
     Lệnh gửi đi được dựng lại ở đây từ các trường đã kiểm tra (xe, node), không dùng chữ nào của AI. */
  const OPERATOR = 'Trợ lý ảo';
  const ACT = {
    go_to:      { danger: false, vi: (p) => `Cho ${p.agv_id} đi tới node ${p.dest_node} rồi dừng`, en: (p) => `Send ${p.agv_id} to node ${p.dest_node} and stop`,
                  run: (p) => postJson('/api/execute/dispatch', { agv_id: p.agv_id, command: 'go_to', dest_node: p.dest_node, session_label: 'Lệnh từ trợ lý ảo', mission: 'point', operator_name: OPERATOR }) },
    go_charge:  { danger: false, vi: (p) => `Cho ${p.agv_id} về trạm sạc`, en: (p) => `Send ${p.agv_id} to the charging station`,
                  run: (p) => postJson('/api/execute/dispatch', { agv_id: p.agv_id, command: 'go_charge', session_label: 'Lệnh từ trợ lý ảo', operator_name: OPERATOR }) },
    stop:       { danger: true, vi: (p) => `DỪNG KHẨN CẤP ${p.agv_id}`, en: (p) => `EMERGENCY STOP ${p.agv_id}`,
                  run: (p) => postJson('/api/execute/dispatch', { agv_id: p.agv_id, command: 'stop', dest_node: null, operator_name: OPERATOR }) },
    cancel_all: { danger: true, vi: (p) => `Hủy lệnh đang chạy và toàn bộ hàng chờ của ${p.agv_id}`, en: (p) => `Cancel the running command and the whole queue of ${p.agv_id}`,
                  run: (p) => postJson('/api/execute/cancel-all/' + encodeURIComponent(p.agv_id) + '?by=' + encodeURIComponent(OPERATOR), null, 'DELETE') },
  };
  async function postJson(path, body, method) {
    const ctl = new AbortController(); const timer = setTimeout(() => ctl.abort(), 10000);
    try {
      const r = await fetch(FACTORY_API + path, { method: method || 'POST', signal: ctl.signal, headers: { 'Content-Type': 'application/json' }, body: body ? JSON.stringify(body) : undefined });
      let d = {}; try { d = await r.json(); } catch (e) {}
      if (!r.ok) throw new Error(typeof d.detail === 'string' ? d.detail : 'HTTP ' + r.status);
      return d;
    } finally { clearTimeout(timer); }
  }
  // Gửi xe phục vụ Tổ N: làm đúng như nút gửi ở Bản đồ theo dõi (xe rơ-moóc/đầu kéo → chu trình đủ của Tổ; xe khác → tới node của Tổ rồi dừng)
  async function teamPlan(p, agv) {
    const d = await getJson('/api/execute/team-nodes?map_id=' + encodeURIComponent(agv.map_id || ''));
    const t = (d.teams || []).find((x) => Number(x.team) === Number(p.team));
    if (!t) return null;
    const node = String(t.node_id), loaded = p.loaded === true;
    // Đúng như nút "Gửi lệnh" chọn Tổ ở app: HAI lệnh cùng một lượt (go_to tới Tổ + go_charge, mission=delivery); server tự lập đủ quy trình theo loại xe
    return { danger: false,
      vi: loaded ? `Gọi ${p.agv_id} lên Tổ ${p.team} (xe ĐÃ CÓ HÀNG): xe đi thẳng tới Tổ ${p.team} giao hàng rồi về trạm sạc, không ghé điểm lấy hàng`
                 : `Gọi ${p.agv_id} lên Tổ ${p.team}: chạy đủ quy trình giao hàng (lấy hàng, đem tới Tổ ${p.team}, rồi về trạm sạc). Có bước cần bạn xác nhận lấy/giao hàng`,
      en: loaded ? `Send ${p.agv_id} to Team ${p.team} (vehicle ALREADY LOADED): it goes straight to Team ${p.team}, delivers, then returns to charge, without visiting the pickup point`
                 : `Send ${p.agv_id} to Team ${p.team}: the full delivery cycle (pick up, take to Team ${p.team}, then return to charge). Some steps need your pickup/delivery confirmation`,
      run: async () => {
        const sid = (crypto.randomUUID ? crypto.randomUUID() : Date.now().toString(36) + Math.random().toString(36).slice(2));
        const label = 'Lệnh từ trợ lý ảo → Tổ ' + p.team;
        const r = await postJson('/api/execute/dispatch', { agv_id: p.agv_id, command: 'go_to', dest_node: node, session_id: sid, session_label: label, loaded, mission: 'delivery', operator_name: OPERATOR });
        try { await postJson('/api/execute/dispatch', { agv_id: p.agv_id, command: 'go_charge', session_id: sid, session_label: label, loaded, mission: 'delivery', operator_name: OPERATOR }); }
        catch (e) { r.chargeFailed = e && e.message ? e.message : 'lỗi'; }
        return r;
      } };
  }
  const CARD = {
    vi: { title: 'Cần bạn xác nhận', ok: 'Xác nhận', no: 'Bỏ qua', sending: 'Đang gửi…', cancelled: 'Đã bỏ qua, chưa gửi gì.', expired: 'Đề xuất đã hết hạn, hãy hỏi lại.',
          nov: (id) => `Không thấy xe "${id}" trong hệ thống nên không đề xuất được.`, notean: (n) => `Không tìm thấy Tổ ${n} trên bản đồ của xe này nên không đề xuất được.`, off: 'Xe đang OFFLINE: lệnh sẽ nằm trong hàng đợi tới khi xe online lại (riêng dừng khẩn có thể không tới được xe).',
          busy: (n, c) => `Xe đang bận (${c ? 'đang chạy 1 lệnh, ' : ''}${n} lệnh chờ).`, now: (a) => `Hiện tại: ${a}.`,
          done: { dispatched: 'Đã gửi lệnh, xe bắt đầu chạy.', queued: 'Đã đưa vào hàng đợi của xe.' }, doneGeneric: 'Đã gửi.', fail: 'Không gửi được: ', chargeFail: 'Đã gửi lệnh tới Tổ nhưng CHƯA gửi được lệnh về sạc, hãy kiểm tra xe: ' },
    en: { title: 'Needs your confirmation', ok: 'Confirm', no: 'Dismiss', sending: 'Sending…', cancelled: 'Dismissed, nothing was sent.', expired: 'This proposal expired, ask again.',
          nov: (id) => `Vehicle "${id}" was not found, so nothing can be proposed.`, notean: (n) => `Team ${n} was not found on this vehicle's map, so nothing can be proposed.`, off: 'The vehicle is OFFLINE: the command waits in its queue until it is back online (an emergency stop may not reach it).',
          busy: (n, c) => `The vehicle is busy (${c ? 'running 1 command, ' : ''}${n} queued).`, now: (a) => `Currently: ${a}.`,
          done: { dispatched: 'Command sent, the vehicle is moving.', queued: 'Added to the vehicle queue.' }, doneGeneric: 'Sent.', fail: 'Could not send: ', chargeFail: 'Sent the command to the team but the return-to-charge command FAILED, please check the vehicle: ' },
  };
  // ── Dẫn người dùng tới đúng trang / ô cấu hình: CHỈ chỉ chỗ (cuộn tới ô và làm nổi bật), không đổi giá trị, không chọn hộ node ──
  // Dữ liệu đích nằm ở Web_UI/glass_app/guide_targets.json (assistant.py đọc cùng file); khối dưới do assistant/sync_guide.py tạo.
  // GUIDE:BEGIN (tạo bởi assistant/sync_guide.py từ guide_targets.json — đừng sửa tay)
  const GUIDE_NEEDS = {"slam_bg": {"vi": "Nút này chỉ hiện khi bản đồ đang mở có ảnh nền SLAM (hãy mở một bản đồ SLAM trước).", "en": "This button only shows when the open map has a SLAM background image (open a SLAM map first)."}, "rfid": {"vi": "Ô này chỉ hiện khi \"Tương thích AGV\" của node là RFID hoặc BOTH.", "en": "This field only shows when the node's \"AGV compatibility\" is RFID or BOTH."}, "station": {"vi": "Ô này chỉ hiện khi Loại vị trí của node là trạm sạc hoặc điểm chờ.", "en": "This field only shows when the node's type is a charger or a wait point."}, "team": {"vi": "Ô này chỉ hiện với node điểm thả hàng (Dropoff) hoặc node có Tổ cấp hàng.", "en": "This field only shows for Dropoff nodes or nodes that supply a team."}, "door": {"vi": "Ô này chỉ hiện khi Loại vị trí của node là Door (cửa tự động).", "en": "This field only shows when the node's type is Door."}, "elev": {"vi": "Ô này chỉ hiện khi Loại vị trí của node là Elevator (thang máy).", "en": "This field only shows when the node's type is Elevator."}, "agv_panel": {"vi": "Hãy bấm vào một xe trong danh sách để mở bảng điều khiển của xe, rồi bấm lại nút này.", "en": "Click a vehicle in the list to open its panel, then press this button again."}, "tow": {"vi": "Ô này chỉ hiện với xe loại kéo (tow) hoặc rơ-moóc (trailer). Hãy mở một xe loại đó.", "en": "This field only shows for tow or trailer vehicles. Open a vehicle of that type."}, "elev_pick": {"vi": "Hãy bấm chọn một thang trong danh mục bên trái, rồi bấm lại nút này.", "en": "Click an elevator in the list on the left, then press this button again."}};
  const GUIDE = {
    "map.node.lidar": {"page": "map", "kind": "node", "el": "pn-lidar-off", "vi": "ô \"LIDAR vật cản\" của node", "en": "the node's \"LIDAR\" field", "bulk": "bulk-n-lidarOff", "need": "rfid"},
    "map.node.arrival_action": {"page": "map", "kind": "node", "el": "pn-arrival-action", "vi": "ô \"Hành động khi đến nơi\" của node (WAIT_SYS / WAIT_USER / WAIT_CHARGE)", "en": "the node's \"Arrival action\" field", "bulk": "bulk-n-arrivalAction"},
    "map.node.approach": {"page": "map", "kind": "node", "el": "pn-approach-dir", "vi": "ô \"Hướng tiếp cận\" của node (tiến vào / lùi vào)", "en": "the node's \"Approach direction\" field", "bulk": "bulk-n-approachDir"},
    "map.node.type": {"page": "map", "kind": "node", "el": "pn-type", "vi": "ô \"Loại vị trí\" của node (trạm sạc, điểm chờ, cửa, thang máy...)", "en": "the node's \"Location type\" field", "bulk": "bulk-n-type"},
    "map.node.agv_compat": {"page": "map", "kind": "node", "el": "pn-agvcompat", "vi": "ô \"Tương thích AGV\" của node", "en": "the node's \"AGV compatibility\" field", "bulk": "bulk-n-agvCompat"},
    "map.node.turn": {"page": "map", "kind": "node", "el": "pn-fwd-turn", "vi": "ô \"Rẽ chiều tiến\" của node (hướng rẽ tại thẻ)", "en": "the node's forward-turn field", "bulk": "bulk-n-fwdTurn", "need": "rfid"},
    "map.node.turn_bwd": {"page": "map", "kind": "node", "el": "pn-bwd-turn", "vi": "ô \"Rẽ chiều lùi\" của node", "en": "the node's backward-turn field", "bulk": "bulk-n-bwdTurn", "need": "rfid"},
    "map.node.allow_turn": {"page": "map", "kind": "node", "el": "pn-turn-allowed", "vi": "ô \"Cho phép quay\" của node", "en": "the node's \"Allow turning\" field", "bulk": "bulk-n-turnAllowed", "need": "rfid"},
    "map.node.junction_turn": {"page": "map", "kind": "node", "el": "pn-tm-from", "vi": "bảng \"Junction Turn Map\" (rẽ gì tại ngã ba theo node trước/sau)", "en": "the \"Junction Turn Map\" table", "need": "rfid"},
    "map.node.bwd_route": {"page": "map", "kind": "node", "el": "pn-bwd-route", "vi": "ô \"Lùi theo lệnh\" của node", "en": "the node's \"Reverse by command\" field", "bulk": "bulk-n-bwdRoute"},
    "map.node.default_action": {"page": "map", "kind": "node", "el": "pn-action", "vi": "ô \"Hành động mặc định\" của node (PICKUP / DROP)", "en": "the node's \"Default action\" field", "bulk": "bulk-n-action"},
    "map.node.name": {"page": "map", "kind": "node", "el": "pn-name", "vi": "ô \"Tên / Nhãn\" của node", "en": "the node's name field"},
    "map.node.id": {"page": "map", "kind": "node", "el": "pn-id", "vi": "ô \"ID Node (số thẻ RFID)\"", "en": "the node ID (RFID tag) field"},
    "map.node.station_priority": {"page": "map", "kind": "node", "el": "pn-station-priority", "vi": "ô \"Mức ưu tiên\" của trạm sạc / điểm chờ", "en": "the station \"Priority\" field", "need": "station"},
    "map.node.station_agv_type": {"page": "map", "kind": "node", "el": "pn-station-agv-type", "vi": "ô \"Trạm sạc dành riêng cho loại AGV\"", "en": "the \"Charger reserved for AGV type\" field", "bulk": "bulk-n-stationAgvType", "need": "station"},
    "map.node.exit_reverse": {"page": "map", "kind": "node", "el": "pn-exit-reverse-sec", "vi": "ô \"Thời gian lùi\" khi rơ-moóc rời trạm (lùi mù + quay đầu)", "en": "the trailer exit reverse time field", "need": "station"},
    "map.node.supply_group": {"page": "map", "kind": "node", "el": "pn-supply-group-input", "vi": "ô \"Tổ được cấp hàng\" của node lấy hàng", "en": "the \"Teams supplied\" field"},
    "map.node.team": {"page": "map", "kind": "node", "el": "pn-team", "vi": "ô \"Tổ\" của node giao hàng", "en": "the node's \"Team\" field", "need": "team"},
    "map.node.trailer_role": {"page": "map", "kind": "node", "el": "pn-trailer-role", "vi": "ô \"Vai trò cho AGV Trailer/Tow\" (thả hàng rỗng / lấy hàng đầy)", "en": "the \"Role for Trailer/Tow\" field", "bulk": "bulk-n-trailerRole", "need": "team"},
    "map.node.team_agv_type": {"page": "map", "kind": "node", "el": "pn-team-agv-type", "vi": "ô \"Node dành riêng cho loại AGV\"", "en": "the \"Node reserved for AGV type\" field", "need": "team"},
    "map.node.allowed_types": {"page": "map", "kind": "node", "el": "pn-allow-carry", "vi": "mục \"Loại xe được phép vào node này\" (vùng cấm theo loại xe)", "en": "the \"AGV types allowed on this node\" section", "bulk": "bulk-n-allowedAgvTypes"},
    "map.node.waiting_node": {"page": "map", "kind": "node", "el": "pn-waiting-node", "vi": "ô tích \"Node chờ\" (giải bí khi nhiều xe khóa chéo)", "en": "the \"Waiting node\" checkbox", "bulk": "bulk-n-waitingNode"},
    "map.node.staging": {"page": "map", "kind": "node", "el": "pn-trailer-staging", "vi": "ô tích \"Điểm thả hàng đầy cố định (Staging)\"", "en": "the \"Fixed full-load drop (Staging)\" checkbox", "bulk": "bulk-n-trailerStaging"},
    "map.node.empty_staging": {"page": "map", "kind": "node", "el": "pn-trailer-empty-staging", "vi": "ô tích \"Điểm lấy hàng rỗng cố định\"", "en": "the \"Fixed empty pickup\" checkbox", "bulk": "bulk-n-trailerEmptyStaging"},
    "map.node.door_id": {"page": "map", "kind": "node", "el": "pn-door-id", "vi": "ô \"Số thứ tự cửa tự động\" của node loại Door", "en": "the automatic door number field", "need": "door"},
    "map.node.elevator": {"page": "map", "kind": "node", "el": "pn-elev-id", "vi": "ô chọn \"Thang máy\" của node loại Elevator", "en": "the node's \"Elevator\" field", "need": "elev"},
    "map.node.cabin_tag": {"page": "map", "kind": "node", "el": "pn-cabin-tag", "vi": "ô \"Cabin dùng chung — số thẻ RFID\"", "en": "the \"Shared cabin RFID tag\" field", "need": "elev"},
    "map.node.cabin_door": {"page": "map", "kind": "node", "el": "pn-cabin-door", "vi": "ô \"Cạnh có cửa của cabin ở tầng này\"", "en": "the \"Cabin door side on this floor\" field", "need": "elev"},
    "map.node.elev_role": {"page": "map", "kind": "node", "el": "pn-elev-role", "vi": "ô \"Vai trò quanh thang\" (điểm chờ, mở cửa, bật/tắt lidar)", "en": "the \"Role around the elevator\" field", "need": "elev"},
    "map.edge.lidar": {"page": "map", "kind": "edge", "el": "pe-lidar-off", "vi": "ô \"LIDAR vật cản\" của đường", "en": "the edge's \"LIDAR\" field", "bulk": "bulk-e-lidarOff"},
    "map.node.speed": {"page": "map", "kind": "node", "el": "pn-speed", "vi": "ô \"Tốc độ tối đa\" của node", "en": "the node's max speed field", "bulk": "bulk-n-speed"},
    "map.edge.speed": {"page": "map", "kind": "edge", "el": "pe-speed", "vi": "ô \"Tốc độ chiều đi\" của đường", "en": "the edge's forward speed field", "bulk": "bulk-e-speed"},
    "map.edge.speed_bwd": {"page": "map", "kind": "edge", "el": "pe-speed-bwd", "vi": "ô \"Tốc độ chiều về\" của đường", "en": "the edge's return speed field", "bulk": "bulk-e-speedBwd"},
    "map.edge.direction": {"page": "map", "kind": "edge", "el": "pe-dir", "vi": "ô \"Hướng di chuyển\" của đường (một chiều / hai chiều)", "en": "the edge's direction field", "bulk": "bulk-e-direction"},
    "map.edge.width": {"page": "map", "kind": "edge", "el": "pe-width", "vi": "ô \"Chiều rộng đường\"", "en": "the edge's width field", "bulk": "bulk-e-width"},
    "map.edge.distance": {"page": "map", "kind": "edge", "el": "pe-distance", "vi": "ô \"Khoảng cách thật (m)\" của đường", "en": "the edge's real distance field", "bulk": "bulk-e-distanceOverride"},
    "map.edge.type_direction": {"page": "map", "kind": "edge", "el": "pe-td-carry", "vi": "ô \"Hướng đi riêng theo loại xe\" của đường", "en": "the edge's \"Direction per vehicle type\" field", "bulk": "bulk-e-td_carry"},
    "map.save": {"page": "map", "kind": "", "el": "btn-save", "vi": "nút \"Lưu\" bản đồ", "en": "the map \"Save\" button"},
    "map.select_map": {"page": "map", "kind": "", "el": "map-select", "vi": "ô chọn bản đồ (tải bản đồ đã lưu)", "en": "the map picker"},
    "map.copy_map": {"page": "map", "kind": "", "el": "btn-copy-map", "vi": "nút \"Sao chép\" bản đồ (tạo bản đồ mới y hệt để tập)", "en": "the map \"Copy\" button (makes an identical new map for practice)"},
    "map.move_lock": {"page": "map", "kind": "", "el": "tool-move", "need": "slam_bg", "vi": "nút \"Khóa vị trí\" (mở khóa để di chuyển node/cạnh trên bản đồ SLAM, cần mật khẩu)", "en": "the \"Lock position\" button (unlock to move nodes/edges on a SLAM map, needs the password)"},
    "map.slam_bg_menu": {"page": "map", "kind": "", "el": "btn-slam-toggle", "need": "slam_bg", "vi": "nút \"Ảnh nền\" (hiện/ẩn ảnh nền, độ mờ, cỡ node)", "en": "the \"Background\" button (show/hide the background, opacity, node size)"},
    "map.new_map": {"page": "map", "kind": "", "el": "btn-new", "vi": "nút tạo bản đồ mới", "en": "the \"New map\" button"},
    "map.floors": {"page": "map", "kind": "", "el": "floor-btn", "vi": "nút chọn / thêm / sửa tầng", "en": "the floor picker (add or edit floors)"},
    "agv.add": {"page": "agv", "kind": "", "el": "btn-add-agv", "vi": "nút thêm xe mới", "en": "the \"Add vehicle\" button"},
    "agv.manual": {"page": "agv", "kind": "", "el": "manual-toggle-btn", "vi": "nút \"BẬT điều khiển thủ công\"", "en": "the \"Enable manual control\" button", "need": "agv_panel", "pre": [{"call": "switchTab", "arg": "manual"}]},
    "agv.manual_speed": {"page": "agv", "kind": "", "el": "manual-speed", "vi": "thanh tốc độ khi lái thủ công", "en": "the manual driving speed slider", "need": "agv_panel", "pre": [{"call": "switchTab", "arg": "manual"}]},
    "agv.manual_lidar": {"page": "agv", "kind": "", "el": "lidar-mode-auto", "vi": "nút chọn lidar khi lái thủ công", "en": "the manual driving lidar mode buttons", "need": "agv_panel", "pre": [{"call": "switchTab", "arg": "manual"}]},
    "agv.test_drive": {"page": "agv", "kind": "", "el": "test-drive-node", "vi": "ô \"Chạy thử đến node\"", "en": "the \"Test drive to node\" field", "need": "agv_panel", "pre": [{"call": "switchTab", "arg": "manual"}]},
    "agv.hook": {"page": "agv", "kind": "", "el": "hook-section", "vi": "mục \"Móc hàng\" (nâng / hạ móc)", "en": "the \"Hook\" section (raise / lower)", "need": "agv_panel", "pre": [{"call": "switchTab", "arg": "manual"}]},
    "agv.map": {"page": "agv", "kind": "", "el": "cfg-map-select", "vi": "ô chọn \"Bản đồ hoạt động\" của xe", "en": "the vehicle's \"Active map\" field", "need": "agv_panel", "pre": [{"call": "switchTab", "arg": "config"}]},
    "agv.cannot_reverse": {"page": "agv", "kind": "", "el": "cfg-cannot-reverse", "vi": "ô tích \"Xe chỉ đi 1 chiều tiến\" (khả năng lùi)", "en": "the \"Forward-only vehicle\" checkbox", "need": "agv_panel", "pre": [{"call": "switchTab", "arg": "config"}]},
    "agv.op_mode": {"page": "agv", "kind": "", "el": "cfg-op-mode", "vi": "ô \"Chế độ vận hành (xe kéo)\"", "en": "the tow \"Operating mode\" field", "need": "tow", "pre": [{"call": "switchTab", "arg": "config"}]},
    "agv.return_mode": {"page": "agv", "kind": "", "el": "cfg-return-mode", "vi": "ô chọn việc xe làm sau khi người dùng xác nhận (về sạc / thả tại Staging)", "en": "the \"After confirmation\" field", "need": "tow", "pre": [{"call": "switchTab", "arg": "config"}]},
    "agv.identity": {"page": "agv", "kind": "", "el": "identity-agv-id", "vi": "ô \"Tên AGV\" và \"Tên nhà máy\" (danh tính MQTT)", "en": "the AGV name and factory fields (MQTT identity)", "need": "agv_panel", "pre": [{"call": "switchTab", "arg": "config"}]},
    "agv.position": {"page": "agv", "kind": "", "el": "pos-section", "vi": "mục \"Gán vị trí hiện tại\" của xe", "en": "the \"Set current position\" section", "need": "agv_panel", "pre": [{"call": "switchTab", "arg": "config"}]},
    "agv.wifi": {"page": "agv", "kind": "", "el": "wifi-section", "vi": "mục \"Cấu hình WiFi / MQTT\" của xe", "en": "the vehicle \"WiFi / MQTT setup\" section", "need": "agv_panel", "pre": [{"call": "switchTab", "arg": "config"}]},
    "agv.queue": {"page": "agv", "kind": "", "el": "tab-queue", "vi": "thẻ \"Lệnh hiện tại & hàng chờ\" của xe", "en": "the vehicle's \"Current command & queue\" tab", "need": "agv_panel", "pre": [{"call": "switchTab", "arg": "queue"}]},
    "elevator.declare": {"page": "elevator", "kind": "", "el": "form-toggle", "vi": "nút \"Khai báo thang máy\"", "en": "the \"Declare elevator\" button"},
    "elevator.door": {"page": "elevator", "kind": "", "el": "gate-num", "vi": "ô nhập số cửa và nút MỞ / ĐÓNG cửa tự động", "en": "the automatic door number field with the OPEN / CLOSE buttons"},
    "elevator.go_floor": {"page": "elevator", "kind": "", "el": "b-go", "vi": "nút \"Đưa thang tới một tầng\"", "en": "the \"Send the elevator to a floor\" button", "need": "elev_pick"},
    "elevator.hold_door": {"page": "elevator", "kind": "", "el": "hold-min", "vi": "ô \"Giữ cửa mở\" (thời gian tối đa)", "en": "the \"Hold door open\" field", "need": "elev_pick"},
    "elevator.ride_test": {"page": "elevator", "kind": "", "el": "adv-ride", "vi": "mục \"Nâng cao: chạy thử trọn 1 chuyến xe đi thang\"", "en": "the \"Advanced: test a full ride\" section", "need": "elev_pick"},
    "elevator.hall_call": {"page": "elevator", "kind": "", "el": "hall-ttl", "vi": "ô \"Giữ nút gọi\" của bộ gọi ngoài sảnh", "en": "the hall call button hold field", "need": "elev_pick"},
    "monitor.workflow": {"page": "monitor", "kind": "", "el": "wf-select", "vi": "ô chọn quy trình vận hành", "en": "the workflow picker"},
    "monitor.test_run": {"page": "monitor", "kind": "", "el": "sim-type", "vi": "thẻ \"Chạy thử nghiệm\" (Loop / Ping-pong)", "en": "the \"Test run\" tab (Loop / Ping-pong)", "pre": [{"click": "tab-btn-sim"}]},
    "monitor.schedule": {"page": "monitor", "kind": "", "el": "sched-label", "vi": "thẻ \"Lập lịch\" (tạo lịch chạy tự động)", "en": "the \"Schedule\" tab (automatic runs)", "pre": [{"click": "tab-btn-sched"}]},
    "monitor.sched_priority": {"page": "monitor", "kind": "", "el": "sched-priority", "vi": "ô \"Mức ưu tiên\" của lịch", "en": "the schedule \"Priority\" field", "pre": [{"click": "tab-btn-sched"}]},
    "monitor.multi_team": {"page": "monitor", "kind": "", "el": "multi-agv-select", "vi": "thẻ \"Đa tổ\" (cấp hàng nhiều tổ)", "en": "the \"Multi-team\" tab", "pre": [{"click": "tab-btn-multi"}]},
    "taskcreate.params": {"page": "taskcreate", "kind": "", "el": "cfg-wait-sec", "vi": "ô thông số bước (thời gian chờ, tốc độ, ghi chú, ưu tiên)", "en": "the step parameters (wait time, speed, notes, priority)"},
    "taskcreate.speed": {"page": "taskcreate", "kind": "", "el": "cfg-speed", "vi": "ô \"Tốc độ tối đa\" của bước", "en": "the step max speed field"},
    "taskcreate.name": {"page": "taskcreate", "kind": "", "el": "task-name", "vi": "ô tên quy trình", "en": "the workflow name field"},
    "tasklist.search": {"page": "tasklist", "kind": "", "el": "search-input", "vi": "ô tìm kiếm quy trình", "en": "the workflow search box"},
    "settings.integration": {"page": "settings", "kind": "", "el": "btn-add-conn", "vi": "nút \"Thêm kết nối\" (tích hợp WMS/ERP/MES)", "en": "the \"Add connection\" button (WMS/ERP/MES)", "pre": [{"call": "openSettings", "arg": "integration"}]},
    "settings.broker": {"page": "settings", "kind": "", "el": "bk-switch", "vi": "mục \"Kết nối Broker\"", "en": "the \"Broker connection\" section", "pre": [{"call": "openSettings", "arg": "broker"}]},
    "settings.factory": {"page": "settings", "kind": "", "el": "fac-input", "vi": "ô đặt tên nhà máy", "en": "the factory name field", "pre": [{"call": "openSettings", "arg": "broker"}]},
    "simfleet.map": {"page": "simfleet", "kind": "", "el": "in-map-id", "vi": "ô chọn bản đồ để mô phỏng", "en": "the simulation map field"},
    "simfleet.agv_type": {"page": "simfleet", "kind": "", "el": "in-agv-type", "vi": "ô \"Loại xe mô phỏng\"", "en": "the \"Simulated vehicle type\" field"},
    "simfleet.count": {"page": "simfleet", "kind": "", "el": "in-agv-count", "vi": "ô \"Số xe ảo\"", "en": "the \"Number of virtual vehicles\" field"},
    "simfleet.mode": {"page": "simfleet", "kind": "", "el": "in-mode", "vi": "ô \"Chế độ mô phỏng\"", "en": "the \"Simulation mode\" field"},
    "simfleet.start": {"page": "simfleet", "kind": "", "el": "btn-start", "vi": "nút \"Bắt đầu\" mô phỏng", "en": "the simulation \"Start\" button"},
    "journal.filter": {"page": "journal", "kind": "", "el": "filter-agv", "vi": "bộ lọc xe và trạng thái của lịch sử hoạt động", "en": "the history vehicle and status filters", "pre": [{"call": "showTab", "arg": "history"}]},
    "journal.search": {"page": "journal", "kind": "", "el": "filter-search", "vi": "ô tìm kiếm lịch sử hoạt động", "en": "the history search box", "pre": [{"call": "showTab", "arg": "history"}]},
    "journal.logs": {"page": "journal", "kind": "", "el": "log-search", "vi": "ô tìm kiếm trong Logs", "en": "the Logs search box", "pre": [{"call": "showTab", "arg": "logs"}]},
    "statistics.dates": {"page": "statistics", "kind": "", "el": "date-from", "vi": "ô chọn khoảng ngày thống kê", "en": "the statistics date range", "pre": [{"call": "setPeriod", "arg": "custom"}]},
    "statistics.agv": {"page": "statistics", "kind": "", "el": "filter-agv", "vi": "ô chọn xe để thống kê", "en": "the statistics vehicle filter"},
    "page.map": {"page": "map", "kind": "", "el": "", "vi": "trang Bản đồ → Tạo bản đồ", "en": "the Map editor page"},
    "page.monitor": {"page": "monitor", "kind": "", "el": "", "vi": "trang Thực hiện tác vụ", "en": "the Run tasks page"},
    "page.taskcreate": {"page": "taskcreate", "kind": "", "el": "", "vi": "trang Tạo tác vụ", "en": "the Create task page"},
    "page.tasklist": {"page": "tasklist", "kind": "", "el": "", "vi": "trang Danh sách tác vụ", "en": "the Task list page"},
    "page.agv": {"page": "agv", "kind": "", "el": "", "vi": "trang Quản lý AGV", "en": "the AGV management page"},
    "page.elevator": {"page": "elevator", "kind": "", "el": "", "vi": "trang Thang máy & Cửa", "en": "the Elevators & Doors page"},
    "page.simfleet": {"page": "simfleet", "kind": "", "el": "", "vi": "trang Mô phỏng Fleet", "en": "the Fleet simulation page"},
    "page.journal": {"page": "journal", "kind": "", "el": "", "vi": "trang Nhật ký", "en": "the Journal page"},
    "page.settings": {"page": "settings", "kind": "", "el": "", "vi": "trang Cài đặt", "en": "the Settings page"},
    "page.statistics": {"page": "statistics", "kind": "", "el": "", "vi": "trang Thống kê", "en": "the Statistics page"},
    "page.help": {"page": "help", "kind": "", "el": "", "vi": "trang Trợ giúp", "en": "the Help page"},
    "page.home": {"page": "home", "kind": "", "el": "", "vi": "Trang chủ", "en": "the Home page"},
  };
  // GUIDE:END
  const GUIDE_T = {
    vi: { title: 'Mình chỉ cho bạn nhé', show: 'Chỉ cho tôi', go: 'Đưa tôi tới đó', no: 'Bỏ qua', cancelled: 'Đã bỏ qua.', here: 'Bạn đang ở đúng trang rồi.',
          open: (l) => `Mở ${l}`, find: (l) => `Chỉ ${l}. Chỉ chỉ chỗ, không đổi giá trị nào.`,
          lose: 'Bản đồ đang có thay đổi CHƯA LƯU: chuyển trang sẽ mất. Hãy lưu bản đồ trước nếu cần.',
          none: (k) => `Chưa chọn ${k === 'edge' ? 'đường' : 'node'} nào. Hãy bấm chọn một ${k === 'edge' ? 'đường' : 'node'} có sẵn trên bản đồ (không cần tạo mới), rồi bấm lại nút này.`,
          wrongEdge: 'Bạn đang chọn đường, còn ô này của node. Hãy bấm chọn một node có sẵn rồi bấm lại.', wrongNode: 'Bạn đang chọn node, còn ô này của đường. Hãy bấm chọn một đường có sẵn rồi bấm lại.',
          hidden: 'Ô này đang ẩn.', hiddenFor: 'Ô này đang ẩn với phần tử bạn chọn.', panel: 'Bảng thuộc tính chưa hiện. Hãy chọn một phần tử trên bản đồ.',
          single: 'Ô này chỉ chỉnh được khi chọn MỘT phần tử. Hãy chọn một phần tử rồi bấm lại.',
          ok: 'Đã chỉ ô đó (viền cam nhấp nháy).', okBulk: 'Đã chỉ ô đó (đang chọn nhiều phần tử: thay đổi ở ô này sẽ áp cho TẤT CẢ phần tử đã chọn).',
          toast: 'TOT: hãy làm theo hướng dẫn rồi bấm nút bên cạnh để mình chỉ ô.' },
    en: { title: 'Let me show you', show: 'Show me', go: 'Take me there', no: 'Dismiss', cancelled: 'Dismissed.', here: 'You are already on the right page.',
          open: (l) => `Open ${l}`, find: (l) => `Point to ${l}. It only points, nothing is changed.`,
          lose: 'The map has UNSAVED changes: changing page will lose them. Save the map first if needed.',
          none: (k) => `No ${k} is selected. Click an existing ${k} on the map (no need to create one), then press the button again.`,
          wrongEdge: 'An edge is selected but this field belongs to nodes. Click an existing node, then press again.', wrongNode: 'A node is selected but this field belongs to edges. Click an existing edge, then press again.',
          hidden: 'This field is hidden.', hiddenFor: 'This field is hidden for the selected element.', panel: 'The properties panel is not showing. Select an element on the map.',
          single: 'This field can only be edited with ONE element selected. Select one element, then press again.',
          ok: 'Pointed to that field (orange pulsing outline).', okBulk: 'Pointed to that field (several elements are selected: changes here apply to ALL of them).',
          toast: 'TOT: follow the hint, then press the button beside this so I can point to the field.' },
  };
  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  const uiCtx = () => { let u = {}; try { u = (window.TMA_UI && window.TMA_UI()) || {}; } catch (e) {} return { page, nodes: u.nodes | 0, edges: u.edges | 0 }; };
  const shown = (el) => !!el && el.getClientRects().length > 0 && getComputedStyle(el).visibility !== 'hidden';
  const hlCss = document.createElement('style');
  hlCss.textContent = '.tma-hl { outline: 3px solid #f59e0b !important; outline-offset: 3px; border-radius: 8px; animation: tma-hl-pulse .9s ease-in-out 7; } @keyframes tma-hl-pulse { 50% { outline-color: rgba(245,158,11,.25); } }'
    + ' #tma-toast { position: fixed; right: 96px; bottom: 28px; z-index: 9001; max-width: 300px; padding: 10px 12px; border-radius: 14px; background: rgba(20,36,72,.95); color: #eef3ff; font: 13px/1.4 Arial, sans-serif; border: 1px solid rgba(245,158,11,.6); box-shadow: 0 8px 24px rgba(0,0,0,.3); }'
    + ' #tma-toast button { margin-top: 8px; margin-right: 6px; padding: 5px 10px; border-radius: 8px; border: 0; cursor: pointer; font-weight: 700; }';
  document.head.appendChild(hlCss);
  // Bước chuẩn bị chỉ ĐỔI CÁCH HIỂN THỊ (chuyển thẻ/tab của chính trang), không gửi lệnh, không đổi dữ liệu
  function guidePre(g) {
    (g.pre || []).forEach((s2) => {
      try {
        if (s2.click) { const b = document.getElementById(s2.click); if (b) b.click(); }
        else if (s2.call && typeof window[s2.call] === 'function') window[s2.call](s2.arg);
      } catch (e) {}
    });
  }
  // Trả {ok, msg}; chỉ đọc giao diện, không đổi giá trị nào
  async function guidePoint(g) {
    const c = GUIDE_T[lang], need = g.need && GUIDE_NEEDS[g.need] ? GUIDE_NEEDS[g.need][lang] : '';
    let multi = false;
    if (g.kind) {
      const u = uiCtx(), n = u.nodes, e = u.edges;
      if (g.kind === 'node' && !n && e) return { ok: false, msg: c.wrongEdge };
      if (g.kind === 'edge' && !e && n) return { ok: false, msg: c.wrongNode };
      if (!n && !e) return { ok: false, msg: c.none(g.kind) };
      multi = n + e > 1;
      if (multi && !g.bulk) return { ok: false, msg: c.single };
      const panelEl = document.getElementById('props-panel');
      if (panelEl && !shown(panelEl)) return { ok: false, msg: c.panel };
    }
    if (g.pre) { guidePre(g); await sleep(250); }
    const el = document.getElementById(multi ? g.bulk : g.el);
    if (!el) return { ok: false, msg: need || c.hidden };
    if (!shown(el)) return { ok: false, msg: g.kind ? c.hiddenFor + (need ? ' ' + need : '') : (need || c.hidden) };
    for (let d = el.closest('details'); d; d = d.parentElement && d.parentElement.closest('details')) d.open = true;   // mở mục thu gọn chứa ô (chỉ hiển thị)
    if (el.tagName === 'DETAILS') el.open = true;
    const box = el.closest('#pn-priority-field, .field') || (el.type === 'checkbox' && el.closest('label')) || el;
    box.scrollIntoView({ block: 'center', behavior: 'smooth' });
    box.classList.remove('tma-hl'); void box.offsetWidth; box.classList.add('tma-hl');
    setTimeout(() => box.classList.remove('tma-hl'), 7000);
    return { ok: true, msg: multi ? c.okBulk : c.ok };
  }
  function guideToast(id, hint) {
    const g = GUIDE[id], c = GUIDE_T[lang]; if (!g) return;
    const old = document.getElementById('tma-toast'); if (old) old.remove();
    const t = document.createElement('div'); t.id = 'tma-toast';
    t.innerHTML = `<div>${esc(hint || c.toast)}</div><button class="a" style="background:#f59e0b;color:#111">${esc(c.show)}</button><button class="b">${esc(c.no)}</button>`;
    document.body.appendChild(t);
    const done = () => t.remove();
    t.querySelector('.b').onclick = done;
    t.querySelector('.a').onclick = async () => { const r = await guidePoint(g); if (r.ok) done(); else t.firstChild.textContent = r.msg; };
    setTimeout(() => { if (t.isConnected) done(); }, 60000);
  }
  async function guideCard(p) {
    const g = GUIDE[p && p.target], c = GUIDE_T[lang]; if (!g) return;
    const same = g.page === page, willOpen = !same, hasField = !!g.el;
    const pg = GUIDE['page.' + g.page] || g, openLabel = hasField ? (lang === 'vi' ? `${pg.vi} (để tìm ${g.vi})` : `${pg.en} (to find ${g.en})`) : g[lang];
    const d = document.createElement('div');
    d.className = 'tma-card';
    const dirty = willOpen && page === 'map' && /^●/.test((document.getElementById('sb-map') || {}).textContent || '');
    d.innerHTML = `<b class="t">${esc(c.title)}</b><div>${esc(willOpen ? c.open(openLabel) : (hasField ? c.find(g[lang]) : c.here))}</div>` +
      (dirty ? `<div class="warn">${esc(c.lose)}</div>` : '') +
      `<div class="row"><button class="no">${esc(c.no)}</button>${same && !hasField ? '' : `<button class="go">${esc(willOpen ? c.go : c.show)}</button>`}</div>`;
    msgs.appendChild(d); msgs.scrollTop = msgs.scrollHeight;
    const go = d.querySelector('.go'), no = d.querySelector('.no');
    const finish = (text) => { if (go) go.disabled = true; no.disabled = true; const r = document.createElement('div'); r.className = 'res'; r.textContent = text; d.appendChild(r); msgs.scrollTop = msgs.scrollHeight; };
    no.onclick = () => finish(c.cancelled);
    if (go) go.onclick = async () => {
      if (willOpen) {
        try { sessionStorage.setItem('tmaGuide', JSON.stringify({ id: p.target, t: Date.now() })); } catch (e) {}
        finish(c.open(openLabel) + '…');
        location.href = '/app/' + g.page + '.html?lang=' + lang;
        return;
      }
      const r = await guidePoint(g); finish(r.msg); if (r.ok) setMood('happy');
    };
  }
  // Vừa được dẫn sang trang này: ô không cần chọn gì thì tự chỉ luôn (thử lại vài lần vì trang còn nạp dữ liệu); cần chọn node/đường hoặc mở xe thì hiện nhắc nhỏ
  try {
    const mark = JSON.parse(sessionStorage.getItem('tmaGuide') || 'null'); sessionStorage.removeItem('tmaGuide');
    const g = mark && GUIDE[mark.id];
    if (g && Date.now() - mark.t < 30000 && g.page === page && g.el) (async () => {
      await sleep(1200);
      let r = { ok: false, msg: '' };
      if (!g.kind) for (let i = 0; i < 10 && !r.ok; i++) { r = await guidePoint(g); if (!r.ok) await sleep(700); }
      if (!r.ok) guideToast(mark.id, g.kind ? '' : r.msg);
    })();
  } catch (e) {}
  /* ── Sau khi HỦY lệnh: tóm tắt đã làm được gì, xe đang ở đâu, và đề xuất làm nốt phần còn lại ──────────────────
     Tự nhận biết khi trang gọi hủy lệnh (cancel-all / cancel-running) thành công. Chỉ ĐỌC lịch sử lệnh + trạng thái xe để tóm tắt;
     "làm tiếp" chỉ là các lệnh đi-tới-điểm / về sạc / về chờ, hiện thành thẻ xác nhận, bấm Xác nhận mới gửi. */
  const REPLAY = ['go_to', 'go_charge', 'go_wait'];
  const CT = {
    vi: { title: (id) => `Vừa hủy lệnh của ${id}`, done: 'Đã làm xong', doing: 'Đang làm dở (chưa tới nơi)', todo: 'Chưa chạy', failed: 'Đã báo lỗi', none: 'Không thấy các bước trước đó của lượt này (lệnh gửi lẻ hoặc dữ liệu cũ).',
          pos: (n, d) => `Vị trí: gần node ${n}` + (d != null ? ` (cách khoảng ${d} m theo tọa độ thực tế)` : ''), posLine: (n) => `Vị trí: node ${n}`, posNone: 'Vị trí: chưa rõ',
          carry: 'Xe báo ĐANG CÓ HÀNG. Hãy kiểm tra thực tế trước khi cho xe đi tiếp.', maybeCarry: 'Xe có thể còn hàng trên xe (đang ở giai đoạn giao hàng/móc đang nâng). Hãy kiểm tra thực tế trước khi cho xe đi tiếp.',
          offline: 'Xe đang offline hoặc mất tín hiệu nên chưa nên giao việc mới. Đưa xe về trạng thái ổn rồi hỏi lại.', alert: (m) => `Xe đang có cảnh báo: ${m}. Hãy xử lý cảnh báo trước khi giao việc mới.`,
          next: 'Làm nốt phần còn lại (chọn các bước muốn gửi):', note: 'Chỉ cho xe di chuyển tới từng điểm theo thứ tự (không lặp lại các thao tác nâng/hạ móc hay chờ xác nhận). Nếu cần làm đủ như quy trình cũ, hãy tạo lại tác vụ.',
          send: 'Gửi các bước đã chọn', skip: 'Không, để mình tự làm', sent: 'Đã gửi:', fail: 'Gửi chưa được: ', ask: 'Hỏi TOT nên làm gì', nothing: 'Không còn bước nào cần làm tiếp.', cmd: { go_to: (n) => `đi tới node ${n}`, go_charge: () => 'về trạm sạc', go_wait: () => 'về khu chờ' } },
    en: { title: (id) => `Command of ${id} was cancelled`, done: 'Completed', doing: 'In progress (not arrived)', todo: 'Not started', failed: 'Reported an error', none: 'No earlier steps found for this run (single command or old data).',
          pos: (n, d) => `Position: near node ${n}` + (d != null ? ` (about ${d} m away by real coordinates)` : ''), posLine: (n) => `Position: node ${n}`, posNone: 'Position: unknown',
          carry: 'The vehicle reports it IS CARRYING a load. Check physically before sending it on.', maybeCarry: 'The vehicle may still carry a load (delivery phase / hook raised). Check physically before sending it on.',
          offline: 'The vehicle is offline or lost signal, so do not give it new work yet. Bring it back to a stable state and ask again.', alert: (m) => `The vehicle has an alert: ${m}. Resolve it before new work.`,
          next: 'Finish the rest (pick the steps to send):', note: 'This only moves the vehicle to each point in order (it does not repeat hook raise/lower or wait-for-confirmation actions). Recreate the task if you need the full old workflow.',
          send: 'Send selected steps', skip: 'No, I will handle it', sent: 'Sent:', fail: 'Could not send: ', ask: 'Ask TOT what to do', nothing: 'No steps left to continue.', cmd: { go_to: (n) => `go to node ${n}`, go_charge: () => 'go to the charging station', go_wait: () => 'go to the waiting area' } },
  };
  let _lastCancel = {};
  async function cancelData(id) {
    const q = encodeURIComponent(id);
    const [list, hist] = await Promise.all([getJson('/api/execute/agv-list'), getJson('/api/execute/history?limit=60&agv_id=' + q).catch(() => ({}))]);
    const x = (list.agvs || []).find((v) => v.agv_id === id);
    if (!x) throw new Error('không thấy xe ' + id);
    const rows = (hist.history || []).filter((h) => h.agv_id === id);               // mới nhất trước
    const now = Date.now() / 1000;
    const last = rows.find((h) => h.status === 'cancelled' && h.completed_at && now - h.completed_at < 900);
    let group = [];
    if (last) group = (last.session_id ? rows.filter((h) => h.session_id === last.session_id)
                                       : rows.filter((h) => h.status === 'cancelled' && h.completed_at && Math.abs(h.completed_at - last.completed_at) < 8)).slice().reverse();
    const kind = (h) => (h.status === 'completed' ? 'done' : h.status === 'failed' ? 'failed' : (h.status === 'cancelled' || h.status === 'running' || h.status === 'queued') ? (h.started_at ? 'doing' : 'todo') : 'other');
    const steps = group.map((h) => ({ id: h.cmd_id, command: h.command, label: h.command_label || h.command, dest: h.dest_node && h.command === 'go_to' ? String(h.dest_node) : null, kind: kind(h) }));
    // vị trí: xe SLAM có toạ độ thực → node gần nhất; xe Line dùng node thẻ đang đọc
    let near = x.current_node != null && x.current_node !== '' ? { node: String(x.current_node), dist: null } : null;
    if (typeof x.x === 'number' && typeof x.y === 'number' && x.map_id) {
      try {
        const m = await getJson('/api/maps/' + encodeURIComponent(x.map_id));
        let best = null;
        for (const p of m.robot_points || []) { const d = Math.hypot(Number(p.x) - x.x, Number(p.y) - x.y); if (!best || d < best.d) best = { d, n: String(p.name_id) }; }
        if (best && best.d < 200) near = { node: best.n, dist: Math.round(best.d * 10) / 10 };
      } catch (e) {}
    }
    const slam = typeof x.x === 'number';
    const maybeCarry = !slam && (x.task_lifecycle === 'delivering' || x.hook_state === 'raised');
    return { agv_id: id, online: x.connection === 'ONLINE', alert: x.alert ? scrub(x.alert.message) : null, vi_tri: near, carrying: !!x.carrying, maybe_carry: maybeCarry, lifecycle: x.task_lifecycle || null, steps };
  }
  TOOLS.get_cancel_summary = { vi: 'Đang xem phần việc đã làm của lệnh vừa hủy…', en: 'Checking what the cancelled task had done…', run: async (a) => {
    const d = await cancelData(agvId(a));
    const lab = { done: 'da_xong', doing: 'dang_do', todo: 'chua_chay', failed: 'bao_loi', other: 'khac' };
    return { xe: d.agv_id, ket_noi_on: d.online, canh_bao: d.alert, vi_tri_gan_node: d.vi_tri, xe_bao_dang_co_hang: d.carrying, co_the_con_hang: d.maybe_carry, giai_doan: d.lifecycle,
             cac_buoc: d.steps.map((s2) => ({ lenh: s2.label, diem_den: s2.dest, tinh_trang: lab[s2.kind] })) };
  } };
  async function cancelReport(id) {
    const t = Date.now(); if (_lastCancel[id] && t - _lastCancel[id] < 8000) return; _lastCancel[id] = t;
    const c = CT[lang]; let d;
    try { d = await cancelData(id); } catch (e) { return; }
    box.classList.add('on'); setMood('serious');
    const card = document.createElement('div'); card.className = 'tma-card';
    const names = (kind) => d.steps.filter((s2) => s2.kind === kind).map((s2) => esc(s2.dest ? s2.label + ' → ' + s2.dest : s2.label));
    const sec = (title, arr) => (arr.length ? `<div class="st"><b>${esc(title)}:</b> ${arr.join(' · ')}</div>` : '');
    const pos = d.vi_tri ? (d.vi_tri.dist != null ? c.pos(d.vi_tri.node, d.vi_tri.dist) : c.posLine(d.vi_tri.node)) : c.posNone;
    // đề xuất làm tiếp: chỉ khi xe online, không cảnh báo; bỏ điểm đến trùng vị trí hiện tại và trùng nhau
    const seen = new Set(), todo = [];
    for (const s2 of d.steps) {
      if (s2.kind !== 'doing' && s2.kind !== 'todo') continue;
      if (!REPLAY.includes(s2.command) || (s2.command === 'go_to' && !s2.dest)) continue;
      const key = s2.command + '|' + (s2.dest || '');
      if (seen.has(key)) continue; seen.add(key);
      if (s2.command === 'go_to' && d.vi_tri && d.vi_tri.node === s2.dest && (d.vi_tri.dist == null || d.vi_tri.dist < 0.6)) continue;
      todo.push(s2);
    }
    const canResume = d.online && !d.alert;
    card.innerHTML = `<b class="t">${esc(c.title(id))}</b>` +
      (d.steps.length ? sec(c.done, names('done')) + sec(c.doing, names('doing')) + sec(c.todo, names('todo')) + sec(c.failed, names('failed')) : `<div class="st">${esc(c.none)}</div>`) +
      `<div class="st">${esc(pos)}</div>` +
      (d.carrying ? `<div class="warn">${esc(c.carry)}</div>` : d.maybe_carry ? `<div class="warn">${esc(c.maybeCarry)}</div>` : '') +
      (!d.online ? `<div class="warn">${esc(c.offline)}</div>` : d.alert ? `<div class="warn">${esc(c.alert(d.alert))}</div>` : '') +
      (canResume && todo.length ? `<div class="st" style="margin-top:8px"><b>${esc(c.next)}</b></div>` + todo.map((s2, i) => `<label style="display:block;font-size:12px;margin-top:3px"><input type="checkbox" data-i="${i}" checked> ${esc(c.cmd[s2.command](s2.dest))}</label>`).join('') + `<div class="st">${esc(c.note)}</div>` : (canResume && d.steps.length ? `<div class="st">${esc(c.nothing)}</div>` : '')) +
      `<div class="row">${canResume && todo.length ? `<button class="go">${esc(c.send)}</button>` : ''}<button class="ask">${esc(c.ask)}</button><button class="no">${esc(c.skip)}</button></div>`;
    msgs.appendChild(card); msgs.scrollTop = msgs.scrollHeight;
    const lock = (txt) => { card.querySelectorAll('button,input').forEach((b) => { b.disabled = true; }); const r = document.createElement('div'); r.className = 'res'; r.textContent = txt; card.appendChild(r); msgs.scrollTop = msgs.scrollHeight; };
    card.querySelector('.no').onclick = () => lock(lang === 'en' ? 'Dismissed.' : 'Đã bỏ qua.');
    card.querySelector('.ask').onclick = () => { lock('…'); window.TOTO_ASK(lang === 'en' ? `${id} was just cancelled. Based on what it already did, what should it do next?` : `${id} vừa bị hủy lệnh. Dựa trên phần đã làm được, xe nên làm gì tiếp theo?`); };
    const go = card.querySelector('.go');
    if (go) go.onclick = async () => {
      const pick = [...card.querySelectorAll('input[type=checkbox]')].filter((b) => b.checked).map((b) => todo[+b.dataset.i]);
      if (!pick.length) return;
      go.disabled = true; const sent = [];
      try {
        for (const s2 of pick) {
          await postJson('/api/execute/dispatch', { agv_id: id, command: s2.command, dest_node: s2.command === 'go_to' ? s2.dest : null, session_label: 'Làm tiếp sau khi hủy (trợ lý ảo)', ...(s2.command === 'go_to' ? { mission: 'point' } : {}), operator_name: OPERATOR });
          sent.push(c.cmd[s2.command](s2.dest));
        }
        lock(c.sent + ' ' + sent.join(' → ')); setMood('happy');
      } catch (e) { lock((sent.length ? c.sent + ' ' + sent.join(' → ') + '. ' : '') + c.fail + (e && e.message ? e.message : e)); setMood('sad'); }
    };
  }
  // Nhận biết trang vừa hủy lệnh thành công (mọi trang, kể cả khi chính TOT đề xuất hủy)
  (function watchCancel() {
    const RE = /\/api\/execute\/cancel-(?:all|running)\/([^/?#]+)/, orig = window.fetch.bind(window);
    window.fetch = function (input, init) {
      const p = orig(input, init);
      try {
        const url = typeof input === 'string' ? input : (input && input.url) || '', m = RE.exec(url);
        if (m && String((init && init.method) || (input && input.method) || 'GET').toUpperCase() === 'DELETE')
          p.then((r) => { if (r && r.ok) setTimeout(() => cancelReport(decodeURIComponent(m[1])), 1200); }, () => {});
      } catch (e) {}
      return p;
    };
  })();

  async function proposalCard(p) {
    if (p && p.action === 'guide') return guideCard(p);
    let a = ACT[p && p.action]; const c = CARD[lang];
    const isTeam = p && p.action === 'send_to_team';
    if ((!a && !isTeam) || !/^[A-Za-z0-9_-]{1,32}$/.test(p.agv_id || '') || (p.action === 'go_to' && !/^[0-9]{1,6}$/.test(p.dest_node || '')) || (isTeam && !/^[0-9]{1,3}$/.test(String(p.team)))) return;
    let agv = null;
    try { agv = ((await getJson('/api/execute/agv-list')).agvs || []).find((x) => x.agv_id === p.agv_id) || null; } catch (e) {}
    if (!agv) { add('err', '<p>' + esc(c.nov(p.agv_id)) + '</p>'); return; }
    if (isTeam) {
      try { a = await teamPlan(p, agv); } catch (e) { a = null; }
      if (!a) { add('err', '<p>' + esc(c.notean(p.team)) + '</p>'); return; }
      const tv = a.vi, te = a.en; a = { ...a, vi: () => tv, en: () => te };
    }
    const notes = [];
    if (agv.connection !== 'ONLINE') notes.push(c.off);
    else if (agv.is_busy || agv.running_cmd || agv.queue_size) notes.push(c.busy(agv.queue_size || 0, !!agv.running_cmd));
    const d = document.createElement('div');
    d.className = 'tma-card' + (a.danger ? ' danger' : '');
    d.innerHTML = `<b class="t">${esc(c.title)}</b><div>${esc(a[lang](p))}</div>` +
      `<div class="st">${esc(agv.agv_id)} · ${esc(agv.connection || '?')}${agv.current_node != null ? ' · node ' + esc(String(agv.current_node)) : ''}${typeof agv.battery === 'number' ? ' · ' + esc(String(agv.battery)) + '%' : ''}</div>` +
      notes.map((n) => `<div class="warn">${esc(n)}</div>`).join('') +
      `<div class="row"><button class="no">${esc(c.no)}</button><button class="go">${esc(c.ok)}</button></div>`;
    msgs.appendChild(d); msgs.scrollTop = msgs.scrollHeight;
    const go = d.querySelector('.go'), no = d.querySelector('.no'), born = Date.now();
    const finish = (text, mood) => { setMood(mood || 'neutral'); if (mood === 'happy') faceHead.blink(true); calmLater(2500); go.disabled = no.disabled = true; const r = document.createElement('div'); r.className = 'res'; r.textContent = text; d.appendChild(r); msgs.scrollTop = msgs.scrollHeight; };
    no.onclick = () => finish(c.cancelled, 'neutral');
    go.onclick = async () => {
      if (Date.now() - born > 5 * 60 * 1000) { finish(c.expired, 'neutral'); return; }      // lệnh cũ không được bấm lại sau khi tình hình đã đổi
      go.disabled = no.disabled = true; go.textContent = c.sending;
      try { const r = await a.run(p); finish(r && r.chargeFailed ? c.chargeFail + r.chargeFailed : ((r && c.done[r.status]) || c.doneGeneric), r && r.chargeFailed ? 'sad' : 'happy'); }
      catch (e) { finish(c.fail + (e && e.message ? e.message : e), 'sad'); }
    };
  }

  let busy = false;
  const post = async (payload) => {
    const r = await fetch(URL_BASE + '/ask', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload) });
    let body = {}; try { body = await r.json(); } catch (e) {}
    if (!r.ok) throw Object.assign(new Error(body.detail || L().err), { api: true });
    return body;
  };
  async function ask(question) {
    question = question.trim();
    if (!question || busy) return;
    busy = true; send.disabled = true;
    const history = chat.filter((m) => !m.err).slice(-6).map((m) => ({ role: m.role, text: m.text }));
    chat.push({ role: 'user', text: question });
    add('me', '<p>' + esc(question) + '</p>');
    $('tma-chips').innerHTML = '';
    setMood('thinking');
    const wait = add('bot', `<span class="tma-dots"><span></span><span></span><span></span></span> <small>${esc(L().thinking)}</small>`);
    const status = (t) => { wait.querySelector('small').textContent = t; msgs.scrollTop = msgs.scrollHeight; };
    const now = iso(new Date()) + ' ' + pad(new Date().getHours()) + ':' + pad(new Date().getMinutes());
    try {
      let payload = { question, lang, history, can_tools: true, can_actions: true, can_guide: true, ui: uiCtx(), now }, body = await post(payload), used = [];
      for (let i = 0; i < 4 && body.tool_calls; i++) {                  // the assistant asked to look at live data
        const calls = body.tool_calls;
        status(calls.map((c) => (TOOLS[c.name] || {})[lang]).filter(Boolean)[0] || L().thinking);
        used.push(...calls.map((c) => c.name));
        const results = await Promise.all(calls.map(async (c) => {
          const t = TOOLS[c.name];
          if (!t) return { error: 'công cụ không có' };
          try { return { result: trim(await t.run(c.args || {})) }; }
          catch (e) { return { error: 'Không lấy được dữ liệu nhà máy: ' + (e && e.message ? e.message : e) }; }
        }));
        body = await post({ ...payload, state: body.state, tool_results: results });
      }
      wait.remove();
      if (!body.answer) throw new Error(L().err);
      const live = used.length ? ` · ${L().live}` : '';
      const src = (body.sources && body.sources.length) || live ? `<div class="tma-src">${L().source}: ${(body.sources || []).map((s2) => esc(s2.title)).join(' · ')}${live}</div>` : '';
      const mine = { role: 'assistant', text: body.answer, sources: body.sources || [], live: !!used.length };
      chat.push(mine);
      feedbackRow(add('bot', md(body.answer), src), mine, chat.length - 1);
      const speak = Math.min(5000, Math.max(1200, body.answer.length * 28));
      setMood(body.proposal ? 'serious' : 'happy'); talkAll(speak);    // trả lời xong: vui + mấp máy môi; có đề xuất lệnh thì nghiêm túc
      if (!body.proposal) calmLater(speak + 1800);
      if (body.proposal) await proposalCard(body.proposal);
    } catch (e) {
      wait.remove();
      const msg = e && e.api ? e.message : L().net;
      chat.push({ role: 'assistant', text: String(msg), err: true }); add('err', '<p>' + esc(String(msg)) + '</p>');
      setMood('sad'); calmLater(4500);
    }
    save(); busy = false; send.disabled = false; input.focus();
  }

  // Cho trang khác gọi (nút "Hỏi TOT về lỗi này" trên thẻ cảnh báo): mở khung chat và gửi câu hỏi
  window.TOTO_ASK = (question) => { box.classList.add('on'); ask(String(question || '').slice(0, 600)); };
  /* kéo nút TOT đi chỗ khác nếu nó che thứ gì đó; nhớ vị trí; khung chat và bong bóng đi theo */
  const fab = $('tma-fab');
  const place = (r, b) => {
    r = Math.max(6, Math.min(innerWidth - 68, r)); b = Math.max(6, Math.min(innerHeight - 140, b));
    root.style.setProperty('--tr', r + 'px'); root.style.setProperty('--tb', b + 'px'); return [r, b];
  };
  try { const pos = JSON.parse(localStorage.getItem('assistantPos') || 'null'); if (pos) place(pos[0], pos[1]); } catch (e) {}
  let drag = null, dragged = false;
  fab.addEventListener('pointerdown', (e) => { drag = { x: e.clientX, y: e.clientY, r: parseFloat(getComputedStyle(root).getPropertyValue('--tr')) || 22, b: parseFloat(getComputedStyle(root).getPropertyValue('--tb')) || 22 }; dragged = false; });
  window.addEventListener('pointermove', (e) => {
    if (!drag) return;
    const dx = e.clientX - drag.x, dy = e.clientY - drag.y;
    if (!dragged && Math.hypot(dx, dy) < 6) return;
    if (!dragged) { dragged = true; try { fab.setPointerCapture(e.pointerId); } catch (x) {} hideTip(); }
    place(drag.r - dx, drag.b - dy);
  });
  window.addEventListener('pointerup', () => {
    if (drag && dragged) { try { localStorage.setItem('assistantPos', JSON.stringify([parseFloat(root.style.getPropertyValue('--tr')), parseFloat(root.style.getPropertyValue('--tb'))])); } catch (e) {} }
    if (dragged) setTimeout(() => { dragged = false; }, 80);     // cú click ngay sau khi thả chuột đã bị bỏ qua; không để cờ nuốt nhầm lần bấm thật
    drag = null;
  });
  window.addEventListener('resize', () => { const r = parseFloat(root.style.getPropertyValue('--tr')), b = parseFloat(root.style.getPropertyValue('--tb')); if (r) place(r, b); });

  const open = (on) => { box.classList.toggle('on', on); if (on) { input.focus(); msgs.scrollTop = msgs.scrollHeight; if (!busy) { setMood('happy'); faceHead.blink(false); calmLater(1500); } } };
  $('tma-fab').onclick = () => { if (dragged) { dragged = false; return; } open(!box.classList.contains('on')); };
  $('tma-close').onclick = () => open(false);
  $('tma-clear').onclick = () => { chat = []; save(); render(); };
  $('tma-chips').addEventListener('click', (e) => { const b = e.target.closest('button'); if (b) ask(b.textContent); });
  $('tma-form').addEventListener('submit', (e) => { e.preventDefault(); const v = input.value; input.value = ''; input.style.height = ''; ask(v); });
  input.addEventListener('keydown', (e) => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); $('tma-form').requestSubmit(); } });
  input.addEventListener('input', () => { if (!busy) { setMood('listening'); calmLater(1800); } });
  input.addEventListener('input', () => { input.style.height = 'auto'; input.style.height = Math.min(90, input.scrollHeight) + 'px'; });
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && box.classList.contains('on') && !document.querySelector('dialog[open]')) open(false); });

  // follow the page's language switch
  const base = window.setPageLang;
  window.setPageLang = function (l) { if (base) base.apply(this, arguments); lang = l === 'en' ? 'en' : 'vi'; texts(); render(); };
  window.addEventListener('storage', (e) => { if (e.key === 'glassLang' && e.newValue) { lang = e.newValue === 'en' ? 'en' : 'vi'; texts(); render(); } });

  /* ── TOT chủ động: thỉnh thoảng hiện bong bóng chào hỏi / mẹo dưới dạng CÂU HỎI; bấm vào là coi như người dùng hỏi TOT ── */
  const TIPS = {
    vi: { hello: 'Xin chào! TOT có thể giúp gì cho bạn không?',
      def: ['Xe nào đang offline ngay lúc này?', 'Hôm nay có lệnh nào thất bại không?', 'Giao lệnh trực tiếp cho một xe thế nào?', 'Tìm nhanh một tác vụ, AGV hay node thế nào?', 'Có phím tắt nào dùng cho nhanh không?', 'Đổi giao diện sáng/tối ở đâu?', 'Xe đang offline thì lệnh đã giao có mất không?'],
      agv: ['Xe hiện cảnh báo đỏ thì tôi làm gì?', 'Thêm hoặc sửa thông tin một AGV thế nào?'], statistics: ['Đọc biểu đồ trong trang Thống kê thế nào?', 'Tháng này xe chạy được bao nhiêu chuyến?'],
      elevator: ['Thang máy báo lỗi, xe bị kẹt giữa đường thì sao?', 'Xe đi sang tầng khác bằng thang máy thế nào?'], journal: ['Xem lại lịch sử các lệnh đã chạy ở đâu?'],
      tasklist: ['Quy trình đã lưu có chứa điểm đến không?'], taskcreate: ['Tạo một quy trình tác vụ thế nào?'], settings: ['Kết nối WMS/ERP thế nào?'],
      simfleet: ['Thử nghiệm mà không ảnh hưởng hệ thống thật thế nào?'], home: ['Số liệu trang chủ hoặc Thống kê bị trống thì sao?', 'Xe nào đang pin thấp?'] },
    en: { hello: 'Hi! Can TOT help you with anything?',
      def: ['Which vehicles are offline right now?', 'Did any command fail today?', 'How do I send a command straight to a vehicle?', 'How do I quickly find a task, AGV or node?', 'Are there keyboard shortcuts?', 'Where do I switch the light/dark theme?', 'If a vehicle is offline, are its commands lost?'],
      agv: ['A vehicle shows a red alert, what do I do?', 'How do I add or edit an AGV?'], statistics: ['How do I read the Statistics charts?', 'How many trips did the vehicles run this month?'],
      elevator: ['The elevator shows an error and a vehicle is stuck, what now?', 'How does a vehicle change floors by elevator?'], journal: ['Where can I see the history of past commands?'],
      tasklist: ['Does a saved workflow contain destinations?'], taskcreate: ['How do I create a task workflow?'], settings: ['How do I connect WMS/ERP?'],
      simfleet: ['How do I test without affecting the real system?'], home: ['The home or Statistics numbers are empty, why?', 'Which vehicles have low battery?'] },
  };
  const tip = $('tma-tip'), tipT = $('tma-tip-t');
  let tipKind = null, tipHide = null;
  /* Giới hạn theo THỜI GIAN, dùng chung giữa các trang (localStorage), để không cạn sau vài lần chuyển trang:
     cách nhau tối thiểu 2,5 phút, tối đa 12 bong bóng mỗi ngày, đóng × hai lần liên tiếp thì nghỉ 2 giờ (không phải tắt hẳn). */
  const TIP_GAP = 150000, TIP_DAILY = 12, TIP_PAUSE = 2 * 3600 * 1000;
  const today = () => iso(new Date());
  const tipState = () => { try { const o = JSON.parse(localStorage.getItem('assistantTipsV2') || '{}'); if (o.day !== today()) { o.day = today(); o.n = 0; } return o; } catch (e) { return { day: today(), n: 0 }; } };
  const tipSave = (o) => { try { localStorage.setItem('assistantTipsV2', JSON.stringify(o)); } catch (e) {} };
  function hideTip() { tip.classList.remove('on', 'err'); $('tma-fab').classList.remove('alert'); clearTimeout(tipHide); }
  /* trả về: true = đã hiện; 'later' = chưa hợp lúc (khung chat mở, đang trả lời, tab ẩn, vừa có bong bóng khác) thử lại sớm; false = hết lượt (nghỉ/đủ hôm nay) */
  function showTip() {
    const st = tipState(), now = Date.now();
    if (now < (st.pauseUntil || 0) || (st.n || 0) >= TIP_DAILY) return false;
    if (tip.classList.contains('err') || tip.classList.contains('on') || box.classList.contains('on') || busy || document.hidden) return 'later';
    if (now - (st.last || 0) < TIP_GAP) return 'later';
    let text;
    if (st.helloDay !== today()) { text = TIPS[lang].hello; tipKind = 'hello'; st.helloDay = today(); }
    else {
      const pool = (TIPS[lang][page] || []).concat(TIPS[lang].def), seen = st.seen || [];
      const fresh = pool.filter((x) => !seen.includes(x));
      text = (fresh.length ? fresh : pool)[Math.floor(Math.random() * (fresh.length ? fresh.length : pool.length))];
      tipKind = 'q'; st.seen = seen.concat(text).slice(-20);
    }
    st.n = (st.n || 0) + 1; st.last = now; tipSave(st);
    tip.querySelector('small').textContent = 'TOT'; tipT.textContent = text; tip.classList.add('on');
    setMood('happy'); faceFab.blink(true); faceFab.talk(1100); calmLater(2600);
    clearTimeout(tipHide); tipHide = setTimeout(hideTip, 16000);
    return true;
  }
  tip.addEventListener('click', (e) => {
    hideTip();
    if (e.target.id === 'tma-tip-x') {
      if (tipKind !== 'alert') { const st = tipState(); st.closed = (st.closed || 0) + 1; if (st.closed >= 2) { st.pauseUntil = Date.now() + TIP_PAUSE; st.closed = 0; } tipSave(st); }
      return;
    }
    if (tipKind !== 'alert') { const st = tipState(); st.closed = 0; tipSave(st); }       // bấm vào = đang cần, xóa đếm "đóng liên tiếp"
    open(true);
    if (tipKind === 'q') ask(tipT.textContent);
    if (tipKind === 'alert' && tip.dataset.q) ask(tip.dataset.q);        // bấm vào cảnh báo = hỏi TOT xe lỗi gì, nên làm gì                      // bấm vào gợi ý = hỏi TOT câu đó
  });
  tip.addEventListener('keydown', (e) => { if (e.key === 'Enter') tip.click(); });
  (function schedule(delay) {                                         // lần đầu sau ~20 giây (nếu đã đủ cách lần trước), rồi mỗi 2,5–4 phút; chưa hợp lúc thì thử lại sau 30 giây
    setTimeout(() => {
      const r = showTip();
      schedule(r === 'later' ? 30000 : 150000 + Math.random() * 90000);
    }, delay);
  })(Math.max(20000, (tipState().last || 0) + TIP_GAP - Date.now()));
  $('tma-fab').addEventListener('click', hideTip);

  /* ── Xe báo lỗi về server -> TOT hiện bong bóng cảnh báo (đọc trường "alert" của danh sách xe; không gửi gì lên dịch vụ trợ lý cho tới khi người dùng bấm hỏi) ── */
  const AL = {
    vi: { title: 'TOT · XE BÁO LỖI', off: 'Mất kết nối', more: (n) => ` (và ${n} xe khác)`, cta: 'Bấm để hỏi TOT nên làm gì', q1: (id) => `${id} đang báo lỗi gì và tôi nên làm gì?`, qn: 'Các xe đang báo lỗi là gì và tôi nên làm gì?', note: (id, m) => `⚠ ${id} báo lỗi: ${m}` },
    en: { title: 'TOT · VEHICLE ERROR', off: 'Connection lost', more: (n) => ` (and ${n} more)`, cta: 'Click to ask TOT what to do', q1: (id) => `What error is ${id} reporting and what should I do?`, qn: 'What errors are the vehicles reporting and what should I do?', note: (id, m) => `⚠ ${id} error: ${m}` },
  };
  const prevOnline = new Set(), lastOff = {};
  const alertsSeen = () => { try { return new Set(JSON.parse(sessionStorage.getItem('assistantAlertsSeen') || '[]')); } catch (e) { return new Set(); } };
  function announce(list) {
    const A = AL[lang], first = list[0];
    const text = (first.id + ': ' + String(first.msg).slice(0, 110)) + (list.length > 1 ? A.more(list.length - 1) : '');
    if (box.classList.contains('on')) {                                // khung chat đang mở: ghi thẳng vào chat (không gửi cho AI)
      for (const a of list) add('err', '<p>' + esc(A.note(a.id, String(a.msg).slice(0, 160))) + '</p>');
      return;
    }
    tipKind = 'alert'; tip.dataset.q = list.length > 1 ? A.qn : A.q1(first.id);
    tip.querySelector('small').textContent = A.title;
    tipT.innerHTML = esc(text) + '<em>' + esc(A.cta) + '</em>';
    tip.classList.add('err', 'on'); $('tma-fab').classList.add('alert');
    setMood('serious'); faceFab.blink(false); faceFab.talk(1400); calmLater(5000);
    clearTimeout(tipHide); tipHide = setTimeout(hideTip, 45000);
  }
  async function pollAlerts() {
    if (document.hidden) return;
    let d; try { d = await getJson('/api/execute/agv-list'); } catch (e) { return; }
    const seen = alertsSeen(), fresh = [];
    for (const a of (d && d.agvs) || []) {
      const id = String(a.agv_id || '');
      if (!/^[A-Za-z0-9_-]{1,32}$/.test(id)) continue;
      if (a.connection === 'ONLINE') prevOnline.add(id);
      const al = a.alert;
      if (!al) continue;
      if (al.kind === 'OFFLINE') {                                      // chỉ báo khi xe đang online rồi MẤT kết nối trong lúc mở trang (xe vốn offline thì không báo)
        if (!prevOnline.has(id) || Date.now() - (lastOff[id] || 0) < 600000) continue;
        prevOnline.delete(id); lastOff[id] = Date.now();
        fresh.push({ id, msg: AL[lang].off });
        continue;
      }
      const key = id + '|' + al.kind + '|' + al.since;                  // "since" xác định một lần xảy ra lỗi: báo đúng một lần
      if (seen.has(key)) continue;
      seen.add(key); fresh.push({ id, msg: al.message || al.kind });
    }
    if (fresh.length) {
      try { sessionStorage.setItem('assistantAlertsSeen', JSON.stringify([...seen].slice(-200))); } catch (e) {}
      announce(fresh);
    }
  }
  setTimeout(() => { pollAlerts(); setInterval(pollAlerts, 10000); }, 3000);

  texts(); render();
})();
