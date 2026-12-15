/* Login page "TOT ACS". Built into <main id="tot-login-root"> whenever Dash renders the login route. */
(function () {
    'use strict';
    const TEMPLATE = String.raw`
<div class="split-card">
        <section class="tl-left" id="left-panel">
            <img id="agv-image" class="agv-image" src="/assets/login_night.jpg" alt="AGV Robot Control System">
        </section>

        <svg class="s-curve-svg" viewBox="0 0 1120 640" preserveAspectRatio="none" aria-hidden="true">
            <defs>
                <linearGradient id="right-panel-grad" x1="0%" y1="0%" x2="100%" y2="100%">
                    <stop offset="0%" style="stop-color: var(--right-bg-1);" />
                    <stop offset="52%" style="stop-color: var(--right-bg-2);" />
                    <stop offset="100%" style="stop-color: var(--right-bg-3);" />
                </linearGradient>
                <linearGradient id="divider-edge-grad" x1="0%" y1="0%" x2="0%" y2="100%">
                    <stop offset="0%" style="stop-color: var(--edge-1);" />
                    <stop offset="50%" style="stop-color: var(--edge-2);" />
                    <stop offset="100%" style="stop-color: var(--edge-3);" />
                </linearGradient>
            </defs>
            <path class="s-curve-fill" d="M 510,0 C 618,155 628,255 578,345 C 528,435 512,530 568,640 L 1120,640 L 1120,0 Z"></path>
            <path class="s-curve-edge" d="M 510,0 C 618,155 628,255 578,345 C 528,435 512,530 568,640"></path>
        </svg>

        <svg class="mobile-curve-svg" viewBox="0 0 500 28" preserveAspectRatio="none" aria-hidden="true">
            <path class="s-curve-fill" d="M 0,12 C 150,28 340,-2 500,14 L 500,28 L 0,28 Z"></path>
        </svg>
        <section class="tl-right">
            <div class="top-controls">
                <!-- Lucian UX/UI Prompt #448 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#448 -->
                <div id="lang-picker" class="u448">
                    <button type="button" class="u448-b" aria-haspopup="listbox" aria-expanded="false" aria-controls="u448-list">
                        <span class="u448-g" aria-hidden="true"><svg viewBox="0 0 22 22"><defs><clipPath id="u448-clip"><circle cx="11" cy="11" r="8.6"/></clipPath></defs><circle cx="11" cy="11" r="8.6"/><g clip-path="url(#u448-clip)"><g class="mer"><path d="M-13 2.4c-4.2 2.6-4.2 14.6 0 17.2M-13 2.4c4.2 2.6 4.2 14.6 0 17.2M-5 2.4c-4.2 2.6-4.2 14.6 0 17.2M-5 2.4c4.2 2.6 4.2 14.6 0 17.2M3 2.4c-4.2 2.6-4.2 14.6 0 17.2M3 2.4c4.2 2.6 4.2 14.6 0 17.2M11 2.4c-4.2 2.6-4.2 14.6 0 17.2M11 2.4c4.2 2.6 4.2 14.6 0 17.2M19 2.4c-4.2 2.6-4.2 14.6 0 17.2M19 2.4c4.2 2.6 4.2 14.6 0 17.2M27 2.4c-4.2 2.6-4.2 14.6 0 17.2M27 2.4c4.2 2.6 4.2 14.6 0 17.2"/></g><path d="M2.6 8.2h16.8M2.6 13.8h16.8"/></g></svg></span>
                        <span class="u448-lb"><span lang="vi">Tiếng Việt</span></span>
                        <svg class="u448-cv" viewBox="0 0 12 12" aria-hidden="true"><path d="M3 4.6 6 7.6l3-3"/></svg>
                    </button>
                    <ul id="u448-list" class="u448-p" role="listbox" aria-label="Ngôn ngữ" tabindex="-1">
                        <li id="u448-vi" class="u448-o" role="option" lang="vi" data-code="vi" aria-selected="true" style="--i:0"><span>Tiếng Việt</span><em>VI</em><svg viewBox="0 0 16 16" aria-hidden="true"><path d="M3.5 8.5l3 3 6-6.5"/></svg></li>
                        <li id="u448-en" class="u448-o" role="option" lang="en" data-code="en" aria-selected="false" style="--i:1"><span>English</span><em>EN</em><svg viewBox="0 0 16 16" aria-hidden="true"><path d="M3.5 8.5l3 3 6-6.5"/></svg></li>
                    </ul>
                    <p class="u448-live" role="status"></p>
                </div>
                <!-- Lucian UX/UI Prompt #021 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#021 -->
                <div id="sky-switch" class="u021 is-night">
                    <button type="button" id="theme-toggle" class="u021-sw" role="switch" aria-checked="true" aria-label="Chế độ ban đêm">
                        <span class="u021-halo" aria-hidden="true"><i></i><i></i><i></i></span>
                        <span class="u021-stars" aria-hidden="true">
                            <i style="left:30px;top:20px"></i><i style="left:58px;top:56px;animation-delay:-.6s;width:3px;height:3px"></i><i style="left:86px;top:26px;animation-delay:-1.2s"></i><i style="left:44px;top:72px;animation-delay:-1.8s;width:3px;height:3px"></i><i style="left:110px;top:60px;animation-delay:-.9s;width:2px;height:2px"></i><i style="left:20px;top:46px;animation-delay:-1.5s;width:2px;height:2px"></i>
                        </span>
                        <span class="u021-clouds" aria-hidden="true"><i></i><i></i></span>
                        <span class="u021-knob" aria-hidden="true"><span class="u021-moon"><i></i><i></i><i></i></span></span>
                    </button>
                </div>
            </div>

            <div class="form-wrapper">
                <h1 id="ui-heading" class="form-heading">Hệ thống điều khiển AGV</h1>
                <p id="ui-subtitle" class="form-subtitle">Kết nối tự động hóa thông minh</p>

                <!-- Lucian UX/UI Prompt #403 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#403 -->
                <div class="u403">
                    <form id="login-form" class="u403-form" novalidate>
                        <div class="u403-f">
                            <input id="username" name="username" type="text" class="u403-in" autocomplete="username" spellcheck="false" required>
                            <label id="ui-user-label" for="username">Tên đăng nhập</label>
                        </div>
                        <div class="u403-f u403-pw">
                            <input id="password" name="password" type="password" class="u403-in" autocomplete="current-password" required>
                            <label id="ui-pass-label" for="password">Mật khẩu</label>
                            <button type="button" id="toggle-pw" class="u403-eye" aria-label="Hiện mật khẩu" aria-pressed="false">
                                <svg viewBox="0 0 20 20" aria-hidden="true"><g class="lid"><path d="M2 10s3-5.2 8-5.2S18 10 18 10s-3 5.2-8 5.2S2 10 2 10z"/><circle cx="10" cy="10" r="2.4"/></g><g class="lash"><path d="M3 10.4c2 2.4 4.4 3.4 7 3.4s5-1 7-3.4M6 13l-1 1.6M10 14v1.8M14 13l1 1.6"/></g></svg>
                            </button>
                        </div>
                        <p id="form-error" class="u403-msg" aria-live="polite"></p>
                        <button type="submit" id="submit-btn" class="u403-go"><span id="btn-label">Đăng nhập</span><i aria-hidden="true"></i><svg viewBox="0 0 22 22" aria-hidden="true"><path d="M5.5 11.5l4 4L17 7.5"/></svg></button>
                    </form>
                    <p id="form-live" class="u403-live" role="status"></p>
                </div>
            </div>

            <footer class="panel-footer">
                <p id="ui-copyright">© Bản quyền thuộc TOT-TNG</p>
                <p>
                    <span id="ui-contact">Liên hệ:</span>
                    <a href="https://tot360.com.vn" target="_blank" rel="noopener noreferrer" class="footer-link">tot360.com.vn</a>
                </p>
            </footer>
        </section>
    </div>
`;

    function mount(page) {
        page.className = 'tl tl-page';
        page.innerHTML = TEMPLATE;
        const $id = (id) => page.querySelector('#' + id);

            /* --------------------------------------------------------------------
               1. INTERNATIONALIZATION (VI / EN) & THEME STATE
               -------------------------------------------------------------------- */
            const I18N = {
                vi: {
                    heading: 'Hệ thống điều khiển AGV',
                    subtitle: 'Kết nối tự động hóa thông minh',
                    userLabel: 'Tên đăng nhập',
                    passLabel: 'Mật khẩu',
                    submit: 'Đăng nhập',
                    loading: 'Đang xác thực...',
                    success: 'Đăng nhập thành công ✓',
                    copyright: '© Bản quyền thuộc TOT-TNG',
                    contact: 'Liên hệ:',
                    nightMode: 'Chế độ ban đêm',
                    language: 'Ngôn ngữ',
                    welcome: 'Đăng nhập thành công',
                    errWrong: 'Sai tên đăng nhập hoặc mật khẩu.',
                    errUser: 'Vui lòng nhập tên đăng nhập.',
                    errPass: 'Vui lòng nhập mật khẩu.',
                    showPw: 'Hiện mật khẩu',
                    hidePw: 'Ẩn mật khẩu',
                    errServer: 'Không kết nối được máy chủ.',
                },
                en: {
                    heading: 'AGV Control System',
                    subtitle: 'Smart Automation Connectivity',
                    userLabel: 'Username',
                    passLabel: 'Password',
                    submit: 'Sign In',
                    loading: 'Authenticating...',
                    success: 'Login Successful ✓',
                    copyright: '© Copyright TOT-TNG',
                    contact: 'Contact:',
                    nightMode: 'Night mode',
                    language: 'Language',
                    welcome: 'Login Successful',
                    errWrong: 'Incorrect username or password.',
                    errUser: 'Please enter your username.',
                    errPass: 'Please enter your password.',
                    showPw: 'Show password',
                    hidePw: 'Hide password',
                    errServer: 'Cannot reach the server.',
                }
            };

            const THEME_IMAGES = { night: '/assets/login_night.jpg', day: '/assets/login_day.jpg' };

            function read(key) {
                try { return localStorage.getItem(key); } catch (e) { return null; }
            }
            function write(key, value) {
                try { localStorage.setItem(key, value); } catch (e) {}
            }

            // "lang-store" is the app-wide language (dcc.Store with storage_type="local")
            let storedLang = null;
            try { storedLang = JSON.parse(read('lang-store')); } catch (e) {}
            let currentLang = storedLang === 'en' ? 'en' : 'vi';
            let currentTheme = read('totLoginTheme') === 'day' ? 'day' : 'night';
            let errorKey = '';

            // Preload both pictures so switching theme does not flash
            Object.values(THEME_IMAGES).forEach((src) => { new Image().src = src; });
            const themeToggleBtn = $id('theme-toggle');

            function updateLanguage(lang) {
                currentLang = lang;
                const t = I18N[lang];
                page.lang = lang;
                showLanguage(lang, false);

                $id('ui-heading').textContent = t.heading;
                $id('ui-subtitle').textContent = t.subtitle;
                $id('ui-user-label').textContent = t.userLabel;
                $id('ui-pass-label').textContent = t.passLabel;
                $id('ui-copyright').textContent = t.copyright;
                $id('ui-contact').textContent = t.contact;
                $id('form-error').textContent = errorKey ? t[errorKey] : '';

                themeToggleBtn.setAttribute('aria-label', t.nightMode);
                themeToggleBtn.setAttribute('aria-checked', String(currentTheme === 'night'));
                $id('sky-switch').classList.toggle('is-night', currentTheme === 'night');

                $id('btn-label').textContent = t.submit;
                const eyeBtn = $id('toggle-pw');
                eyeBtn.setAttribute('aria-label', eyeBtn.getAttribute('aria-pressed') === 'true' ? t.hidePw : t.showPw);
            }

            /* ---- Language picker (.u448) ---- */
            const picker = $id('lang-picker');
            const pickBtn = picker.querySelector('.u448-b');
            const list = picker.querySelector('.u448-p');
            const label = picker.querySelector('.u448-lb');
            const globe = picker.querySelector('.u448-g');
            const options = [...picker.querySelectorAll('.u448-o')];
            let active = 0;

            function fitLabel() {
                const span = label.querySelector('span:not(.is-out)');
                if (span) label.style.width = span.offsetWidth + 'px';
                picker.style.setProperty('--bw', pickBtn.offsetWidth + 'px');
            }

            // Shows the chosen language on the button and in the list; no-op when unchanged
            function showLanguage(lang, animate) {
                const option = options.find((o) => o.dataset.code === lang);
                options.forEach((o) => o.setAttribute('aria-selected', String(o === option)));
                list.setAttribute('aria-label', I18N[lang].language);
                label.querySelectorAll('.is-out').forEach((s) => { if (animate) s.remove(); });
                const old = label.querySelector('span:not(.is-out)');
                if (old.lang !== lang) {
                    const name = option.querySelector('span').textContent;
                    if (animate) {
                        const next = document.createElement('span');
                        next.textContent = name;
                        next.lang = lang;
                        next.className = 'is-in';
                        old.classList.add('is-out');
                        label.appendChild(next);
                        setTimeout(() => old.remove(), 420);
                    } else {
                        old.textContent = name;
                        old.lang = lang;
                    }
                }
                fitLabel();
            }

            function setActive(k) {
                active = (k + options.length) % options.length;
                options.forEach((o, n) => o.classList.toggle('is-act', n === active));
                list.setAttribute('aria-activedescendant', options[active].id);
            }

            function openList() {
                picker.classList.add('is-open');
                pickBtn.setAttribute('aria-expanded', 'true');
                setActive(options.findIndex((o) => o.dataset.code === currentLang));
                list.focus({ preventScroll: true });
            }

            function closeList(returnFocus) {
                picker.classList.remove('is-open');
                pickBtn.setAttribute('aria-expanded', 'false');
                options.forEach((o) => o.classList.remove('is-act'));
                if (returnFocus) pickBtn.focus({ preventScroll: true });
            }

            function pickLanguage(k) {
                const lang = options[k].dataset.code;
                closeList(true);
                if (lang === currentLang) return;
                showLanguage(lang, true);
                updateLanguage(lang);
                write('lang-store', JSON.stringify(lang));
                globe.classList.remove('is-spin');
                void globe.offsetWidth;
                globe.classList.add('is-spin');
                picker.querySelector('.u448-live').textContent =
                    I18N[lang].language + ': ' + options[k].querySelector('span').textContent;
            }

            pickBtn.addEventListener('click', () => {
                if (picker.classList.contains('is-open')) closeList(); else openList();
            });
            pickBtn.addEventListener('keydown', (e) => {
                if (e.key === 'ArrowDown' || e.key === 'ArrowUp') { e.preventDefault(); openList(); }
            });
            options.forEach((o, k) => {
                o.addEventListener('click', () => pickLanguage(k));
                o.addEventListener('pointerenter', () => { if (picker.classList.contains('is-open')) setActive(k); });
            });
            list.addEventListener('keydown', (e) => {
                if (e.key === 'ArrowDown') { e.preventDefault(); setActive(active + 1); }
                else if (e.key === 'ArrowUp') { e.preventDefault(); setActive(active - 1); }
                else if (e.key === 'Home') { e.preventDefault(); setActive(0); }
                else if (e.key === 'End') { e.preventDefault(); setActive(options.length - 1); }
                else if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); pickLanguage(active); }
                else if (e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); closeList(true); }
                else if (e.key === 'Tab') closeList();
            });
            page.addEventListener('pointerdown', (e) => {
                if (picker.classList.contains('is-open') && !picker.contains(e.target)) closeList();
            }, true);

            function applyTheme(theme) {
                currentTheme = theme;
                page.setAttribute('data-theme', theme);
                $id('agv-image').src = THEME_IMAGES[theme];
                updateLanguage(currentLang);
            }

            themeToggleBtn.addEventListener('click', () => {
                applyTheme(currentTheme === 'night' ? 'day' : 'night');
                write('totLoginTheme', currentTheme);
            });

            /* --------------------------------------------------------------------
               2. PASSWORD VISIBILITY TOGGLE
               -------------------------------------------------------------------- */
            const pwInput = $id('password');
            const togglePwBtn = $id('toggle-pw');

            togglePwBtn.addEventListener('click', () => {
                const show = togglePwBtn.getAttribute('aria-pressed') !== 'true';
                togglePwBtn.setAttribute('aria-pressed', String(show));
                pwInput.type = show ? 'text' : 'password';
                updateLanguage(currentLang);
            });

            /* --------------------------------------------------------------------
               4. SIGN-IN ELEMENT (.u403)
               -------------------------------------------------------------------- */
            const loginForm = $id('login-form');
            const root = loginForm.parentElement;
            const fields = [...root.querySelectorAll('.u403-f')];
            const userInput = $id('username');
            const inputs = [userInput, pwInput];
            const go = $id('submit-btn');
            const msg = $id('form-error');
            const live = $id('form-live');
            const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

            function sync() {
                fields.forEach((f, k) => f.classList.toggle('is-up', f.classList.contains('is-f') || !!inputs[k].value));
            }

            root.addEventListener('pointerdown', (e) => {
                fields.forEach((f) => f.classList.toggle('is-f', f.contains(e.target)));
                sync();
            });

            inputs.forEach((input, k) => {
                input.addEventListener('focus', () => { fields[k].classList.add('is-f'); sync(); });
                input.addEventListener('blur', () => { fields[k].classList.remove('is-f'); sync(); });
                input.addEventListener('input', () => {
                    if (fields[k].classList.contains('is-err')) {
                        fields[k].classList.remove('is-err');
                        msg.classList.remove('is-on');
                        input.removeAttribute('aria-invalid');
                        errorKey = '';
                    }
                    sync();
                });
            });

            function fail(k, key) {
                const field = fields[k];
                const input = inputs[k];
                errorKey = key;
                field.classList.remove('is-shake');
                void field.offsetWidth;
                field.classList.add('is-err', 'is-shake');
                input.setAttribute('aria-invalid', 'true');
                input.setAttribute('aria-describedby', 'form-error');
                msg.textContent = I18N[currentLang][key];
                msg.classList.add('is-on');
                live.textContent = '';
                input.focus({ preventScroll: true });
            }

            /* ---- Roll transition: card -> wheel -> rolls left -> opens into the real sidebar ---- */
            const card = page.querySelector('.split-card');
            const HOME = '/app/home.html';

            // the app itself is a set of static pages (Web_UI/glass_app): hand over the language and theme, then load it
            function openHome() {
                try {
                    localStorage.setItem('glassLang', currentLang);
                    localStorage.setItem('glassTheme', currentTheme);
                } catch (e) {}
                window.location.assign(HOME);
            }

            // the home page is rendered by a Dash callback, so wait until its sidebar exists
            function waitForSidebar(timeout) {
                return new Promise((resolve) => {
                    const t0 = Date.now();
                    (function check() {
                        const side = document.querySelector('.sidebar');
                        if (side || Date.now() - t0 > timeout) resolve(side);
                        else setTimeout(check, 40);
                    })();
                });
            }

            async function rollTransition() {
                if (reduced || !card.animate) { openHome(); return; }

                const rect = card.getBoundingClientRect();
                const make = (className) => {
                    const el = document.createElement('div');
                    el.className = className;
                    el.setAttribute('data-theme', currentTheme);
                    el.setAttribute('aria-hidden', 'true');
                    el.inert = true;
                    return el;
                };
                const cover = make('tot-cover tl');   // hides the page swap underneath
                const roll = make('tot-roll tl');
                const copy = card.cloneNode(true);
                copy.querySelectorAll('[id]').forEach((el) => el.removeAttribute('id'));
                copy.style.width = rect.width + 'px';
                copy.style.height = rect.height + 'px';
                const wheel = document.createElement('div');
                wheel.className = 'tot-wheel';
                wheel.innerHTML = '<img src="/assets/icon.png" alt="">';
                roll.append(copy, wheel);

                const box = (left, top, width, height, radius) =>
                    ({ left: left + 'px', top: top + 'px', width: width + 'px', height: height + 'px', borderRadius: radius + 'px' });
                const run = (el, frames, duration, easing, delay = 0) =>
                    el.animate(frames, { duration, easing, delay, fill: 'both' }).finished;
                const SIZE = 150, R = SIZE / 2;
                const fromX = rect.left + rect.width / 2;
                const toX = 115;                       // middle of the 230px sidebar
                const cy = Math.min(rect.top + rect.height / 2, window.innerHeight / 2);
                const gathered = box(fromX - R, cy - R, SIZE, SIZE, R);
                const arrived = box(toX - R, cy - R, SIZE, SIZE, R);
                Object.assign(roll.style, box(rect.left, rect.top, rect.width, rect.height, 24));
                document.body.append(cover, roll);

                let navigated = false;
                try {
                    // 1. the whole screen gathers into a wheel
                    const gatherEase = 'cubic-bezier(.65,0,.3,1)';
                    await Promise.all([
                        run(roll, [box(rect.left, rect.top, rect.width, rect.height, 24), gathered], 620, gatherEase),
                        run(copy, [{ transform: 'translate(-50%,-50%) scale(1)', opacity: 1 },
                                   { opacity: 1, offset: .65 },
                                   { transform: `translate(-50%,-50%) scale(${SIZE / rect.width})`, opacity: 0 }], 620, gatherEase),
                        run(wheel, [{ opacity: 0, transform: 'scale(1.6)' }, { opacity: 1, transform: 'scale(1)' }], 300, 'ease-out', 320),
                    ]);

                    openHome();
                    navigated = true;

                    // 2. it rolls to the left; whole turns so the logo lands upright
                    const turns = Math.max(1, Math.round((fromX - toX) / (2 * Math.PI * R)));
                    const rollEase = 'cubic-bezier(.55,.05,.35,1)';
                    await Promise.all([
                        run(roll, [gathered, arrived], 760, rollEase),
                        run(wheel, [{ opacity: 1, transform: 'rotate(0deg)' }, { opacity: 1, transform: `rotate(${-360 * turns}deg)` }], 760, rollEase),
                    ]);

                    // keep turning if the server is still building the home page
                    const idle = wheel.animate([{ opacity: 1, transform: 'rotate(0deg)' }, { opacity: 1, transform: 'rotate(-360deg)' }],
                                               { duration: 1100, iterations: Infinity });
                    const side = await waitForSidebar(8000);
                    idle.cancel();
                    if (!side) return;

                    // 3. it opens up into the side menu
                    const width = side.getBoundingClientRect().width;
                    const color = currentTheme === 'day' ? '#1b2a48' : getComputedStyle(cover).getPropertyValue('--right-bg-1').trim();
                    await Promise.all([
                        run(roll, [{ ...arrived, backgroundColor: color }, { ...box(0, 0, width, window.innerHeight, 0), backgroundColor: color }], 520, 'cubic-bezier(.75,0,.2,1)'),
                        run(wheel, [{ opacity: 1, transform: 'scale(1)' }, { opacity: 0, transform: 'scale(.4)' }], 260, 'ease-in'),
                    ]);

                    document.body.classList.add('tot-enter');
                    setTimeout(() => document.body.classList.remove('tot-enter'), 1200);
                    await Promise.all([
                        run(cover, [{ opacity: 1 }, { opacity: 0 }], 300, 'ease'),
                        run(roll, [{ opacity: 1 }, { opacity: 0 }], 300, 'ease'),
                    ]);
                } finally {
                    if (!navigated) openHome();
                    cover.remove();
                    roll.remove();
                }
            }

            loginForm.addEventListener('submit', (e) => {
                e.preventDefault();
                if (go.classList.contains('is-busy') || go.classList.contains('is-ok')) return;
                fields.forEach((f) => f.classList.remove('is-f', 'is-err'));
                inputs.forEach((i) => i.removeAttribute('aria-invalid'));
                msg.classList.remove('is-on');
                errorKey = '';
                sync();

                if (!userInput.value.trim()) return fail(0, 'errUser');
                if (!pwInput.value) return fail(1, 'errPass');

                go.classList.add('is-busy');
                go.setAttribute('aria-busy', 'true');
                live.textContent = I18N[currentLang].loading;

                const request = fetch('/auth/login', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({ username: userInput.value, password: pwInput.value }),
                }).then((r) => { if (!r.ok) throw new Error(r.status); return r.json(); })
                  .catch(() => null);
                const minimum = new Promise((resolve) => setTimeout(resolve, reduced ? 200 : 650));

                Promise.all([request, minimum]).then(([result]) => {
                    go.classList.remove('is-busy');
                    go.removeAttribute('aria-busy');
                    if (!result) return fail(1, 'errServer');
                    if (!result.ok) return fail(1, 'errWrong');
                    go.classList.add('is-ok');
                    live.textContent = I18N[currentLang].success;
                    setTimeout(rollTransition, reduced ? 200 : 550);
                });
            });
            applyTheme(currentTheme);
    }

    new MutationObserver(() => {
        const page = document.getElementById('tot-login-root');
        if (page && !page.dataset.mounted) {
            page.dataset.mounted = '1';
            mount(page);
        }
    }).observe(document.documentElement, { childList: true, subtree: true });
})();
