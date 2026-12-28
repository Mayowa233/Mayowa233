/** A guided look around: one step at a time, with everything dark except the part it's about.
    The app has the same thing for buyers, sellers and bikers in lib/tour.dart. */
import { useEffect, useLayoutEffect, useRef, useState } from 'preact/hooks';
import type { IconName } from './icons';
import { go, useStep } from './router';
import { Ic } from './ui';
import { first } from './words';

export type TourName = 'shop-form' | 'shop' | 'bike-form' | 'bike';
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

const shopForm = (food: boolean): Step[] => {
  const what = food ? 'kitchen' : 'shop';
  return [
    { icon: food ? 'pot' : 'shop', title: `Let’s set up your ${what}`, text: 'It takes a minute or two, and you can change all of it later.' },
    { on: [near(food ? 'Kitchen name' : 'Shop name')], title: `Name your ${what}`, text: 'Use the name people already know you by. It goes on your sign.' },
    { on: [near('What do you mostly')], title: food ? 'Your main dish' : 'What you sell most', text: food ? 'Pick the closest one. You can still cook other things.' : 'Pick the closest one. You can still sell other things.' },
    { on: [near(food ? 'Where is your kitchen?' : 'Where is your shop?')], title: 'Where to find you', text: 'Write the road and something close to it. Bikers use this to reach you.' },
    { on: [near('Which days do you open?')], title: 'The days you work', text: 'Tap a day to add it or take it off.' },
    { on: ['.pair'], title: 'Opening and closing time', text: 'Buyers can only order in these hours, so choose times you’ll really be there.' },
    { on: [near(food ? 'Open my kitchen' : 'Open my shop')], title: 'Ready?', text: `Tap this when you’re done, and your ${what} is open.`, end: ['Start', ''] },
  ];
};
const shop = (food: boolean, name: string, some: boolean): Step[] => {
  const what = food ? 'kitchen' : 'shop';
  return [
    { at: '/today', icon: food ? 'pot' : 'shop', title: `Welcome, ${name}`, text: `Your ${what} is open. Here’s a look at where everything is, one thing at a time.` },
    { at: '/today', on: ['.facade .says'], title: 'What to do next', text: 'Look here first when you log in. New orders, messages and anything that needs fixing show up at the top.' },
    { at: '/today', on: [near('Take orders')], title: 'Need a break?', text: 'Switch this off when you can’t take orders. Switch it back on when you can.' },
    { at: '/items', on: ['main .head .btn', 'main .empty .btn'], title: food ? 'Your menu' : 'Your items', text: food ? 'All your dishes live on this page. This button adds more.' : 'Everything you sell lives on this page. This button adds more.' },
    ...(food ? [
      { at: '/items/new', on: ['.newdishes li'], title: 'Add a dish', text: 'Type what it’s called and what you want to get for it. You can add your whole menu at once.' },
      { at: '/items/new', on: ['.newdishes .snap'], title: 'A photo helps', text: 'Tap the circle to add one. If you don’t have a photo yet, buyers see a drawing.' },
      { at: '/items/new', on: ['.savebar .btn'], title: 'Send them to us', text: 'We look at every dish first. You’ll get an email when buyers can order it.' },
    ] : [
      { at: '/items/new', on: ['.photos'], title: 'Take good photos', text: 'Stand near a window or go outside. Show every side, and any mark or scratch.' },
      { at: '/items/new', on: [near('Your price')], title: 'Set your price', text: 'Type what you want to get for it. The price buyers see shows up under it.' },
      { at: '/items/new', on: [near('Is it new or used?')], title: 'New or used', text: 'Say it as it is. Buyers send things back when they’re not what they expected.' },
      { at: '/items/new', on: ['.savebar .btn'], title: 'Send it to us', text: 'We look at every item first. You’ll get an email when buyers can see it.' },
    ]),
    { at: '/orders', on: ['main .tabs'], title: 'Your orders', text: 'New orders come in here. Answer within 1 hour, or the order is cancelled and the buyer gets their money back.' },
    food ? { at: '/orders', icon: 'pot', title: 'Cook it, then call a biker', text: 'Accept the order and start cooking. When it’s packed, tap that it’s ready. A biker takes it to the buyer.' }
      : { at: '/orders', icon: 'cam', title: 'Record it before it goes', text: 'Open the order in the Malete app on your phone and record the item. After that, accept it, and a biker comes to pick it up.' },
    { at: '/messages', on: ['.menu a[href="/messages"]'], title: 'Messages', text: food ? 'Buyers ask what’s in a dish, or how spicy it is. A quick reply often gets you the order.' : 'Buyers ask about size, colour and condition. A quick reply often gets you the sale.' },
    { at: '/sales', on: ['.menu a[href="/sales"]', 'main .head'], title: 'Your sales', text: 'See what sells best, and the money that’s on its way to you. We send it 2 days after the buyer gets their order.' },
    { at: '/shop', on: ['.mypicture'], title: `Show your ${what}`, text: 'Add a photo of the front, or of what you sell. Buyers see it before anything else.' },
    { at: '/shop', on: [near('Which days do you open?')], title: 'Days and hours', text: 'Change them here when your week changes.' },
    { at: '/shop', on: ['main a[href="/verify"]'], title: 'The verified badge', text: `Someone from Malete visits your ${what}, then buyers see a badge beside its name.` },
    { at: '/settings', on: [near('Bank')], title: 'Your bank account', text: 'Fill this in before your first sale, so we know where to send your money.' },
    { at: '/settings', on: ['main .ping'], title: 'Hear about orders', text: 'Turn on alerts and your phone tells you the moment someone buys.' },
    { at: '/settings', on: ['main a[href="/help"]'], title: 'Need a hand?', text: 'Write to the team here. We answer in the same place.' },
    some ? { at: '/today', icon: 'chk', title: 'That’s everything', text: 'You’ll find this tour in Settings if you want to see it again.', end: ['Finish', '/today'] }
      : { at: '/today', on: ['.facade .go'], title: `Now add your first ${food ? 'dishes' : 'item'}`, text: `Your ${what} looks empty until you do. You’ll find this tour in Settings if you want to see it again.`, end: [food ? 'Add dishes' : 'Add an item', '/items/new'] },
  ];
};
const bikeForm = (): Step[] => [
  { icon: 'truck', title: 'Before you start', text: 'Keep your ID close, and your bike too. You’ll take a few photos.' },
  { on: [near('What will you deliver with?')], title: 'What you ride', text: 'Pick yours. We only ask for the papers it needs.' },
  { on: ['.paper'], title: 'Adding a photo', text: 'Tap the box, then use your camera or pick a photo you already have.' },
  { on: [near('Your face')], title: 'Your face', text: 'No cap and no dark glasses. Sellers check it before they hand anything over.' },
  { on: [near('Your ID')], title: 'Your ID', text: 'Put it on something flat, in good light. All four corners should show.' },
  { on: [near('Someone who can speak for you')], title: 'Someone who knows you', text: 'Tell them about it first, because we’ll call them.' },
  { on: [near('Send my application')], title: 'Send it', text: 'We check everything, then email you.', end: ['Start', ''] },
];
const bike = (name: string): Step[] => [
  { at: '/drive', icon: 'truck', title: `Welcome, ${name}`, text: 'You’re approved. Here’s how a delivery goes, from start to finish.' },
  { at: '/drive', on: ['.facade .go'], title: 'Deliveries are in the app', text: 'Open Malete on your phone and tap Start working. It rings when there’s something to deliver.' },
  { at: '/drive', icon: 'bell', title: 'Take it', text: 'You see the shop, where it’s going, and what you earn. The first biker to take it gets it.' },
  { at: '/drive', icon: 'shop', title: 'At the shop', text: 'Watch the seller’s video and look at the item. If it isn’t the same one, leave it and say so in the app.' },
  { at: '/drive', icon: 'lock', title: 'At the door', text: 'Let the buyer look at it first. Then ask for their 4 digits and type them in. That finishes the delivery.' },
  { at: '/drive', on: ['main a[href="/drive/done"]'], title: 'What you’ve done', text: 'Every delivery and what you earned for it is in here.' },
  { at: '/drive/me', on: [near('Bank')], title: 'Your bank account', text: 'Add it now, so we know where to send your money.' },
  { at: '/drive/me', on: [near('Email me about deliveries')], title: 'Emails', text: 'Keep this on and we’ll email you too when there’s something to deliver.' },
  { at: '/drive/me', on: ['main a[href="/drive/help"]'], title: 'Need a hand?', text: 'Write to the team here. We answer in the same place.' },
  { at: '/drive', icon: 'chk', title: 'That’s everything', text: 'You’ll find this tour in My details if you want to see it again. Ride safe.', end: ['Finish', '/drive'] },
];

// ——— Remembering who has seen what. Someone who closes the page halfway carries on from there.

const KEY = 'malete-tours';
let had: Record<string, number> = {};
try { had = JSON.parse(localStorage.getItem(KEY) || '{}'); } catch { /* Private browsing. */ }
const keep = (name: string, i: number) => { had[name] = i; try { localStorage.setItem(KEY, JSON.stringify(had)); } catch { /* Private browsing. */ } };
const DONE = -1;

/** Shows a tour to someone who hasn't seen it. `?tour` in the address shows it again. */
export function Tour({ name, who = '', food = false, some = false }: { name: TourName; who?: string; food?: boolean; /** They have items already. */ some?: boolean }) {
  const [i, setI] = useState<number | null>(null), again = /[?&]tour\b/.test(location.search);
  useEffect(() => {
    if (again) { go(location.pathname, { replace: true, force: true }); setI(0); return; }
    if (had[name] === DONE) return;
    const t = setTimeout(() => { if (!document.querySelector('dialog[open]')) setI(had[name] || 0); }, 500);
    return () => clearTimeout(t);
  }, [name, again]);
  const steps = name === 'shop-form' ? shopForm(food) : name === 'shop' ? shop(food, first(who), some) : name === 'bike-form' ? bikeForm() : bike(first(who));
  if (i === null) return null;
  return <Guide steps={steps} i={Math.min(i, steps.length - 1)} onStep={(n) => { keep(name, n); setI(n); }} onEnd={(to) => { keep(name, DONE); setI(null); if (to) go(to, { replace: true, force: true }); }} />;
}

const px = (o: object) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, `${Math.round(v as number)}px`]));
interface Box { left: number; top: number; width: number; height: number }
const GAP = 14;

function Guide({ steps, i, onStep, onEnd }: { steps: Step[]; i: number; onStep: (n: number) => void; onEnd: (to?: string) => void }) {
  const s = steps[i], box = useRef<HTMLDialogElement>(null), bubble = useRef<HTMLDivElement>(null), next = useRef<HTMLButtonElement>(null), [hole, setHole] = useState<Box | null>(null), [ready, setReady] = useState(false), [size, setSize] = useState({ w: 0, h: 0 });
  const last = i === steps.length - 1, home = steps[0].at, out = useRef(false), end = (to?: string) => { if (!out.current) { out.current = true; box.current?.close(); onEnd(to); } };
  useLayoutEffect(() => { box.current!.showModal(); const c = document.documentElement.classList; c.add('touring'); return () => c.remove('touring'); }, []);
  // Back closes it.
  useStep(true, () => end());
  useEffect(() => { const away = () => end(); addEventListener('popstate', away); return () => removeEventListener('popstate', away); }, []);
  useEffect(() => {
    let tries = 0, moved = false, timer = 0;
    setReady(false);
    if (s.at && location.pathname !== s.at) go(s.at, { replace: true, force: true });
    const look = () => {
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
      setReady(true);
      timer = window.setTimeout(look, 250);
    };
    look();
    return () => clearTimeout(timer);
  }, [i]);
  useLayoutEffect(() => { const b = bubble.current!; if (b.offsetWidth !== size.w || b.offsetHeight !== size.h) setSize({ w: b.offsetWidth, h: b.offsetHeight }); });
  useEffect(() => { if (ready) next.current?.focus({ preventScroll: true }); }, [ready, i]);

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
        <p class="count-of"><span class="sr">Step </span>{i + 1} of {steps.length}</p>
        {!hole && s.icon && <span class="blob"><Ic name={s.icon} size={30} /></span>}
        <h2 id="guide-t">{s.title}</h2><p id="guide-p">{s.text}</p>
        <div class="turns">{!last && <button type="button" class="link" onClick={() => end(home)}>Skip</button>}<span />{i > 0 && <button type="button" class="btn soft small" onClick={() => onStep(i - 1)}>Back</button>}<button type="button" class="btn small" ref={next} onClick={on}>{last ? s.end?.[0] ?? 'Finish' : 'Next'}</button></div>
      </div>
    </dialog>
  );
}
/** For Settings: the way back into it. */
export const TourLink = ({ to }: { to: string }) => <a class="row boxed" href={`${to}?tour`}><span class="blob"><Ic name="eye" /></span><span><b>Take the tour</b><small>See where everything is</small></span><Ic name="right" size={20} /></a>;
