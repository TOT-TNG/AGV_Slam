/* Lucian UX/UI Prompt #429 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#429 */
/* Search autocomplete shared by every page: glassSearch(existingInput, () => [[type, label, meta], …])
   It wraps the input that is already there, so its id, value, handlers and i18n attributes stay. */
(function () {
  var mac = /Mac|iPhone|iPad/.test(navigator.platform || navigator.userAgent || '');
  var T = { vi: { none: 'Không có gợi ý', count: '{n} gợi ý' }, en: { none: 'No results', count: '{n} results' } };
  var P = {
    doc: '<path d="M14 3H7.5A2.5 2.5 0 0 0 5 5.5v13A2.5 2.5 0 0 0 7.5 21h9a2.5 2.5 0 0 0 2.5-2.5V8z"/><path d="M14 3v5h5M9 13h6M9 17h4"/>',
    project: '<rect x="3.5" y="3.5" width="17" height="17" rx="4"/><path d="M8.5 8v8M12 8v5M15.5 8v3"/>',
    agv: '<rect x="4" y="7" width="16" height="10" rx="2.5"/><path d="M8 17v2M16 17v2M9 12h.01M15 12h.01M12 7V4"/>',
    node: '<path d="M12 21s-6.5-5.6-6.5-10.5a6.5 6.5 0 0 1 13 0C18.500 15.400 12 21 12 21z"/><circle cx="12" cy="10.500" r="2.200"/>'
  };
  var seq = 0, all = [];
  function esc(s) { return String(s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  function hl(s, t) { var i = s.toLowerCase().indexOf(t); return i < 0 ? esc(s) : esc(s.slice(0, i)) + '<mark>' + esc(s.slice(i, i + t.length)) + '</mark>' + esc(s.slice(i + t.length)); }
  function words() { return T[document.documentElement.lang === 'en' ? 'en' : 'vi']; }

  window.glassSearch = function (input, getData) {
    var uid = 'u429-' + (++seq), list = [], act = -1, filling = false;
    var root = document.createElement('div');
    root.className = 'u429';
    root.innerHTML = '<label class="u429-f"><svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="11" cy="11" r="6.5"/><path d="m20 20-4.2-4.2"/></svg><kbd class="u429-kb" aria-hidden="true"></kbd></label>'
      + '<div class="u429-dd"><i class="u429-pill" aria-hidden="true"></i><div class="u429-lb" role="listbox" id="' + uid + 'lb"></div></div><p class="u429-live" role="status"></p>';
    input.parentNode.insertBefore(root, input);
    var q = function (s) { return root.querySelector(s); };
    var kbd = q('.u429-kb'), pill = q('.u429-pill'), lb = q('.u429-lb'), live = q('.u429-live');
    q('.u429-f').insertBefore(input, kbd);
    input.classList.add('u429-in');
    input.setAttribute('role', 'combobox');
    input.setAttribute('aria-expanded', 'false');
    input.setAttribute('aria-autocomplete', 'list');
    input.setAttribute('aria-controls', uid + 'lb');
    input.setAttribute('autocomplete', 'off');
    input.setAttribute('spellcheck', 'false');
    kbd.textContent = mac ? '⌘K' : 'Ctrl K';
    all.push(input);

    function setOpen(v) { root.classList.toggle('is-open', v); input.setAttribute('aria-expanded', v ? 'true' : 'false'); if (!v) input.removeAttribute('aria-activedescendant'); }
    function render() {
      var t = input.value.trim().toLowerCase();
      if (!t) { list = []; setOpen(false); return; }
      list = getData().filter(function (d) { return d[1].toLowerCase().indexOf(t) >= 0 || d[2].toLowerCase().indexOf(t) >= 0; })
        .sort(function (a, b) { return (a[1].toLowerCase().indexOf(t) === 0 ? 0 : 1) - (b[1].toLowerCase().indexOf(t) === 0 ? 0 : 1); }).slice(0, 4);
      lb.innerHTML = list.length ? list.map(function (d, i) {
        var ic = d[0] === 'person' ? '<span class="u429-ic is-av" aria-hidden="true">' + esc(d[1].charAt(0)) + '</span>' : '<span class="u429-ic" aria-hidden="true"><svg viewBox="0 0 24 24">' + P[d[0]] + '</svg></span>';
        return '<div class="u429-o" role="option" id="' + uid + 'o' + i + '" aria-selected="false" style="--i:' + i + '">' + ic + '<span class="u429-t">' + hl(d[1], t) + '</span><span class="u429-m">' + esc(d[2]) + '</span><span class="u429-en" aria-hidden="true">↵</span></div>';
      }).join('') : '<div class="u429-no">' + words().none + '</div>';
      var was = root.classList.contains('is-open');
      setOpen(true);
      if (!was) Array.prototype.forEach.call(lb.children, function (o) { o.style.animation = 'none'; void o.offsetWidth; o.style.animation = ''; });
      act = list.length ? 0 : -1;
      paint(true);
      live.textContent = list.length ? words().count.replace('{n}', list.length) : words().none;
    }
    function paint(jump) {
      Array.prototype.forEach.call(lb.querySelectorAll('.u429-o'), function (o, i) { o.setAttribute('aria-selected', i === act ? 'true' : 'false'); });
      if (jump) { pill.style.transition = 'none'; void pill.offsetWidth; }
      pill.style.setProperty('--py', (Math.max(0, act) * 40) + 'px');
      pill.style.setProperty('--po', act >= 0 ? 1 : 0);
      if (jump) { void pill.offsetWidth; pill.style.transition = ''; }
      if (act >= 0) input.setAttribute('aria-activedescendant', uid + 'o' + act); else input.removeAttribute('aria-activedescendant');
    }
    function choose(i) {
      var d = list[i];
      if (!d) return;
      input.value = d[1];
      setOpen(false);
      live.textContent = d[1];
      filling = true;                                            // let the page's own filter run without reopening the list
      input.dispatchEvent(new Event('input', { bubbles: true }));
      filling = false;
    }
    function name() { input.setAttribute('aria-label', input.placeholder); }
    name();
    input.addEventListener('focus', name);
    input.addEventListener('input', function () { if (!filling) render(); });
    input.addEventListener('click', function () { if (!root.classList.contains('is-open') && input.value.trim()) render(); });
    input.addEventListener('keydown', function (e) {
      var open = root.classList.contains('is-open');
      if ((e.key === 'ArrowDown' || e.key === 'ArrowUp') && list.length) {
        e.preventDefault();
        if (!open) { render(); return; }
        act = (act + (e.key === 'ArrowDown' ? 1 : -1) + list.length) % list.length;
        paint(false);
      } else if (e.key === 'Enter' && open && act >= 0) { e.preventDefault(); choose(act); }
      else if (e.key === 'Escape' && open) { e.preventDefault(); e.stopPropagation(); setOpen(false); }
    });
    q('.u429-dd').addEventListener('mousedown', function (e) { e.preventDefault(); });
    lb.addEventListener('pointermove', function (e) {
      var o = e.target.closest('.u429-o');
      if (!o) return;
      var i = Array.prototype.indexOf.call(lb.children, o);
      if (i !== act) { act = i; paint(false); }
    });
    lb.addEventListener('click', function (e) { var o = e.target.closest('.u429-o'); if (o) choose(Array.prototype.indexOf.call(lb.children, o)); });
    root.addEventListener('focusout', function (e) { if (!e.relatedTarget || !root.contains(e.relatedTarget)) setOpen(false); });
  };

  // ⌘K / Ctrl K goes to the search box that is on screen
  document.addEventListener('keydown', function (e) {
    if (!(e.metaKey || e.ctrlKey) || (e.key !== 'k' && e.key !== 'K')) return;
    var input = all.filter(function (x) { return x.offsetParent; })[0];
    if (input) { e.preventDefault(); input.focus({ preventScroll: true }); input.select(); }
  });
})();
