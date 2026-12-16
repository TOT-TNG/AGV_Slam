/* Trợ lý ảo TOT ACS — nút chat nổi, hỏi đáp về cách dùng hệ thống.
   Gọi dịch vụ trợ lý trên VPS (assistant/assistant.py). Chỉ tra cứu tài liệu: không xem dữ liệu xe, không điều khiển được gì.
   Đổi địa chỉ dịch vụ: window.ASSISTANT_URL = '...' trước khi nạp file này, hoặc localStorage.assistantUrl (để thử). */
(function () {
  if (window.__tmAssistant) return;
  window.__tmAssistant = true;

  const URL_BASE = (window.ASSISTANT_URL || (function () { try { return localStorage.getItem('assistantUrl'); } catch (e) { return null; } })() || 'https://iot.tot360.com.vn/assistant').replace(/\/+$/, '');
  const KEY = 'assistantChat';

  const T = {
    vi: { title: 'Trợ lý TOT ACS', sub: 'Hỏi cách dùng hệ thống', ph: 'Nhập câu hỏi…', send: 'Gửi', open: 'Mở trợ lý', close: 'Đóng', clear: 'Cuộc trò chuyện mới',
      hello: 'Xin chào! Mình giải đáp cách dùng hệ thống TOT ACS và xem được tình trạng xe, lệnh, thống kê, thang máy hiện tại để giải thích. Mình chỉ xem, không điều khiển được xe.',
      thinking: 'Đang tìm trong tài liệu…', source: 'Nguồn', live: 'dữ liệu trực tiếp từ nhà máy', net: 'Không kết nối được trợ lý. Kiểm tra máy đang mở web có ra internet không; nếu vẫn lỗi, báo quản trị viên kiểm tra dịch vụ trợ lý trên VPS.', err: 'Có lỗi, thử lại sau.', hint: 'Gợi ý' },
    en: { title: 'TOT ACS Assistant', sub: 'Ask how to use the system', ph: 'Type your question…', send: 'Send', open: 'Open assistant', close: 'Close', clear: 'New conversation',
      hello: 'Hi! I answer questions about using TOT ACS and can look at the current state of vehicles, commands, statistics and elevators to explain things. I only look; I cannot control vehicles.',
      thinking: 'Searching the documentation…', source: 'Sources', live: 'live factory data', net: 'Cannot reach the assistant. Check that this computer has internet; if it still fails, ask the administrator to check the assistant service on the VPS.', err: 'Something went wrong, try again later.', hint: 'Suggestions' },
  };
  const SUGGEST = {
    vi: { map: ['Làm sao vẽ khu vực và căn ngang các khối?', 'Cấm một loại xe đi vào khu vực thế nào?'], agv: ['Xe nào đang offline?', 'Thêm một AGV mới thế nào?'],
      tasklist: ['Quy trình đã lưu có chứa điểm đến không?', 'Làm sao sửa hoặc xóa một quy trình?'], taskcreate: ['Tạo quy trình tác vụ thế nào?', 'Có những bước nào trong quy trình?'],
      statistics: ['Tháng này bao nhiêu lệnh thất bại?', 'Đọc biểu đồ thống kê thế nào?'], journal: ['Xem lại lịch sử lệnh ở đâu?', 'Logs dùng để làm gì?'],
      settings: ['Kết nối WMS/ERP thế nào?', 'Chọn broker cục bộ hay đám mây?'], elevator: ['Thang máy hiện đang ở trạng thái nào?', 'Thang báo lỗi thì làm gì?'],
      simfleet: ['Mô phỏng Fleet dùng để làm gì?', 'Mô phỏng có ghi vào dữ liệu thật không?'],
      def: ['Hiện giờ xe nào đang chạy?', 'Xe nào pin thấp?', 'Hôm nay có lệnh nào thất bại không?'] },
    en: { map: ['How do I draw zones and align shapes?', 'How do I keep a vehicle type out of an area?'], agv: ['Which vehicles are offline?', 'How do I add a new AGV?'],
      tasklist: ['Does a saved workflow contain destinations?', 'How do I rename or delete a workflow?'], taskcreate: ['How do I create a task workflow?', 'Which steps can a workflow have?'],
      statistics: ['How many commands failed this month?', 'How do I read the statistics charts?'], journal: ['Where is the command history?', 'What are the Logs for?'],
      settings: ['How do I connect WMS/ERP?', 'Local or cloud broker?'], elevator: ['What state are the elevators in right now?', 'What if the elevator shows an error?'],
      simfleet: ['What is Fleet Simulation for?', 'Does simulation write real data?'],
      def: ['Which vehicles are running now?', 'Which vehicles have low battery?', 'Did any command fail today?'] },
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
      if (p === 'today') { const t = iso(new Date()); url = '/api/statistics/tasks?period=custom&date_from=' + t + '&date_to=' + t; }
      else if (['week', 'month', 'quarter', 'year'].includes(p)) url = '/api/statistics/tasks?period=' + p;
      else throw new Error('period không hợp lệ');
      const d = await getJson(url);
      return { tu_ngay: d.date_from, den_ngay: d.date_to, tong_quan: d.summary, theo_trang_thai: d.by_status, theo_xe: d.by_agv };
    } },
    get_elevators: { vi: 'Đang xem thang máy…', en: 'Checking elevators…', run: async () => {
      const d = await getJson('/api/execute/elevators');
      return (d.elevators || []).map((e) => ({ id: e.id, ten: e.name, trang_thai: e.state, tang: e.floor, pha: e.phase, so_xe_cho: (e.queue || []).length,
        thiet_bi_ket_noi: Object.fromEntries(Object.entries(e.devices || {}).map(([k, v]) => [k, v && v.connection])) }));
    } },
  };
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
#tma-fab { position: fixed; right: 22px; bottom: 22px; z-index: 9000; width: 54px; height: 54px; border-radius: 50%; border: 1px solid var(--tma-line); background: var(--tma-me); color: #fff; cursor: pointer; display: grid; place-items: center; box-shadow: 0 10px 30px -8px rgba(0,0,0,.55); transition: transform .2s; }
#tma-fab:hover { transform: scale(1.07); }
#tma-fab svg { width: 26px; height: 26px; fill: none; stroke: currentColor; stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; }
#tma-box { position: fixed; right: 22px; bottom: 88px; z-index: 9001; width: min(390px, calc(100vw - 24px)); height: min(560px, calc(100vh - 110px)); display: none; flex-direction: column; border-radius: 22px; border: 1px solid var(--tma-line); background: var(--tma-bg); color: var(--tma-fg); backdrop-filter: blur(22px); box-shadow: 0 28px 70px -18px rgba(0,0,0,.65); overflow: hidden; }
#tma-box.on { display: flex; animation: tma-in .22s ease-out; }
@keyframes tma-in { from { opacity: 0; transform: translateY(14px) scale(.97); } }
@media (prefers-reduced-motion: reduce) { #tma-box.on { animation: none; } #tma-fab { transition: none; } }
#tma-head { display: flex; align-items: center; gap: 10px; padding: 14px 14px 12px 16px; border-bottom: 1px solid var(--tma-line); }
#tma-head b { display: block; font-size: 14.5px; }
#tma-head small { color: var(--tma-mute); font-size: 11.5px; }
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
.tma-dots span { display: inline-block; width: 6px; height: 6px; margin-right: 3px; border-radius: 50%; background: var(--tma-mute); animation: tma-b 1s infinite; }
.tma-dots span:nth-child(2) { animation-delay: .15s; } .tma-dots span:nth-child(3) { animation-delay: .3s; }
@keyframes tma-b { 0%, 80%, 100% { opacity: .25; transform: translateY(0); } 40% { opacity: 1; transform: translateY(-3px); } }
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
<button type="button" id="tma-fab"><svg viewBox="0 0 24 24"><path d="M21 12a8 8 0 0 1-11.6 7.1L4 20l1-4.6A8 8 0 1 1 21 12z"/><path d="M9 11h.01M12 11h.01M15 11h.01"/></svg></button>
<section id="tma-box" role="dialog" aria-modal="false">
  <div id="tma-head"><div><b id="tma-title"></b><small id="tma-sub"></small></div>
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
    for (const m of chat) {
      if (m.role === 'user') add('me', '<p>' + esc(m.text) + '</p>');
      else add(m.err ? 'err' : 'bot', md(m.text), (m.sources && m.sources.length) || m.live ? `<div class="tma-src">${L().source}: ${(m.sources || []).map((s) => esc(s.title)).join(' · ')}${m.live ? ' · ' + L().live : ''}</div>` : '');
    }
    chips();
  }
  function chips() {
    const list = (SUGGEST[lang][page] || SUGGEST[lang].def);
    $('tma-chips').innerHTML = chat.length ? '' : list.map((s) => `<button type="button">${esc(s)}</button>`).join('');
  }
  function texts() {
    $('tma-title').textContent = L().title; $('tma-sub').textContent = L().sub; input.placeholder = L().ph;
    $('tma-fab').title = $('tma-fab').ariaLabel = L().open; $('tma-close').title = L().close; $('tma-clear').title = L().clear; send.title = L().send;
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
    const wait = add('bot', `<span class="tma-dots"><span></span><span></span><span></span></span> <small>${esc(L().thinking)}</small>`);
    const status = (t) => { wait.querySelector('small').textContent = t; msgs.scrollTop = msgs.scrollHeight; };
    const now = iso(new Date()) + ' ' + pad(new Date().getHours()) + ':' + pad(new Date().getMinutes());
    try {
      let payload = { question, lang, history, can_tools: true, now }, body = await post(payload), used = [];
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
      chat.push({ role: 'assistant', text: body.answer, sources: body.sources || [], live: !!used.length });
      add('bot', md(body.answer), src);
    } catch (e) {
      wait.remove();
      const msg = e && e.api ? e.message : L().net;
      chat.push({ role: 'assistant', text: String(msg), err: true }); add('err', '<p>' + esc(String(msg)) + '</p>');
    }
    save(); busy = false; send.disabled = false; input.focus();
  }

  const open = (on) => { box.classList.toggle('on', on); if (on) { input.focus(); msgs.scrollTop = msgs.scrollHeight; } };
  $('tma-fab').onclick = () => open(!box.classList.contains('on'));
  $('tma-close').onclick = () => open(false);
  $('tma-clear').onclick = () => { chat = []; save(); render(); };
  $('tma-chips').addEventListener('click', (e) => { const b = e.target.closest('button'); if (b) ask(b.textContent); });
  $('tma-form').addEventListener('submit', (e) => { e.preventDefault(); const v = input.value; input.value = ''; input.style.height = ''; ask(v); });
  input.addEventListener('keydown', (e) => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); $('tma-form').requestSubmit(); } });
  input.addEventListener('input', () => { input.style.height = 'auto'; input.style.height = Math.min(90, input.scrollHeight) + 'px'; });
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && box.classList.contains('on') && !document.querySelector('dialog[open]')) open(false); });

  // follow the page's language switch
  const base = window.setPageLang;
  window.setPageLang = function (l) { if (base) base.apply(this, arguments); lang = l === 'en' ? 'en' : 'vi'; texts(); render(); };
  window.addEventListener('storage', (e) => { if (e.key === 'glassLang' && e.newValue) { lang = e.newValue === 'en' ? 'en' : 'vi'; texts(); render(); } });

  texts(); render();
})();
