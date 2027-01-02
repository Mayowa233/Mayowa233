(() => {
  const $ = (s, r = document) => r.querySelector(s); const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;

  /* photos stand up when they come into view */
  const seen = $$('.rise,.arc');
  if (calm || !('IntersectionObserver' in window)) seen.forEach((e) => e.classList.add('in'));
  else { const io = new IntersectionObserver((l) => l.forEach((e) => { if (e.isIntersecting) { e.target.classList.add('in'); io.unobserve(e.target); } }), { rootMargin: '0px 0px -8% 0px' }); seen.forEach((e) => io.observe(e)); }

  /* menu */
  const burger = $('.burger'); const menu = $('#menu');
  const setMenu = (open) => {
    burger.setAttribute('aria-expanded', open); document.body.style.overflow = open ? 'hidden' : '';
    $$('main,footer,.close').forEach((e) => { e.inert = open; });
    if (open) { menu.hidden = false; menu.offsetWidth; menu.classList.add('open'); } else { menu.classList.remove('open'); setTimeout(() => { if (!menu.classList.contains('open')) menu.hidden = true; }, calm ? 0 : 600); }
  };
  burger.addEventListener('click', () => setMenu(burger.getAttribute('aria-expanded') !== 'true'));
  addEventListener('keydown', (e) => { if (e.key === 'Escape' && !menu.hidden) { setMenu(false); burger.focus(); } });
  matchMedia('(min-width:1081px)').addEventListener('change', (e) => { if (e.matches && !menu.hidden) setMenu(false); });
  addEventListener('pageshow', (e) => { if (e.persisted && !menu.hidden) setMenu(false); });

  /* what would you do with it */
  const tabs = $$('[role=tab]');
  const pick = (t, focus) => tabs.forEach((x) => { const on = x === t; x.setAttribute('aria-selected', on); x.tabIndex = on ? 0 : -1; document.getElementById(x.getAttribute('aria-controls')).classList.toggle('on', on); if (on && focus) x.focus(); });
  tabs.forEach((t, i) => {
    t.addEventListener('click', () => pick(t));
    t.addEventListener('pointerenter', (e) => { if (e.pointerType === 'mouse' && t.getAttribute('aria-selected') !== 'true') pick(t); });
    t.addEventListener('keydown', (e) => { const d = { ArrowDown: 1, ArrowRight: 1, ArrowUp: -1, ArrowLeft: -1 }[e.key]; if (d) { e.preventDefault(); pick(tabs[(i + d + tabs.length) % tabs.length], true); } });
  });

  /* calculator */
  const money = (n) => '₦' + Math.round(n).toLocaleString('en-NG');
  $$('[data-calc]').forEach((f) => {
    const o = (k) => $(`[data-o=${k}]`, f); let shown = null; let raf;
    const run = () => {
      const P = +f.amount.value; const n = +f.months.value; const r = +f.rate.value / 100;
      const m = f.kind.value === 'flat' ? P / n + P * r : r ? (P * r) / (1 - (1 + r) ** -n) : P / n;
      const total = m * n;
      o('amount').textContent = money(P); o('months').textContent = n + (n === 1 ? ' month' : ' months'); o('rate').textContent = +f.rate.value + '%';
      o('p').textContent = money(P); o('i').textContent = money(total - P); o('t').textContent = money(total);
      $('[data-bar=principal]', f).style.flexGrow = P; $('[data-bar=interest]', f).style.flexGrow = total - P;
      $$('input[type=range]', f).forEach((i) => i.style.setProperty('--p', ((i.value - i.min) / (i.max - i.min)) * 100 + '%'));
      cancelAnimationFrame(raf); const from = shown ?? m; const t0 = performance.now();
      const tick = (t) => { const k = calm ? 1 : Math.min(1, Math.max(0, (t - t0) / 350)); shown = from + (m - from) * (1 - (1 - k) ** 3); o('monthly').textContent = money(shown); if (k < 1) raf = requestAnimationFrame(tick); };
      tick(t0);
    };
    f.addEventListener('input', run); run();
  });

  /* application: three steps, then WhatsApp */
  const app = $('[data-apply]');
  if (app) {
    const sets = $$('fieldset', app); const meter = $$('.meter i'); let at = 0;
    const go = (n) => { at = n; sets.forEach((s, i) => s.classList.toggle('on', i === n)); meter.forEach((m, i) => m.classList.toggle('on', i <= n)); $('[data-loan]').hidden = app.for.value === 'Company support'; { const r = $('[name=for]:checked', app); $('small[data-range]', app).textContent = r && r.dataset.range ? `${r.value}: ${r.dataset.range}` : ''; } $('legend', sets[n]).focus({ preventScroll: true }); if (app.getBoundingClientRect().top < 0) app.scrollIntoView(); };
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

  /* how it works: the gold line follows the reader */
  const walk = $('.walk ol');
  if (walk && !calm) { const f = () => { const r = walk.getBoundingClientRect(); walk.style.setProperty('--go', Math.max(0, Math.min(100, ((innerHeight * 0.62 - r.top) / r.height) * 100)) + '%'); }; addEventListener('scroll', f, { passive: true }); addEventListener('resize', f); f(); }

  /* ---- home page scenes ---- */
  const hero = $('.hero'); if (!hero) return;
  let climbPath; let lastK = 0;
  if (calm || !window.gsap) { hero.classList.add('play'); $$('.gold', hero).forEach((g) => g.remove()); drawClimb(1); addEventListener('resize', () => { climbPath = null; drawClimb(1); }); return; }
  gsap.registerPlugin(ScrollTrigger);

  const h1 = $('h1', hero); h1.setAttribute('aria-label', h1.textContent);
  h1.innerHTML = h1.textContent.split(' ').map((w) => `<span class="w" aria-hidden="true"><span>${w}</span></span>`).join(' ');
  const line = $('#draw-line'); const tip = $('#tip'); const len = line.getTotalLength(); line.style.strokeDasharray = `${len} ${len}`;
  const ride = (k) => { const at = len * k; line.style.strokeDashoffset = len - at; const a = line.getPointAtLength(Math.max(0, at - 6)); const b = line.getPointAtLength(Math.min(len, at + 1)); const s = 0.35 + 0.65 * Math.min(1, k * 1.6); tip.setAttribute('transform', `translate(${b.x} ${b.y}) rotate(${(Math.atan2(b.y - a.y, b.x - a.x) * 180) / Math.PI}) scale(${s})`); tip.style.opacity = k > 0.005 ? 1 : 0; };
  const st = { k: 0 }; ride(0); hero.classList.add('play');
  gsap.timeline({ defaults: { ease: 'expo.out' } })
    .from('.hero h1 .w>span', { yPercent: 112, duration: 1.1, stagger: 0.055 }, 0.1)
    .from('.bar', { y: 900, duration: 1.5, stagger: 0.13 }, 0.1)
    .to('.gold', { y: 960, duration: 1.3, ease: 'power3.inOut', stagger: 0.12 }, 0.75)
    .to(st, { k: 1, duration: 2, ease: 'power2.inOut', onUpdate: () => ride(st.k) }, 0.7)
    .from('.hero-t>p,.hero-t>.acts', { autoAlpha: 0, y: 22, duration: 1, stagger: 0.1 }, 0.55);
  if (matchMedia('(min-width:861px)').matches) $$('.bar').forEach((b, i) => gsap.to(b.children, { y: -20 - i * 35, ease: 'none', scrollTrigger: { trigger: hero, start: 'top top+=76', end: 'bottom top', scrub: true } }));

  const wide = matchMedia('(min-width:1000px) and (min-height:640px)');
  let trig;
  const setup = () => {
    trig && trig.kill(); const bars = $$('.climb li>div'); gsap.set(bars, { clearProps: 'transform' });
    if (!wide.matches) { trig = null; return; }
    const tl = gsap.timeline({ scrollTrigger: { trigger: '.climb', start: 'top 55%', end: 'bottom bottom+=12%', scrub: 0.6 } });
    bars.forEach((b, i) => tl.fromTo(b, { yPercent: 104 }, { yPercent: 0, duration: 1, ease: 'power2.out' }, i * 0.85));
    const s = { k: 0 }; tl.to(s, { k: 1, duration: 3.5, ease: 'none', onUpdate: () => drawClimb(s.k) }, 0.25); trig = tl.scrollTrigger; drawClimb(s.k);
  };
  setup(); wide.addEventListener('change', setup);
  let rt; addEventListener('resize', () => { clearTimeout(rt); rt = setTimeout(() => { climbPath = null; ScrollTrigger.refresh(); trig && drawClimb(lastK); }, 150); });
  document.fonts && document.fonts.ready.then(() => ScrollTrigger.refresh());

  function drawClimb(k) {
    const svg = $('.climb-line'); if (!svg || getComputedStyle(svg).display === 'none') return; lastK = k;
    const el = svg.querySelector(':scope>path'); const g = svg.querySelector(':scope>g');
    if (!climbPath) {
      const box = svg.getBoundingClientRect();
      const tops = $$('.climb li').map((li) => { const r = li.getBoundingClientRect(); return { x: r.left - box.left, y: r.top - box.top, w: r.width }; });
      const q = [[-60, tops[0].y + tops[0].w * 0.2 + 10], ...tops.map((t) => [t.x, t.y + t.w * 0.2 - 30])]; const e = tops[3]; q.push([e.x + e.w * 0.98, e.y - 46]);
      let d = `M${q[0]}`; for (let i = 0; i < q.length - 1; i++) { const a = q[Math.max(0, i - 1)], b = q[i], c = q[i + 1], f = q[Math.min(q.length - 1, i + 2)]; d += `C${b[0] + (c[0] - a[0]) / 6} ${b[1] + (c[1] - a[1]) / 6} ${c[0] - (f[0] - b[0]) / 6} ${c[1] - (f[1] - b[1]) / 6} ${c[0]} ${c[1]}`; }
      el.setAttribute('d', d); climbPath = el.getTotalLength(); el.style.strokeDasharray = `${climbPath} ${climbPath}`;
    }
    const at = climbPath * k; el.style.strokeDashoffset = climbPath - at; const a = el.getPointAtLength(Math.max(0, at - 4)); const b = el.getPointAtLength(at || 1);
    g.setAttribute('transform', `translate(${b.x} ${b.y}) rotate(${(Math.atan2(b.y - a.y, b.x - a.x) * 180) / Math.PI})`);
  }
})();
