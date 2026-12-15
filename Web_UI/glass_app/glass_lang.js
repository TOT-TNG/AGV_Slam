/* Lucian UX/UI Prompt #267 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#267 */
/* Language switch with text swap, shared by every page. The page's own language code keeps doing the
   translating: the previous picker stays in the DOM (hidden) and its options are clicked from here. */
(function () {
  var old = document.getElementById('lang-picker');
  if (!old) return;
  var FLAG = {
    vi: '<svg viewBox="0 0 18 12" aria-hidden="true"><rect width="18" height="12" fill="#DA251D"/><path fill="#FFDD00" d="m9 2.2 .86 2.64h2.78L10.39 6.47l.86 2.64L9 7.48 6.75 9.11l.86-2.64-2.25-1.63h2.78z"/></svg>',
    en: '<svg viewBox="0 0 18 12" aria-hidden="true"><rect width="18" height="12" fill="#012169"/><path stroke="#fff" stroke-width="2.4" d="m0 0 18 12M18 0 0 12"/><path stroke="#C8102E" stroke-width="1" d="m0 0 18 12M18 0 0 12"/><path stroke="#fff" stroke-width="4" d="M9 0v12M0 6h18"/><path stroke="#C8102E" stroke-width="2.4" d="M9 0v12M0 6h18"/></svg>'
  };
  var L = [{ code: 'vi', name: 'Tiếng Việt' }, { code: 'en', name: 'English' }];
  var root = document.createElement('div');
  root.className = 'u267';
  root.innerHTML = '<button type="button" class="u267-gb" aria-haspopup="listbox" aria-expanded="false"><svg viewBox="0 0 14 14" aria-hidden="true"><circle cx="7" cy="7" r="5.5" fill="none" stroke="currentColor" stroke-width="1.3"/><path d="M1.5 7h11M7 1.5c1.8 1.6 1.8 9.4 0 11M7 1.5c-1.8 1.6-1.8 9.4 0 11" fill="none" stroke="currentColor" stroke-width="1.3"/></svg><span class="u267-cd">VI</span></button><div class="u267-dd" role="listbox"></div>';
  old.parentNode.insertBefore(root, old);
  old.style.display = 'none';
  var gb = root.querySelector('.u267-gb'), dd = root.querySelector('.u267-dd'), cd = root.querySelector('.u267-cd');
  var rm = window.matchMedia('(prefers-reduced-motion: reduce)');
  var busy = false;
  function current() {
    var o = old.querySelector('.u448-o[aria-selected="true"]');
    return o ? o.dataset.code : (new URLSearchParams(location.search).get('lang') === 'en' ? 'en' : 'vi');
  }
  var O = L.map(function (l) {
    var b = document.createElement('button');
    b.type = 'button'; b.className = 'u267-op'; b.lang = l.code; b.dataset.code = l.code; b.setAttribute('role', 'option');
    b.innerHTML = '<em aria-hidden="true">' + FLAG[l.code] + '</em><span></span><svg viewBox="0 0 14 14" aria-hidden="true"><path d="M2.5 7.5l3 3 6-6.5" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>';
    b.querySelector('span').textContent = l.name;
    b.addEventListener('click', function () { pick(l.code); });
    dd.appendChild(b);
    return b;
  });
  function mark(code) {
    O.forEach(function (b) { b.classList.toggle('is-on', b.dataset.code === code); b.setAttribute('aria-selected', b.dataset.code === code); });
    cd.textContent = code.toUpperCase();
    var name = L.filter(function (l) { return l.code === code; })[0].name;
    gb.setAttribute('aria-label', (code === 'en' ? 'Language: ' : 'Ngôn ngữ: ') + name);
    dd.setAttribute('aria-label', code === 'en' ? 'Choose language' : 'Chọn ngôn ngữ');
  }
  function setOpen(v) {
    if (v) mark(current());
    root.classList.toggle('is-open', v);
    gb.setAttribute('aria-expanded', v);
    if (!v) return;
    dd.style.left = dd.style.right = '';   // where the header wraps (phones) the button sits on the left: open the other way
    if (root.getBoundingClientRect().right - dd.offsetWidth < 8) { dd.style.right = 'auto'; dd.style.left = '0'; }
  }

  /* ── the swap: slide the words up and out, change them, slide the new ones in ── */
  var SKIP = 'svg,script,style,select,textarea,pre,.u267,.u448,.material-symbols-outlined,#log-terminal,#toast,.agv-pill,.sid,.when,.route,.op';
  function targets() {
    var walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT), found = [], range = document.createRange();
    for (var n = walker.nextNode(); n; n = walker.nextNode()) {
      var p = n.parentElement;
      if (!p || !/\p{L}/u.test(n.nodeValue) || p.closest(SKIP)) continue;
      if (p.checkVisibility && !p.checkVisibility({ checkOpacity: true, checkVisibilityCSS: true })) continue;
      range.selectNodeContents(n);
      var lines = range.getClientRects(), r = range.getBoundingClientRect();
      if (!r.width || r.bottom < 0 || r.top > innerHeight || r.right < 0 || r.left > innerWidth) continue;
      var alone = p.childNodes.length === 1;
      if (lines.length > 1 && !alone) continue;                        // a wrapped sentence with bold parts: just change it
      found.push({ node: n, parent: p, alone: alone, row: Math.min(5, Math.max(0, Math.floor(r.top / innerHeight * 6))) });
    }
    return found;
  }
  function mask(t) {
    // a whole block of its own can move by itself; anything sharing its box with an icon gets a mask
    var cs = getComputedStyle(t.parent);
    var plain = cs.backgroundColor === 'rgba(0, 0, 0, 0)' && cs.backgroundImage === 'none' && cs.borderTopWidth === '0px' && cs.boxShadow === 'none';
    if (t.alone && plain && cs.display !== 'inline') return t.parent;
    var w = document.createElement('u267-w'), s = t.node.nodeValue;
    if (/^\s/.test(s) && t.node.previousSibling) w.className = 'sp-l';
    if (/\s$/.test(s) && t.node.nextSibling) w.classList.add('sp-r');
    t.parent.insertBefore(w, t.node);
    w.appendChild(t.node);
    return w;
  }
  function unmask(els) {
    els.forEach(function (w) {
      if (w.tagName !== 'U267-W' || !w.parentNode) return;
      while (w.firstChild) w.parentNode.insertBefore(w.firstChild, w);
      w.remove();
    });
  }
  // the clip moves against the slide, so it behaves like the original's overflow:hidden window
  var OUT = [{ transform: 'translateY(0)', clipPath: 'inset(0 0 0 0)', opacity: 1 }, { transform: 'translateY(-100%)', clipPath: 'inset(100% 0 0 0)', opacity: 0 }];
  var IN = [{ transform: 'translateY(100%)', clipPath: 'inset(0 0 100% 0)', opacity: 0 }, { transform: 'translateY(0)', clipPath: 'inset(0 0 0 0)', opacity: 1 }];
  function buttons() { return Array.prototype.filter.call(document.querySelectorAll('button, .chip, .btn, .ag-btn, .jr-btn'), function (b) { return b.offsetWidth && !b.closest('.u267, .u448'); }); }
  function apply(code) { var o = old.querySelector('.u448-o[data-code="' + code + '"]'); if (code === 'vi' && window.glassI18n) window.glassI18n.setLang(code); if (o) o.click(); if (window.glassI18n) window.glassI18n.setLang(code); mark(code); }

  function swap(code) {
    busy = true;
    var els = targets().map(function (t) { return { el: mask(t), row: t.row }; });
    var anims = els.map(function (x) { return x.el.animate(OUT, { duration: 260, delay: x.row * 45, easing: 'ease-in', fill: 'forwards' }); });
    setTimeout(function () {
      var before = buttons().map(function (b) { return [b, b.offsetWidth]; });
      anims.forEach(function (a) { a.cancel(); });
      unmask(els.map(function (x) { return x.el; }));
      apply(code);
      // collect again: the page may have rebuilt parts of itself while translating
      var next = targets().map(function (t) { return { el: mask(t), row: t.row }; });
      next.forEach(function (x) { x.el.animate(IN, { duration: 380, delay: x.row * 45, easing: 'cubic-bezier(.2,.9,.3,1.2)', fill: 'backwards' }); });
      before.forEach(function (p) {
        var b = p[0], w0 = p[1], w1 = b.offsetWidth;
        if (b.isConnected && w1 && Math.abs(w1 - w0) > 1) b.animate([{ width: w0 + 'px' }, { width: w1 + 'px' }], { duration: 350, easing: 'cubic-bezier(.3,1.3,.5,1)' });
      });
      setTimeout(function () { unmask(next.map(function (x) { return x.el; })); mark(code); busy = false; }, 5 * 45 + 400);
    }, 5 * 45 + 260);
  }
  function pick(code) {
    setOpen(false);
    gb.focus({ preventScroll: true });
    if (busy || code === current()) return;
    if (rm.matches || !document.body.animate) { apply(code); return; }
    swap(code);
  }

  gb.addEventListener('click', function () { setOpen(!root.classList.contains('is-open')); });
  root.addEventListener('keydown', function (e) {
    var open = root.classList.contains('is-open');
    if (e.key === 'Escape' && open) { e.preventDefault(); e.stopPropagation(); setOpen(false); gb.focus(); }
    else if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
      e.preventDefault();
      if (!open) setOpen(true);
      var i = O.indexOf(document.activeElement);
      if (i < 0) i = O.findIndex(function (b) { return b.dataset.code === current(); });
      else i = (i + (e.key === 'ArrowDown' ? 1 : -1) + O.length) % O.length;
      requestAnimationFrame(function () { O[i].focus(); });
    } else if (e.key === 'Tab') setOpen(false);
  });
  document.addEventListener('pointerdown', function (e) { if (!root.contains(e.target)) setOpen(false); }, true);
  mark(current());
})();
