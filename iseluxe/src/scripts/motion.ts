import { art, get, hang } from './brand';
const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;

// Hero: the logo hangs first, then the board invites the visitor's name.
const hero = document.querySelector<HTMLElement>('.hero');
if (hero && !get().name && !get().logo) {
  let touched = false; hero.addEventListener('input', () => (touched = true));
  setTimeout(() => { const q = hero.querySelector<HTMLElement>('.quad-guest [data-quad], [data-quad]')!; if (!touched && !get().name && !get().logo) hang(q, art(q, { name: 'Your name here', sub: '', bg: '#ffcf1a', fg: '#06124a', font: 'archivo' })); }, calm ? 0 : 3200);
}

// Forms already lead to WhatsApp, so the floating button steps aside for them.
if ('IntersectionObserver' in window) {
  const inView = new Set<Element>();
  const fo = new IntersectionObserver((es) => { es.forEach((e) => (e.isIntersecting ? inView.add(e.target) : inView.delete(e.target))); document.body.classList.toggle('busy', inView.size > 0); });
  document.querySelectorAll('form[data-wa], .studio').forEach((f) => fo.observe(f));
}

// Photos go up in sheets as they come into view.
if (!calm && 'IntersectionObserver' in window) {
  const io = new IntersectionObserver((es) => es.forEach((e) => {
    if (!e.isIntersecting) return; io.unobserve(e.target);
    const el = e.target as HTMLElement; el.classList.add('up'); setTimeout(() => el.querySelector('.sheets')?.remove(), 1500);
  }), { threshold: 0.18 });
  document.querySelectorAll<HTMLElement>('.paste').forEach((el) => {
    const r = el.getBoundingClientRect(); if (r.top < innerHeight * 0.6 && r.bottom > 0 && scrollY > 0) return;
    const s = document.createElement('span'); s.className = 'sheets'; s.setAttribute('aria-hidden', 'true');
    const n = Math.max(3, Math.min(7, Math.round(r.width / 150)));
    for (let i = 0; i < n; i++) { const b = document.createElement('i'); b.style.transitionDelay = `${i * 80}ms`; s.append(b); }
    el.append(s); io.observe(el);
  });
  const st = new IntersectionObserver((es) => es.forEach((e) => { if (e.isIntersecting) { e.target.classList.add('set'); st.unobserve(e.target); } }), { threshold: 0.4 });
  document.querySelectorAll('.stretch').forEach((el) => { el.classList.add('ready'); st.observe(el); });
}

// Home service list: the board beside it changes to match.
const board = document.querySelector<HTMLElement>('.board');
if (board) {
  const rows = [...document.querySelectorAll<HTMLAnchorElement>('.lines a')], pics = [...board.querySelectorAll<HTMLElement>('figure')];
  let now = 0, z = 1;
  const pick = (i: number) => {
    if (i === now || !pics[i]) return; now = i;
    rows.forEach((r, j) => r.classList.toggle('on', j === i));
    const f = pics[i]; f.style.zIndex = String(++z);
    if (!calm) f.animate([{ clipPath: 'inset(0 0 100% 0)' }, { clipPath: 'inset(0)' }], { duration: 520, easing: 'cubic-bezier(.2,.75,.2,1)' });
  };
  rows.forEach((r, i) => { r.addEventListener('pointerenter', () => pick(i)); r.addEventListener('focus', () => pick(i)); });
}

// Banner that unrolls sideways as you scroll.
const run = document.querySelector<HTMLElement>('.unroll');
const wide = matchMedia('(min-width: 900px) and (min-height: 560px)');
if (run && !calm) {
  const track = run.querySelector<HTMLElement>('.track')!, roll = run.querySelector<HTMLElement>('.rollskin')!;
  let dist = 0;
  const size = () => { run.classList.toggle('live', wide.matches); dist = wide.matches ? Math.max(0, track.scrollWidth - innerWidth * 0.9) : 0; run.style.height = dist ? `calc(100vh + ${dist}px)` : ''; move(); };
  const move = () => {
    if (!dist) { track.style.transform = ''; return; }
    const p = Math.min(1, Math.max(0, -run.getBoundingClientRect().top / dist)); const x = -p * dist;
    track.style.transform = `translate3d(${x}px,0,0)`; roll.style.setProperty('--roll', `${x * 0.9}px`);
  };
  addEventListener('scroll', move, { passive: true }); addEventListener('resize', size); size(); document.fonts?.ready.then(size);
}

// The danfo crosses the footer as the page ends.
const road = document.querySelector<HTMLElement>('.road'), bus = road?.querySelector<SVGElement>('.danfo');
if (road && bus && !calm) {
  const spins = bus.querySelectorAll<SVGElement>('.spin');
  const drive = () => {
    const r = road.getBoundingClientRect(); if (r.top > innerHeight + 40) return;
    const end = document.documentElement.scrollHeight - innerHeight, left = end - scrollY, span = Math.min(end, r.top + scrollY - innerHeight + road.offsetHeight > 0 ? end - (r.top + scrollY - innerHeight) : end) || 1;
    const p = Math.min(1, Math.max(0, 1 - left / span)); const w = bus.getBoundingClientRect().width; const x = -w + p * (road.clientWidth * 0.62 + w * 0.4);
    bus.style.transform = `translateX(${x}px)`; spins.forEach((s) => (s.style.transform = `rotate(${x * 1.9}deg)`));
  };
  addEventListener('scroll', drive, { passive: true }); addEventListener('resize', drive); drive();
}

// On the home page the chat button waits until the hero, with its own form, has gone by.
if (hero) {
  const past = () => document.body.classList.toggle('past', scrollY > hero.offsetHeight * 0.6);
  addEventListener('scroll', past, { passive: true }); past();
}
