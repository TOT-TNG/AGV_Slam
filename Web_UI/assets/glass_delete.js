/* Lucian UX/UI Prompt #436 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#436 */
/* Delete confirmation.  if (!await glassDelete(title, text, {ok, cancel, lang})) return;
   title / text / ok / cancel: a string, or [Vietnamese, English].  Resolves true only when Delete was pressed,
   after the trash-can animation.  Cancel and Esc resolve false. */
(function () {
  if (window.glassDelete) return;
  var CSS = [
    '.u436{--ux-surface:var(--pop-bg,#1A1B25);--ux-ink:var(--text-heading,#F4F0E8);--ux-ink-2:var(--text-muted,rgba(244,240,232,.68));--ux-line-2:var(--surface-border,rgba(255,255,255,.16));--ux-accent:var(--teal-mid,#B7A4FF);--ux-danger:#FF7D8C;--ux-ok:#E5484D;--ux-ok-hover:#EC5D61;--ux-ring:#FF8A93;--ux-shadow:rgba(0,0,0,.45);--ux-shadow-strong:rgba(0,0,0,.72);--ux-ease:cubic-bezier(.2,.8,.2,1);color-scheme:dark}',
    '[data-theme="day"] .u436,[data-theme="light"] .u436{--ux-surface:var(--pop-bg,#FFFFFF);--ux-ink:var(--text-heading,#16151B);--ux-ink-2:var(--text-muted,#57535F);--ux-line-2:var(--surface-border,rgba(22,21,27,.17));--ux-accent:var(--teal-mid,#6A57F2);--ux-danger:#D93A55;--ux-ok:#D9304A;--ux-ok-hover:#C2253E;--ux-ring:#D9304A;--ux-shadow:rgba(40,30,80,.14);--ux-shadow-strong:rgba(40,30,80,.3);color-scheme:light}',
    'dialog.u436{position:fixed;inset:0;width:100%;height:100%;max-width:none;max-height:none;margin:0;padding:16px;border:0;background:rgba(4,10,24,.5);-webkit-backdrop-filter:blur(4px);backdrop-filter:blur(4px);overflow:auto;transition:background-color .26s var(--ux-ease),backdrop-filter .26s var(--ux-ease)}',
    'dialog.u436[open]{display:grid;place-items:center}',
    'dialog.u436::backdrop{background:transparent}',
    'dialog.u436.is-gone{background:transparent;-webkit-backdrop-filter:blur(0);backdrop-filter:blur(0)}',
    '.u436,.u436 *,.u436 *::before,.u436 *::after{box-sizing:border-box}',
    '.u436{font-family:"Pretendard Variable",Pretendard,-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif;color:var(--ux-ink);-webkit-font-smoothing:antialiased;letter-spacing:-.01em;-webkit-tap-highlight-color:transparent;overflow-wrap:break-word;text-align:left;text-transform:none}',
    '.u436-d{width:296px;max-width:100%;padding:22px 22px 20px;border-radius:20px;background:var(--ux-surface);box-shadow:0 0 0 1px var(--ux-line-2),0 28px 56px -24px var(--ux-shadow-strong),0 4px 12px -4px var(--ux-shadow);transition:transform .55s cubic-bezier(.3,1.45,.5,1),opacity .3s var(--ux-ease)}',
    '.u436.is-gone .u436-d{transform:translateY(10px) scale(.92);opacity:0;transition:transform .32s cubic-bezier(.5,0,.75,0),opacity .26s var(--ux-ease)}',
    '.u436.is-pre .u436-d{transform:translateY(14px) scale(.9);opacity:0;transition:none}',
    '.u436-ic{width:60px;height:60px;margin-bottom:16px;border-radius:18px;display:grid;place-items:center;background:color-mix(in srgb,var(--ux-danger) 12%,transparent);color:var(--ux-danger)}',
    '.u436-ic svg{width:38px;height:38px;overflow:visible;fill:none;stroke:currentColor;stroke-width:1.9;stroke-linecap:round;stroke-linejoin:round}',
    '.u436-ic .lid{transform-box:view-box;transform-origin:6px 9.5px}',
    '.u436-ic .bd{transform-box:view-box;transform-origin:16px 27px}',
    '.u436-ic .doc{opacity:0}',
    '.u436-ic .doc path{fill:var(--ux-surface);stroke:currentColor;stroke-width:1.5}',
    '.u436.is-del .u436-ic .lid{animation:u436-lid 1.25s cubic-bezier(.3,1.3,.5,1)}',
    '.u436.is-del .u436-ic .doc{animation:u436-doc 1.25s cubic-bezier(.5,0,.6,1)}',
    '.u436.is-del .u436-ic .bd{animation:u436-bd 1.25s ease-out}',
    '.u436.is-del .u436-ic{animation:u436-tile 1.25s ease-out}',
    '@keyframes u436-lid{0%{transform:none}22%,58%{transform:rotate(-38deg)}74%{transform:rotate(7deg)}86%,100%{transform:none}}',
    '@keyframes u436-doc{0%,14%{opacity:0;transform:translateY(-14px) rotate(-8deg)}26%{opacity:1;transform:translateY(-12px) rotate(-4deg)}52%{opacity:1;transform:translateY(9px) rotate(0)}60%,100%{opacity:1;transform:translateY(14px)}}',
    '@keyframes u436-bd{0%,72%{transform:none}80%{transform:scale(1.07,.9)}90%{transform:scale(.97,1.04)}100%{transform:none}}',
    '@keyframes u436-tile{0%,74%{transform:none}80%{transform:translateY(2px)}90%{transform:translateY(-1px)}100%{transform:none}}',
    '.u436-d h3{margin:0;padding:0;font-size:17px;font-weight:700;line-height:1.35;font-family:inherit;letter-spacing:-.025em;color:var(--ux-ink)}',
    '.u436-d p{margin:6px 0 20px;font-size:13px;line-height:1.55;color:var(--ux-ink-2);white-space:pre-line}',
    '.u436-d p:empty{display:block;height:14px;margin:0}',
    '.u436-bs{display:flex;gap:8px}',
    '.u436 .u436-bs button{flex:1;min-width:0;height:42px;margin:0;padding:0 10px;border:0;border-radius:12px;font-size:14px;font-weight:650;line-height:1;font-family:inherit;cursor:pointer;transform:scale(var(--k,1));transition:transform .45s cubic-bezier(.34,1.7,.5,1),background-color .15s,opacity .2s}',
    '.u436 .u436-bs button:active:not([aria-disabled="true"]){--k:.94;transition:transform .1s var(--ux-ease)}',
    '.u436 .u436-bs .u436-no{background:transparent;box-shadow:inset 0 0 0 1px var(--ux-line-2);color:var(--ux-ink)}',
    '.u436 .u436-bs .u436-no:hover:not([aria-disabled="true"]){background:color-mix(in srgb,var(--ux-ink) 6%,transparent)}',
    '.u436 .u436-bs .u436-ok{background:var(--ux-ok);color:#fff;box-shadow:inset 0 1px 0 rgba(255,255,255,.16)}',
    '.u436 .u436-bs .u436-ok:hover:not([aria-disabled="true"]){background:var(--ux-ok-hover)}',
    '.u436 .u436-bs button[aria-disabled="true"]{cursor:default}',
    '.u436 .u436-bs .u436-no[aria-disabled="true"]{opacity:.45}',
    '.u436 .u436-bs .u436-no:focus-visible{outline:2px solid var(--ux-accent);outline-offset:2px}',
    '.u436 .u436-bs .u436-ok:focus-visible{outline:2px solid var(--ux-ring);outline-offset:2px}',
    '.u436-live{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%);white-space:nowrap}',
    '@media (prefers-reduced-motion:reduce){.u436,.u436 *,.u436 *::before,.u436 *::after{animation-duration:.001ms!important;animation-iteration-count:1!important;transition-duration:.001ms!important}}'
  ].join('\n');

  var showing = false, seq = 0;

  function english(lang) {
    if (!lang) {
      var own = document.documentElement.lang;
      lang = window.glassI18n ? own : (new URLSearchParams(location.search).get('lang') || own);
    }
    return String(lang).indexOf('en') === 0;
  }

  window.glassDelete = function (title, text, opt) {
    if (showing) return Promise.resolve(false);
    showing = true;
    opt = opt || {};
    var en = english(opt.lang);
    function say(v, vi, enText) { return v == null ? (en ? enText : vi) : (Array.isArray(v) ? v[en ? 1 : 0] : String(v)); }
    var head = say(title, 'Xóa mục này?', 'Delete this item?'), body = text == null ? '' : say(text);
    var split = !body && head.match(/^([\s\S]*?\?)\s+([\s\S]+)$/);   // "Delete X? It cannot be undone."
    if (split) { head = split[1]; body = split[2]; }

    if (!document.getElementById('u436-style')) {
      var st = document.createElement('style');
      st.id = 'u436-style';
      st.textContent = CSS;
      document.head.appendChild(st);
    }
    var uid = 'u436-' + (++seq);
    var root = document.createElement('dialog');
    root.className = 'u436 is-pre';
    root.setAttribute('role', 'alertdialog');
    root.setAttribute('aria-labelledby', uid + 't');
    root.setAttribute('aria-describedby', uid + 'p');
    root.innerHTML = '<div class="u436-d"><div class="u436-ic" aria-hidden="true"><svg viewBox="0 0 32 32"><defs><clipPath id="' + uid + 'c"><rect x="-10" y="-30" width="52" height="40.5"/></clipPath></defs>' +
      '<g clip-path="url(#' + uid + 'c)"><g class="doc"><path d="M12.5 -1.5h5l3 3v8h-8z"/><path d="M14.5 3.5h3.5M14.5 6h3.5" stroke-width="1.2"/></g></g>' +
      '<g class="lid"><path d="M5.5 9.5h21"/><path d="M12.5 9V7a1.5 1.5 0 0 1 1.5-1.5h4A1.5 1.5 0 0 1 19.5 7v2"/></g>' +
      '<g class="bd"><path d="M8 10.5l1.3 14.6a2.4 2.4 0 0 0 2.4 2.2h8.6a2.4 2.4 0 0 0 2.4-2.2L24 10.5"/><path d="M13.5 15v7.5M18.5 15v7.5"/></g></svg></div>' +
      '<h3 id="' + uid + 't"></h3><p id="' + uid + 'p"></p>' +
      '<div class="u436-bs"><button type="button" class="u436-no"></button><button type="button" class="u436-ok"></button></div></div>' +
      '<span class="u436-live" role="status"></span>';
    var q = function (s) { return root.querySelector(s); };
    var no = q('.u436-no'), ok = q('.u436-ok');
    q('h3').textContent = head;
    q('p').textContent = body;
    no.textContent = say(opt.cancel, 'Hủy', 'Cancel');
    ok.textContent = say(opt.ok, 'Xóa', 'Delete');

    var from = document.activeElement;
    var rm = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

    return new Promise(function (resolve) {
      var busy = false, answered = false;
      function finish(result) {
        if (answered) return;
        answered = true; showing = false;
        if (root.open) root.close();
        root.remove();
        if (from && from.isConnected && from.focus) from.focus({ preventScroll: true });
        resolve(result);
      }
      function leave(result) {
        root.classList.add('is-gone');
        setTimeout(function () { finish(result); }, rm ? 20 : 340);
      }
      function lock() { busy = true; [ok, no].forEach(function (b) { b.setAttribute('aria-disabled', 'true'); }); }
      function cancel() { if (busy) return; lock(); leave(false); }

      no.addEventListener('click', cancel);
      ok.addEventListener('click', function () {
        if (busy) return;
        lock();
        root.classList.add('is-del');
        setTimeout(function () { q('.u436-live').textContent = en ? 'Delete confirmed' : 'Đã xác nhận xóa'; leave(true); }, rm ? 200 : 1350);
      });
      root.addEventListener('keydown', function (e) {
        e.stopPropagation();   // page shortcuts (Delete, Ctrl+Z…) stay quiet while the question is open
        if (e.key === 'Escape') { e.preventDefault(); cancel(); return; }
        if (e.key === 'Tab') {
          e.preventDefault();
          (document.activeElement === no ? ok : no).focus({ preventScroll: true });
        }
      });
      ['click', 'mousedown', 'mouseup', 'pointerdown', 'contextmenu', 'dblclick', 'wheel'].forEach(function (type) {
        root.addEventListener(type, function (e) { e.stopPropagation(); }, { passive: true });
      });
      root.addEventListener('cancel', function (e) { e.preventDefault(); cancel(); });
      root.addEventListener('close', function () { finish(false); });

      document.body.appendChild(root);
      root.showModal();
      void root.offsetWidth;
      root.classList.remove('is-pre');
      // after the click or key press that opened it has finished moving focus
      setTimeout(function () { if (!answered) no.focus({ preventScroll: true }); }, 0);
    });
  };
})();
