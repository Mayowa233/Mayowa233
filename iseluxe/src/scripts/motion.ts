import Lenis from 'lenis';
import { get, type Brand } from './brand';
const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
const $$ = <T extends HTMLElement>(s: string, r: ParentNode = document) => [...r.querySelectorAll<T>(s)];

// Smooth wheel scrolling on computers. Phones keep their own.
if (!calm && matchMedia('(hover:hover) and (pointer:fine)').matches) {
  const l = new Lenis({ lerp: 0.12, anchors: { offset: -100 } }); const tick = (t: number) => { l.raf(t); requestAnimationFrame(tick); }; requestAnimationFrame(tick);
}

// The 3D set loads after the page itself, and only where it can run.
$$('[data-kit]').forEach((host) => {
  const only = host.dataset.kit === 'mark', c = (navigator as Navigator & { connection?: { saveData?: boolean } }).connection;
  const poster = () => { if (only || host.querySelector('.poster')) return; const i = new Image(); i.className = 'poster'; i.alt = ''; i.src = innerWidth / innerHeight < 0.95 ? '/img/kit-tall.webp' : '/img/kit-wide.webp'; host.prepend(i); };
  if (c?.saveData) { poster(); return; }
  const late = setTimeout(poster, 2500);
  const go = async () => {
    try {
      const [{ start }] = await Promise.all([import('./kit'), document.fonts?.load('700 100px "Funnel Display"')]);
      const kit = start(host, get(), calm, only); clearTimeout(late); let was = JSON.stringify(get());
      document.addEventListener('brand', (e) => { const b = (e as CustomEvent<Brand>).detail, now = JSON.stringify(b); if (now !== was) { was = now; kit.paint(b); } });
    } catch { clearTimeout(late); poster(); }
  };
  if (!only) go(); else { const o = new IntersectionObserver(([e]) => { if (e.isIntersecting) { o.disconnect(); go(); } }, { rootMargin: '300px' }); o.observe(host); }
});

// The menu steps aside while reading down and returns on the way up.
const header = document.querySelector<HTMLElement>('.top')!; let lastY = scrollY;
addEventListener('scroll', () => { const y = scrollY; if (Math.abs(y - lastY) < 8) return; header.classList.toggle('away', y > lastY && y > 300 && !document.documentElement.classList.contains('menu-open')); lastY = y; }, { passive: true });

// Forms already lead to WhatsApp, so the floating button steps aside for them.
if ('IntersectionObserver' in window) {
  const inView = new Set<Element>();
  const fo = new IntersectionObserver((es) => { es.forEach((e) => (e.isIntersecting ? inView.add(e.target) : inView.delete(e.target))); document.body.classList.toggle('busy', inView.size > 0); });
  $$('form[data-wa], .studio').forEach((f) => fo.observe(f));
}
const hero = document.querySelector<HTMLElement>('.hero');
if (hero) { const past = () => document.body.classList.toggle('past', scrollY > hero.offsetHeight * 0.7); addEventListener('scroll', past, { passive: true }); past(); }

// Print services: the strip under the pointer opens.
const strips = $$('.strips li');
strips.forEach((li) => { const on = () => strips.forEach((x) => x.classList.toggle('on', x === li)); li.addEventListener('pointerenter', (e) => { if (e.pointerType === 'mouse') on(); }); li.querySelector('a')!.addEventListener('focus', on); });

if (!calm && 'IntersectionObserver' in window) {
  // Headlines rise word by word, pictures open up, cards lift in.
  $$('[data-split]').forEach((h) => {
    const words = h.textContent!.trim().split(/\s+/); h.replaceChildren(...words.flatMap((w, i) => { const o = document.createElement('span'), n = document.createElement('span'); o.className = 'w'; o.style.setProperty('--i', String(i)); n.textContent = w; o.append(n); return i ? [' ', o] : [o]; }));
    h.classList.add('waith');
  });
  $$('[data-in], .rise').forEach((e) => e.classList.add('wait'));
  const io = new IntersectionObserver((es) => es.forEach((e) => { if (!e.isIntersecting) return; io.unobserve(e.target); requestAnimationFrame(() => requestAnimationFrame(() => e.target.classList.remove('wait', 'waith'))); }), { threshold: 0.12 });
  $$('.wait, .waith').forEach((e) => io.observe(e));
  document.addEventListener('focusin', (e) => (e.target as HTMLElement).closest('.wait')?.classList.remove('wait'));

  // Everything tied to scroll position runs from one place.
  const fills = $$('[data-fill]').map((p) => { const ws = p.textContent!.trim().split(/\s+/); p.replaceChildren(...ws.flatMap((w, i) => { const s = document.createElement('span'); s.className = 'f'; s.textContent = w; return i ? [' ', s] : [s]; })); p.classList.add('fill'); return { p, w: $$('.f', p) }; });
  const px = $$('.px'), cards = $$('.scard'), line = $$('[data-line]'), tall = matchMedia('(min-width:901px)');
  let due = false;
  const move = () => {
    due = false; const H = innerHeight;
    fills.forEach(({ p, w }) => { const r = p.getBoundingClientRect(), k = (H * 0.88 - r.top) / (r.height + H * 0.38); w.forEach((s, i) => s.classList.toggle('lit', i / w.length < k)); });
    px.forEach((b) => { const r = b.getBoundingClientRect(); if (r.bottom < 0 || r.top > H) return; const k = (H - r.top) / (H + r.height); b.querySelector('img')!.style.transform = `translate3d(0,${(-k * r.height * 0.16).toFixed(1)}px,0)`; });
    cards.forEach((c, i) => { const n = cards[i + 1]; if (!n) return; const k = Math.min(1, Math.max(0, 1 - (n.getBoundingClientRect().top - c.offsetHeight * 0.06 - 88) / c.offsetHeight)); c.style.transform = `scale(${(1 - k * 0.07 * (1 - i * 0.12)).toFixed(4)})`; });
    line.forEach((l) => { const r = l.getBoundingClientRect(), k = tall.matches ? (H * 0.8 - r.top) / (H * 0.55) : (H * 0.7 - r.top) / r.height; l.style.setProperty('--p', String(Math.min(1, Math.max(0, k)).toFixed(3))); });
  };
  const ask = () => { if (!due) { due = true; requestAnimationFrame(move); } };
  addEventListener('scroll', ask, { passive: true }); addEventListener('resize', ask); move();
}
