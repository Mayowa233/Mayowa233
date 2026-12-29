/** A guided look around: one step at a time, with everything dark except the part it's about.
    The app has the same thing for buyers, sellers and bikers in lib/tour.dart. */
import { useEffect, useLayoutEffect, useRef, useState } from 'preact/hooks';
import type { IconName } from './icons';
import { go, useStep } from './router';
import { Ic } from './ui';

export type TourName = 'shop' | 'bike';
interface Step { /** The page it's on. */ at?: string; /** What it points at: the first of these that can be seen. */ on?: string[]; title: string; text: string; icon?: IconName; /** What the last button says, and where it goes. */ end?: [string, string] }

/** What a heading, a label or a button belongs to, by the words on it. */
const near = (words: string) => `=${words}`;
const find = (on: string[] = []): HTMLElement | undefined => {
  const seen = (e?: Element | null): e is HTMLElement => { const r = e?.getBoundingClientRect(); return !!r && r.width > 1 && r.height > 1 && getComputedStyle(e!).visibility !== 'hidden'; };
  for (const w of on) {
    if (!w.startsWith('=')) { const e = [...document.querySelectorAll(w)].find(seen); if (e) return e as HTMLElement; continue; }
    const t = [...document.querySelectorAll('main :is(label, legend, h2, b, button)')].find((e) => seen(e) && e.textContent!.trim().startsWith(w.slice(1)));
    if (t) return (t.closest('.field, fieldset, .switch, .ticked, .row') as HTMLElement) ?? t;
  }
};

/** Never more than four, or nobody reads them. */
const shop = (food: boolean, some: boolean): Step[] => [
  { at: '/today', on: ['.facade .says'], title: 'Start here', text: 'New orders show up here. Answer each one within 1 hour, or it’s cancelled.' },
  { at: '/today', icon: food ? 'pot' : 'cam', title: food ? 'Accept, then cook' : 'Record, then accept', text: `${food ? '' : 'You record it in the Malete app. '}A biker picks it up, or you take it there and keep the delivery fee.` },
  { at: '/settings', on: [near('Bank')], title: 'Your bank account', text: 'We send your money here.' },
  { at: '/items', on: ['main .head .btn', 'main .empty .btn'], title: food ? 'Your menu' : 'Your items', text: some ? 'Tap here to add more.' : food ? 'Put in what you cook.' : 'Put in what you sell.', end: some ? ['Done', '/today'] : [food ? 'Add dishes' : 'Add an item', '/items/new'] },
];
const bike = (): Step[] => [
  { at: '/drive', on: ['.facade .go'], title: 'Deliveries are in the app', text: 'Tap Start working there, and your phone rings when there’s one.' },
  { at: '/drive', icon: 'lock', title: 'At the door', text: 'Let the buyer check it, then type in their code.' },
  { at: '/drive/me', on: [near('Bank')], title: 'Your bank account', text: 'We send your money here.', end: ['Done', '/drive'] },
];

// ——— Remembering who has seen what. Someone who closes the page halfway carries on from there.

const KEY = 'malete-tours';
let had: Record<string, number> = {};
try { had = JSON.parse(localStorage.getItem(KEY) || '{}'); } catch { /* Private browsing. */ }
const keep = (name: string, i: number) => { had[name] = i; try { localStorage.setItem(KEY, JSON.stringify(had)); } catch { /* Private browsing. */ } };
const DONE = -1;

/** Shows a tour to someone who hasn't seen it. `?tour` in the address shows it again. */
export function Tour({ name, food = false, some = false }: { name: TourName; food?: boolean; /** They have items already. */ some?: boolean }) {
  const [i, setI] = useState<number | null>(null), again = /[?&]tour\b/.test(location.search);
  useEffect(() => {
    if (again) { go(location.pathname, { replace: true, force: true }); setI(0); return; }
    if (had[name] === DONE) return;
    const t = setTimeout(() => { if (!document.querySelector('dialog[open]')) setI(had[name] || 0); }, 500);
    return () => clearTimeout(t);
  }, [name, again]);
  const steps = name === 'shop' ? shop(food, some) : bike();
  if (i === null) return null;
  return <Guide steps={steps} home={name === 'shop' ? '/today' : '/drive'} i={Math.min(i, steps.length - 1)} onStep={(n) => { keep(name, n); setI(n); }} onEnd={(to) => { keep(name, DONE); setI(null); if (to) go(to, { replace: true, force: true }); }} />;
}

const px = (o: object) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, `${Math.round(v as number)}px`]));
interface Box { left: number; top: number; width: number; height: number }
const GAP = 14;

function Guide({ steps, home, i, onStep, onEnd }: { steps: Step[]; /** Where it leaves them. */ home: string; i: number; onStep: (n: number) => void; onEnd: (to?: string) => void }) {
  const s = steps[i], box = useRef<HTMLDialogElement>(null), bubble = useRef<HTMLDivElement>(null), [hole, setHole] = useState<Box | null>(null), [ready, setReady] = useState(false), [size, setSize] = useState({ w: 0, h: 0 });
  const last = i === steps.length - 1, out = useRef(false), end = (to?: string) => { if (!out.current) { out.current = true; box.current?.close(); onEnd(to); } };
  useLayoutEffect(() => { box.current!.showModal(); const c = document.documentElement.classList; c.add('touring'); return () => c.remove('touring'); }, []);
  // Back closes it.
  useStep(true, () => end());
  useEffect(() => { const away = () => end(); addEventListener('popstate', away); return () => removeEventListener('popstate', away); }, []);
  // The keys on a computer work from the button, wherever the page it opens would rather be.
  const hold = () => { const b = box.current; if (b && (!b.contains(document.activeElement) || document.activeElement === b)) b.querySelector<HTMLElement>('.turns .btn')?.focus({ preventScroll: true }); };
  useEffect(() => {
    let tries = 0, moved = false, timer = 0;
    setReady(false);
    if (s.at && location.pathname !== s.at) go(s.at, { replace: true, force: true });
    const look = () => {
      if (!box.current) return;
      const e = find(s.on), h = innerHeight;
      if (!e && s.on && tries++ < 25) { timer = window.setTimeout(look, 80); return; }
      if (e && !moved) {
        // It goes near the top, so what we say about it fits under it.
        const r = e.getBoundingClientRect(), want = h < 480 ? 14 : Math.max(24, Math.min(h * .2, 130)), fixed = !!e.closest('.menu');
        if (!fixed && (h < 480 || r.top < want || r.top + Math.min(r.height, h * .45) > h * .5)) scrollBy(0, r.top - want);
        moved = true;
      }
      const r = e?.getBoundingClientRect();
      setHole((was) => {
        if (!r) return null;
        const p = 7, left = Math.max(5, r.left - p), top = Math.max(5, r.top - p), to = { left, top, width: Math.min(innerWidth - 5, r.right + p) - left, height: Math.min(h - 5, r.bottom + p, top + h * .46) - top };
        return was && Object.keys(to).every((k) => Math.abs(was[k as keyof Box] - to[k as keyof Box]) < 1) ? was : to;
      });
      setReady(true); hold();
      timer = window.setTimeout(look, 250);
    };
    look();
    return () => clearTimeout(timer);
  }, [i]);
  useLayoutEffect(() => { const b = bubble.current!; if (b.offsetWidth !== size.w || b.offsetHeight !== size.h) setSize({ w: b.offsetWidth, h: b.offsetHeight }); });
  useEffect(() => { if (ready) hold(); }, [ready, i]);

  const W = innerWidth, H = innerHeight, { w, h } = size, fit = (v: number, most: number) => Math.max(12, Math.min(v, most - 12));
  let lit = hole, where = { left: (W - w) / 2, top: Math.max(12, (H - h) / 2) }, side = '', tip = 0;
  if (hole) {
    const right = hole.left + hole.width, bottom = hole.top + hole.height, mid = hole.left + hole.width / 2;
    if (W >= 900 && right < 330) { side = 'beside'; where = { left: right + GAP + 8, top: fit(hole.top + hole.height / 2 - h / 2, H - h) }; tip = hole.top + hole.height / 2 - where.top; } else {
      // Something tall is lit only as far down as our words leave room for.
      const room = H - hole.top - GAP - h - 20, tall = bottom + GAP + h + 12 > H && hole.top - GAP - h < 8 && room >= 56; if (tall) lit = { ...hole, height: Math.min(hole.height, room) };
      side = tall || bottom + GAP + h + 12 <= H ? 'under' : hole.top - GAP - h >= 8 ? 'above' : '';
      where = { left: fit(mid - w / 2, W - w), top: side === 'under' ? lit!.top + lit!.height + GAP + 6 : side === 'above' ? hole.top - GAP - 6 - h : Math.max(8, H - h - 8) };
      tip = Math.max(26, Math.min(w - 26, mid - where.left));
    }
  }
  const on = () => (last ? end(s.end?.[1] || home) : onStep(i + 1));
  return (
    <dialog ref={box} class={`guide${ready ? ' on' : ''}`} aria-labelledby="guide-t" aria-describedby="guide-p" onCancel={(e) => { e.preventDefault(); end(home); }} onClose={() => end()}
      onKeyDown={(e) => { if (e.key === 'ArrowRight') on(); if (e.key === 'ArrowLeft' && i) onStep(i - 1); }}>
      {lit ? <button type="button" tabIndex={-1} aria-hidden="true" class="hole-lit" style={px(lit)} onClick={on} /> : <span class="dim" />}
      <div class={`bubble ${side}`} ref={bubble} style={px(where)} key={i}>
        {side && <i class="tip" style={px(side === 'beside' ? { top: tip } : { left: tip })} />}
        {!hole && s.icon && <span class="blob"><Ic name={s.icon} size={30} /></span>}
        <h2 id="guide-t">{s.title}</h2><p id="guide-p">{s.text}</p>
        <div class="turns"><span class="dots" role="img" aria-label={`${i + 1} of ${steps.length}`}>{steps.map((_, n) => <i class={n === i ? 'on' : ''} />)}</span><span />{!last && <button type="button" class="link" onClick={() => end(home)}>Skip</button>}<button type="button" class="btn small" onClick={on}>{last ? s.end?.[0] ?? 'Finish' : 'Next'}</button></div>
      </div>
    </dialog>
  );
}
/** For Settings: the way back into it. */
export const TourLink = ({ to }: { to: string }) => <a class="row boxed" href={`${to}?tour`}><span class="blob"><Ic name="eye" /></span><span><b>Take the tour</b><small>See where everything is</small></span><Ic name="right" size={20} /></a>;
