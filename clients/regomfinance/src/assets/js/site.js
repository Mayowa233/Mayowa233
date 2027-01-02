(() => {
  const $ = (s, r = document) => r.querySelector(s); const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const calm = matchMedia('(prefers-reduced-motion: reduce)').matches; const mouse = matchMedia('(hover:hover) and (pointer:fine)').matches;
  const money = (n) => '₦' + Math.round(n).toLocaleString('en-NG');
  const roll = (el) => { let now = null; let raf; return (to) => { cancelAnimationFrame(raf); const from = now ?? to; const t0 = performance.now(); const f = (t) => { const k = calm ? 1 : Math.min(1, Math.max(0, (t - t0) / 600)); now = from + (to - from) * (1 - (1 - k) ** 4); el.textContent = money(now); if (k < 1) raf = requestAnimationFrame(f); }; f(t0); }; };
  const due = (P, n, r, flat) => (flat ? P / n + P * r : r ? (P * r) / (1 - (1 + r) ** -n) : P / n);
  const fillBar = (i) => i.style.setProperty('--p', ((i.value - i.min) / (i.max - i.min)) * 100 + '%');

  /* smooth wheel scrolling */
  let lenis; if (mouse && !calm && window.Lenis) { lenis = new Lenis({ lerp: 0.12, anchors: { offset: -96 } }); const f = (t) => { lenis.raf(t); requestAnimationFrame(f); }; requestAnimationFrame(f); }

  /* reveal on arrival; anything already passed is shown too */
  const rv = $$('.rv');
  if (calm || !('IntersectionObserver' in window)) rv.forEach((e) => e.classList.add('in'));
  else { const io = new IntersectionObserver((l) => l.forEach((e) => { if (e.isIntersecting || e.boundingClientRect.top < 0) { e.target.classList.add('in'); io.unobserve(e.target); } }), { rootMargin: '0px 0px -7% 0px' }); rv.forEach((e) => io.observe(e)); }

  /* silk ribbon */
  $$('[data-silk]').forEach((c) => { const shape = +c.dataset.silk; const small = innerWidth < 940; const r = window.Ribbon && Ribbon(c, { shape, still: calm, t: shape ? 14 : 9, y: shape ? (small ? -1.02 : -0.98) : small ? 0.2 : -0.2 }); if (r) requestAnimationFrame(() => c.classList.add('on')); else c.remove(); });

  /* header */
  const top = $('.top'); const hs = () => top.classList.toggle('s', scrollY > 24); addEventListener('scroll', hs, { passive: true }); hs();
  const burger = $('.burger'); const menu = $('#menu');
  const setMenu = (o) => { burger.setAttribute('aria-expanded', o); document.body.style.overflow = o ? 'hidden' : ''; $$('main,footer,.close').forEach((e) => { e.inert = o; }); if (o) { menu.hidden = false; menu.offsetWidth; menu.classList.add('open'); } else { menu.classList.remove('open'); setTimeout(() => { if (!menu.classList.contains('open')) menu.hidden = true; }, calm ? 0 : 360); } };
  burger.addEventListener('click', () => setMenu(burger.getAttribute('aria-expanded') !== 'true'));
  addEventListener('keydown', (e) => { if (e.key === 'Escape' && !menu.hidden) { setMenu(false); burger.focus(); } });
  matchMedia('(min-width:1061px)').addEventListener('change', (e) => { if (e.matches && !menu.hidden) setMenu(false); });
  addEventListener('pageshow', (e) => { if (e.persisted && !menu.hidden) setMenu(false); });

  /* segmented controls: the white thumb slides to the choice */
  $$('.seg').forEach((g) => { const put = () => { const l = $('input:checked', g).parentElement; g.style.setProperty('--x', l.offsetLeft + 'px'); g.style.setProperty('--w', l.offsetWidth + 'px'); }; g.addEventListener('change', put); new ResizeObserver(put).observe(g); document.fonts && document.fonts.ready.then(put); });

  /* hero card */
  $$('[data-lc]').forEach((c) => {
    const P = JSON.parse(c.dataset.lc); const k = (n) => $(`[data-k=${n}]`, c); const range = $('input', c); const pay = roll(k('pay')); const tabs = $$('.lc-tabs button', c); const pics = $$('.lc-pic img', c); let at = 0; let timer;
    const step = (v) => (v >= 1e6 ? 1e5 : v >= 2e5 ? 5e4 : 1e4);
    const val = () => { const p = P[at]; const v = p.min * (p.max / p.min) ** (range.value / 100); const s = step(v); return Math.min(p.max, Math.max(p.min, Math.round(v / s) * s)); };
    const show = () => { const p = P[at]; const a = val(); const m = due(a, p.m[2], 0.05); fillBar(range); k('amt').textContent = money(a); pay(p.every === 'week' ? (m * 12) / 52 : m); k('every').textContent = 'a ' + p.every; k('m').textContent = p.m[2] + ' months'; range.setAttribute('aria-valuetext', money(a)); };
    const go = (i) => { at = i; const p = P[i]; range.value = (Math.log(p.start / p.min) / Math.log(p.max / p.min)) * 100; tabs.forEach((t, j) => t.setAttribute('aria-pressed', j === i)); pics.forEach((x, j) => x.classList.toggle('on', j === i)); $('.lc-name', c).textContent = p.name; $('.round', c).href = '/apply/?for=' + p.id; show(); };
    const stop = () => { clearInterval(timer); timer = null; c.classList.remove('auto'); };
    tabs.forEach((t, i) => t.addEventListener('click', () => { stop(); go(i); })); range.addEventListener('input', () => { stop(); show(); }); c.addEventListener('focusin', stop); c.addEventListener('pointerenter', (e) => e.pointerType === 'mouse' && stop());
    const box = $('.lc-pic', c); let x0 = 0; let y0 = 0; box.addEventListener('touchstart', (e) => { x0 = e.touches[0].clientX; y0 = e.touches[0].clientY; }, { passive: true }); box.addEventListener('touchend', (e) => { const dx = e.changedTouches[0].clientX - x0; if (Math.abs(dx) > 36 && Math.abs(dx) > Math.abs(e.changedTouches[0].clientY - y0)) { stop(); go((at + (dx < 0 ? 1 : -1) + P.length) % P.length); } });
    go(0); if (!calm) { c.classList.add('auto'); timer = setInterval(() => document.hidden || go((at + 1) % P.length), 4600); }
  });

  /* repayment calendar */
  $$('[data-rh]').forEach((r) => {
    const cells = $$('.cal i', r); const cols = () => getComputedStyle($('.cal', r)).gridTemplateColumns.split(' ').length;
    const on = { daily: (d, w) => d !== 6, weekly: (d) => d === 4, monthly: (d, w) => d === 4 && w % 4 === 3, season: (d, w, n) => d === 4 && (w === n - 1 || w === n - 5 || w === n - 9) };
    const set = () => { const v = $('input:checked', r).value; const n = cols(); cells.forEach((c, i) => { const w = Math.floor(i / 7); const d = i % 7; const hit = w < n && on[v](d, w, n); c.style.setProperty('--d', w * 22 + d * 14); c.classList.toggle('on', hit); c.classList.toggle('end', hit && v === 'season'); }); $$('.rh-say>div', r).forEach((e) => { e.hidden = e.dataset.for !== v; }); };
    r.addEventListener('change', set); if (calm) set(); else new IntersectionObserver(([e], o) => { if (e.isIntersecting) { set(); o.disconnect(); } }, { threshold: 0.3 }).observe(r);
  });

  /* journey: the phone follows the step being read */
  $$('.jr').forEach((j) => { const li = $$('ol>li', j); const pg = $$('.pg', j); const io = new IntersectionObserver((l) => l.forEach((e) => { if (e.isIntersecting) { const i = li.indexOf(e.target); li.forEach((x, n) => x.classList.toggle('on', n === i)); pg.forEach((x, n) => x.classList.toggle('on', n === i)); } }), { rootMargin: '-48% 0px -48% 0px' }); li.forEach((x) => io.observe(x)); });

  /* loans filter */
  $$('[data-filter]').forEach((f) => f.addEventListener('change', (e) => { const v = e.target.value; $$('article', f).forEach((a) => { const on = v === 'all' || a.dataset.earn.split(' ').includes(v); a.classList.toggle('off', !on); a.classList.remove('show'); if (on) { a.offsetWidth; a.classList.add('show'); } }); lenis && lenis.resize(); }));

  /* a sentence that lights up as it is read */
  $$('[data-say]').forEach((p) => { const words = p.textContent.split(' '); p.innerHTML = `<span class="sr" style="opacity:1">${p.textContent}</span>` + words.map((w) => `<span aria-hidden="true">${w}</span>`).join(' '); const sp = $$('[aria-hidden]', p); const f = () => { const r = p.getBoundingClientRect(); const k = calm ? 1 : (innerHeight * 0.86 - r.top) / (r.height + innerHeight * 0.28); sp.forEach((s, i) => s.classList.toggle('lit', i / sp.length < k)); }; addEventListener('scroll', f, { passive: true }); f(); });

  /* calculator */
  $$('[data-calc]').forEach((f) => {
    const o = (k) => $(`[data-o=${k}]`, f); const big = roll(o('monthly'));
    const run = () => { const P = +f.amount.value; const n = +f.months.value; const m = due(P, n, +f.rate.value / 100, f.kind.value === 'flat'); const total = m * n; o('amount').textContent = money(P); o('months').textContent = n + (n === 1 ? ' month' : ' months'); o('rate').textContent = +f.rate.value + '%'; o('p').textContent = money(P); o('i').textContent = money(total - P); o('t').textContent = money(total); $('[data-bar=principal]', f).style.flexGrow = P; $('[data-bar=interest]', f).style.flexGrow = total - P; $$('input[type=range]', f).forEach(fillBar); big(m); };
    f.addEventListener('input', run); run();
  });

  /* application: three steps, then WhatsApp */
  const app = $('[data-apply]');
  if (app) {
    const sets = $$('fieldset', app); const meter = $$('.meter i'); let at = 0;
    const go = (n) => { at = n; sets.forEach((s, i) => s.classList.toggle('on', i === n)); meter.forEach((m, i) => m.classList.toggle('on', i <= n)); $('[data-loan]').hidden = app.for.value === 'Company support'; { const r = $('[name=for]:checked', app); $('small[data-range]', app).textContent = r && r.dataset.range ? `${r.value}: ${r.dataset.range}` : ''; } $('legend', sets[n]).focus({ preventScroll: true }); if (app.getBoundingClientRect().top < 72) app.scrollIntoView(); };
    const digits = () => app.amount.value.replace(/\D/g, '');
    const fail = (i, msg, el) => { $('.err', sets[i]).textContent = msg; $$('[aria-invalid]', app).forEach((e) => e.removeAttribute('aria-invalid')); if (el) { el.setAttribute('aria-invalid', 'true'); el.focus(); } return !msg; };
    const ok = (i) => {
      if (i === 0) return fail(0, app.for.value ? '' : 'Choose one to continue.');
      if (i === 1) { if (app.for.value !== 'Company support' && !+digits()) return fail(1, 'Enter the amount you need, for example 250,000.', app.amount); if (!app.purpose.value.trim()) return fail(1, 'Tell us briefly what it is for.', app.purpose); return fail(1, ''); }
      if (!app.elements.name.value.trim()) return fail(2, 'Enter your full name.', app.elements.name);
      if (!/^(\+?234|0)?[789]\d{9}$/.test(app.phone.value.replace(/[\s()-]/g, ''))) return fail(2, 'Enter a Nigerian mobile number, for example 0803 123 4567.', app.phone);
      return fail(2, '');
    };
    const want = new URLSearchParams(location.search).get('for'); const box = $$('[name=for]', app).find((r) => r.dataset.id === want); if (box) box.checked = true;
    app.amount.addEventListener('input', () => { const d = digits().slice(0, 12); app.amount.value = d ? (+d).toLocaleString('en-NG') : ''; });
    $$('[data-next]', app).forEach((b, i) => b.addEventListener('click', () => ok(i) && go(i + 1)));
    $$('[data-back]', app).forEach((b) => b.addEventListener('click', () => go(at - 1)));
    app.addEventListener('input', () => fail(at, ''));
    app.addEventListener('submit', (e) => {
      e.preventDefault(); if (at < 2) { if (ok(at)) go(at + 1); return; } if (!ok(2)) return;
      const loan = app.for.value !== 'Company support';
      const text = ['Hello Regom Finance,', loan ? `I would like to apply for: ${app.for.value}.` : 'I would like company support.', '', `Name: ${app.elements.name.value.trim()}`, `Phone: ${app.phone.value.trim()}`, app.area.value.trim() && `Area: ${app.area.value.trim()}`, loan && `Amount: ₦${app.amount.value}`, loan && `Time to repay: ${app.time.value}`, `What it is for: ${app.purpose.value.trim()}`].filter((x, i) => x || i === 2).join('\n');
      const url = 'https://wa.me/2349019988801?text=' + encodeURIComponent(text);
      sets.forEach((s) => s.classList.remove('on')); const d = $('.done', app); d.hidden = false; $('[data-wa]', d).href = url; d.focus();
      window.open(url, '_blank', 'noopener');
    });
  }

})();
