// The visitor's business name, printed on every billboard, van, bag and sign on the site.
export interface Brand { name: string; sub: string; bg: string; fg: string; font: string; logo?: string }
const KEY = 'iseluxe-brand';
const base: Brand = { name: '', sub: '', bg: '#ff5a26', fg: '#ffffff', font: 'archivo' };
let brand: Brand = { ...base, ...read() };
function read(): Partial<Brand> { try { return JSON.parse(sessionStorage.getItem(KEY) || '{}'); } catch { return {}; } }

const calm = matchMedia('(prefers-reduced-motion: reduce)');
const quads = [...document.querySelectorAll<HTMLElement>('[data-quad]')];

/** Largest type that fits, trying one, two and three lines. */
export function fit(el: HTMLElement) {
  const nm = el.querySelector<HTMLElement>('.nm'); const box = el.querySelector<HTMLElement>('.fitbox');
  if (!nm || !box || !box.clientWidth) return;
  const text = nm.dataset.text ?? (nm.dataset.text = nm.textContent || '');
  const words = text.split(/\s+/).filter(Boolean);
  const sb = el.querySelector<HTMLElement>('.sb');
  const cs = getComputedStyle(box), pad = (a: string, b: string) => parseFloat(cs.getPropertyValue(a)) + parseFloat(cs.getPropertyValue(b));
  const W = box.clientWidth - pad('padding-left', 'padding-right'), H = box.clientHeight - pad('padding-top', 'padding-bottom') - (sb ? sb.offsetHeight : 0);
  let best = { size: 0, lines: [text] };
  for (let n = 1; n <= Math.min(3, words.length); n++) {
    const lines = split(words, n);
    nm.replaceChildren(...lines.flatMap((l, i) => (i ? [document.createElement('br'), l] : [l])));
    nm.style.fontSize = '100px';
    const size = Math.min((W / nm.offsetWidth) * 100, (H / nm.offsetHeight) * 100) * 0.985;
    if (size > best.size) best = { size, lines };
  }
  nm.replaceChildren(...best.lines.flatMap((l, i) => (i ? [document.createElement('br'), l] : [l])));
  nm.style.fontSize = best.size + 'px';
}
function split(words: string[], n: number): string[] {
  if (n === 1) return [words.join(' ')];
  let best: string[] = [], low = Infinity;
  const walk = (from: number, left: number, acc: string[]) => {
    if (left === 1) {
      const all = [...acc, words.slice(from).join(' ')]; const longest = Math.max(...all.map((l) => l.length));
      if (longest < low) { low = longest; best = all; } return;
    }
    for (let i = from + 1; i <= words.length - left + 1; i++) walk(i, left - 1, [...acc, words.slice(from, i).join(' ')]);
  };
  walk(0, n, []); return best;
}

export function art(quad: HTMLElement, b: Brand) {
  const a = document.createElement('div'); a.className = 'art';
  const scene = quad.closest<HTMLElement>('.scene')!.dataset.scene!;
  a.style.setProperty('--bg', b.bg); a.style.setProperty('--fg', b.fg); a.dataset.font = b.font;
  a.style.padding = ({ billboard: '24px 28px', van: '12px 16px', poster: '22px', tote: '30px', sign: '10px' } as Record<string, string>)[scene];
  if (b.logo) { const i = new Image(); i.src = b.logo; i.alt = ''; i.className = 'up'; a.append(i); return a; }
  const box = document.createElement('div'); box.className = 'fitbox';
  const nm = document.createElement('b'); nm.className = 'nm'; nm.textContent = b.name || 'Your name'; box.append(nm);
  if (b.sub) { const s = document.createElement('span'); s.className = 'sb'; s.textContent = b.sub; box.append(s); }
  a.append(box); return a;
}

/** Hang new art the way a billboard goes up: in sheets, each sliding down over the old one. */
export function hang(quad: HTMLElement, next: HTMLElement, sheets = 6) {
  const old = [...quad.children]; quad.append(next); fit(next);
  old.slice(0, -1).forEach((o) => o.remove());
  const last = old.at(-1);
  if (calm.matches || !next.animate || quad.dataset.live === '1') { last?.remove(); return Promise.resolve(); }
  next.style.visibility = 'hidden';
  const strips = Array.from({ length: sheets }, (_, i) => {
    const c = next.cloneNode(true) as HTMLElement; c.style.visibility = '';
    c.style.clipPath = `inset(0 ${100 - ((i + 1) * 100) / sheets - 0.15}% 0 ${(i * 100) / sheets}%)`;
    quad.append(c);
    return { c, a: c.animate([{ transform: 'translateY(-101%)' }, { transform: 'none' }], { duration: 620, delay: i * 95, easing: 'cubic-bezier(.2,.75,.2,1)', fill: 'both' }) };
  });
  return Promise.all(strips.map((s) => s.a.finished)).catch(() => {}).then(() => {
    next.style.visibility = ''; strips.forEach((s) => s.c.remove()); if (last?.isConnected && last !== next) last.remove();
  });
}

export const get = () => brand;
export function set(patch: Partial<Brand>, animate = true) {
  brand = { ...brand, ...patch };
  try { sessionStorage.setItem(KEY, JSON.stringify(brand)); } catch { /* a large logo may not fit; it still shows on this page */ }
  quads.forEach((q) => {
    if (!Object.keys(patch).length && !brand.name && !brand.logo && q.querySelector('.art-logo')) return;
    if (animate) hang(q, art(q, brand)); else { const a = art(q, brand); q.replaceChildren(a); fit(a); }
  });
  document.dispatchEvent(new CustomEvent('brand', { detail: brand }));
}

// Scale each fixed-size stage to its frame.
const ro = new ResizeObserver((list) => list.forEach(({ target }) => place(target as HTMLElement)));
function place(s: HTMLElement) {
  const w = +s.dataset.w!, h = +s.dataset.h!, stage = s.querySelector<HTMLElement>('.stage')!;
  const W = s.clientWidth, H = s.clientHeight; if (!W || !H) return;
  const k = s.dataset.fit === 'cover' ? Math.max(W / w, H / h) : W / w;
  const focus = getComputedStyle(s).getPropertyValue('--focus').trim() || s.dataset.focus!;
  const [fx, fy] = focus.split(/\s+/).map((v) => parseFloat(v) / 100);
  const x = Math.min(0, Math.max(W - w * k, W / 2 - w * k * fx)), y = s.dataset.scene === 'sign' ? (H - h * k) * 0.4 : Math.min(0, Math.max(H - h * k, H / 2 - h * k * fy));
  stage.style.transform = `translate(${x}px,${y}px) scale(${k})`;
  s.querySelectorAll<HTMLElement>('.art').forEach(fit);
}
document.querySelectorAll<HTMLElement>('.scene').forEach((s) => ro.observe(s));
const refit = () => { set({}, false); };
refit(); document.fonts?.ready.then(refit);

// Any small "type your name" form on the site.
document.querySelectorAll<HTMLFormElement>('form[data-brand]').forEach((f) => {
  const input = f.querySelector<HTMLInputElement>('input[name=brand]')!;
  input.value = brand.name; document.addEventListener('brand', () => { if (document.activeElement !== input) input.value = brand.name; });
  let t = 0;
  input.addEventListener('input', () => { clearTimeout(t); t = window.setTimeout(() => set({ name: input.value.trim(), logo: undefined }), 420); });
  f.addEventListener('submit', (e) => { e.preventDefault(); clearTimeout(t); if (!input.value.trim()) { input.focus(); return; } set({ name: input.value.trim(), logo: undefined }); });
  f.querySelectorAll<HTMLButtonElement>('button[data-bg]').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.bg === brand.bg)));
  f.querySelectorAll<HTMLButtonElement>('button[data-bg]').forEach((b) => b.addEventListener('click', () => {
    set({ bg: b.dataset.bg!, fg: b.dataset.fg!, name: input.value.trim() || brand.name });
    f.querySelectorAll('button[data-bg]').forEach((x) => x.setAttribute('aria-pressed', String(x === b)));
  }));
});
