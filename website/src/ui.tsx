import type { ComponentChildren, TargetedEvent } from 'preact';
import { useLayoutEffect, useId, useRef, useState } from 'preact/hooks';
import { goods, packedBag, rider } from './art';
import { sendPhoto, useBusy } from './api';
import { badgePath, icons, type IconName } from './icons';
import { hideToast, small, toastNow } from './words';

export const Ic = ({ name, size = 24 }: { name: IconName; size?: number }) => (
  <svg class="ic" width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d={icons[name]} /></svg>
);
export const Badge = ({ size = 22 }: { size?: number }) => (
  <svg class="tick" width={size} height={size} viewBox="0 0 24 24" role="img" aria-label="Verified"><path d={badgePath} fill="var(--violet)" /><path d="M8 12.2l2.700 2.700L16 9.500" fill="none" stroke="var(--on)" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" /></svg>
);
export const Draw = ({ what }: { what: 'rider' | 'bag' }) => <div class={`draw ${what}`} dangerouslySetInnerHTML={{ __html: what === 'rider' ? rider : packedBag }} />;

/** An item's photo, standing in a small doorway. */
export const Thumb = ({ src, size = 64, tone = 'lilac', shut = false }: { src?: string; size?: number; tone?: string; shut?: boolean }) => (
  <span class={`thumb${shut ? ' shut' : ''}`} style={{ '--s': `${size}px`, background: `var(--t-${tone})` }}>
    {src ? <img src={small(src)} class="full" alt="" loading="lazy" /> : <Ic name="photo" />}
  </span>
);
const tones: Record<string, string> = { Shoes: 'lilac', Clothes: 'sage', Bags: 'sky', Gadgets: 'sand', Drinks: 'blush', Home: 'sand', Accessories: 'sky' };
export const toneOf = (kind?: string) => tones[kind ?? ''] ?? 'lilac';

/** The seller's shop, drawn like the logo. The door is open when the shop is. */
export function ShopFront({ name, kind, open, badge }: { name: string; kind: string; open: boolean; badge?: boolean }) {
  const g = goods[kind] ?? goods.Clothes, sign = useRef<HTMLDivElement>(null);
  // Before it's first shown, and again when the letters change size because the font has arrived.
  useLayoutEffect(() => {
    const fit = () => {
      const board = sign.current;
      if (!board) return;
      const text = board.firstElementChild as HTMLElement;
      board.style.fontSize = '';
      const size = parseFloat(getComputedStyle(board).fontSize);
      const room = board.clientWidth - parseFloat(getComputedStyle(board).paddingLeft) * 2 - (badge ? size * 1.1 : 0);
      if (text.scrollWidth > room) board.style.fontSize = `calc(33 * var(--u) * ${(room / text.scrollWidth) * .97})`;
    };
    fit();
    if (!('ResizeObserver' in window)) return; // Phones from before 2019.
    const watch = new ResizeObserver(fit);
    watch.observe(sign.current!.parentElement!);
    watch.observe(sign.current!.firstElementChild!);
    return () => watch.disconnect();
  }, [name, badge]);
  return (
    <div class={`shop${open ? ' open' : ''}`} aria-hidden="true">
      <div class="arch window"><img class="good w1" src={`/img/${g[1]}.webp`} alt="" /></div>
      <div class="arch front"><img class="good d" src={`/img/${g[0]}.webp`} alt="" /><div class="leaf">{!open && <div class="plate">Closed</div>}</div></div>
      <div class="sign" ref={sign}><span>{name || 'Your shop'}</span>{badge && <Badge />}</div>
    </div>
  );
}

export const Empty = ({ title, children, action }: { title: string; children: ComponentChildren; action?: ComponentChildren }) => (
  <div class="empty"><span class="arches"><i /><i /></span><h2>{title}</h2><p>{children}</p>{action}</div>
);

export const Head = ({ title, back, children, as: H = 'h1' }: { title: string; back?: string; as?: 'h1' | 'h2'; children?: ComponentChildren }) => (
  <header class="head">{back && <a class="icon" href={back} aria-label="Back"><Ic name="back" /></a>}<H>{title}</H>{children}</header>
);

interface FieldProps {
  label: string; hint?: ComponentChildren; error?: string; optional?: boolean;
  type?: 'text' | 'tel' | 'email'; inputMode?: 'numeric'; placeholder?: string; autocomplete?: string; maxLength?: number; value?: string;
  onInput?: (e: TargetedEvent<HTMLInputElement>) => void; onBlur?: () => void;
  /** Draws something other than a plain text box, with the ids that tie it to its label. */
  children?: (p: { id: string; 'aria-invalid'?: 'true'; 'aria-describedby'?: string }) => ComponentChildren;
}
export function Field({ label, hint, error, optional, children, ...input }: FieldProps) {
  const id = useId(), about = error || hint ? `${id}-about` : undefined;
  const p = { id, 'aria-invalid': error ? ('true' as const) : undefined, 'aria-describedby': about };
  return (
    <div class={`field${error ? ' wrong' : ''}`}>
      <label for={id}>{label}{optional && <span> optional</span>}</label>
      {children ? children(p) : <input class="input" {...(input as object)} {...p} />}
      {about && <p id={about} class={error ? 'error' : 'hint'} role={error ? 'alert' : undefined}>{error || hint}</p>}
    </div>
  );
}
export function Password({ label, value, onInput, error, hint, auto }: { label: string; value: string; onInput: (v: string) => void; error?: string; hint?: string; auto: 'new-password' | 'current-password' }) {
  const [shown, show] = useState(false);
  return (
    <Field label={label} error={error} hint={hint}>
      {(p) => <span class="secret"><input class="input" {...({ type: shown ? 'text' : 'password' } as object)} autocomplete={auto} value={value} onInput={(e) => onInput(e.currentTarget.value)} {...p} /><button type="button" onClick={() => show(!shown)} aria-label={shown ? 'Hide password' : 'Show password'}>{shown ? 'Hide' : 'Show'}</button></span>}
    </Field>
  );
}
export const Pick = ({ label, name, options, value, onPick, error }: { label: string; name: string; options: readonly string[]; value: string; onPick: (v: string) => void; error?: string }) => (
  <fieldset class={`field${error ? ' wrong' : ''}`}><legend>{label}</legend>
    <div class="pills">{options.map((o) => <label class={`pill${value === o ? ' on' : ''}`} key={o}><input type="radio" name={name} checked={value === o} onChange={() => onPick(o)} />{o}</label>)}</div>
    {error && <p class="error" role="alert">{error}</p>}
  </fieldset>
);
/** A box to tick, with a few words about what it means. */
export const Tick = ({ on, onChange, label, children, error }: { on: boolean; onChange: (v: boolean) => void; label: ComponentChildren; children?: ComponentChildren; error?: string }) => (
  <div class={`field ticked${error ? ' wrong' : ''}`}><label class={on ? 'on' : ''}><input type="checkbox" checked={on} onChange={(e) => onChange(e.currentTarget.checked)} aria-invalid={error ? 'true' : undefined} /><span><b>{label}</b>{children && <small>{children}</small>}</span></label>
    {error && <p class="error" role="alert">{error}</p>}</div>
);
export const Switch = ({ on, onChange, label, children }: { on: boolean; onChange: (v: boolean) => void; label: string; children?: ComponentChildren }) => (
  <label class="switch"><span><b>{label}</b>{children && <small>{children}</small>}</span><input type="checkbox" role="switch" checked={on} onChange={(e) => onChange(e.currentTarget.checked)} /></label>
);

/** After a failed save, goes to the first box that needs fixing. */
export const toFirstError = () => requestAnimationFrame(() => requestAnimationFrame(() => {
  const el = document.querySelector<HTMLElement>('.field.wrong :is(input, textarea, select, button)');
  el?.focus({ preventScroll: true });
  el?.closest('.field')?.scrollIntoView({ block: 'center', behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
}));

export function Sheet({ title, onClose, children }: { title: string; onClose: () => void; children: ComponentChildren }) {
  const box = useRef<HTMLDialogElement>(null), id = useId();
  useLayoutEffect(() => { box.current!.showModal(); }, []);
  return (
    <dialog ref={box} class="sheet" aria-labelledby={id} onClose={onClose} onClick={(e) => { if (e.target === box.current) box.current?.close(); }}>
      <div><header><h2 id={id}>{title}</h2><button class="icon" aria-label="Close" onClick={() => box.current!.close()}><Ic name="x" /></button></header>{children}</div>
    </dialog>
  );
}

/** A photo to send, like an ID or the front of a shop. It's sent as soon as it is chosen. */
export function Paper({ label, hint, icon = 'cam', kind, value, onValue, error, camera }: { label: string; hint: string; icon?: IconName; kind: 'photo' | 'private'; value: string; onValue: (url: string) => void; error?: string; camera?: 'user' | 'environment' }) {
  const [busy, run] = useBusy();
  return (
    <div class={`field paper${error ? ' wrong' : ''}`}><label>
      <input type="file" accept="image/*" capture={camera} disabled={busy} onChange={(e) => { const box = e.currentTarget, f = box.files?.[0]; if (f) run(async () => onValue(await sendPhoto(f, kind))).then(() => { box.value = ''; }); }} />
      <span class="hole">{value ? <img src={small(value)} alt="" /> : <Ic name={icon} size={28} />}</span>
      <span><b>{label}</b><small>{hint}</small></span><u>{busy ? 'Adding…' : value ? 'Change' : 'Add'}</u></label>
      {error && <p class="error" role="alert">{error}</p>}</div>
  );
}
export const Toasts = () => (toastNow ? <div class="toast" role="status"><span>{toastNow.text}</span>{toastNow.undo && <button onClick={() => { toastNow?.undo?.(); hideToast(); }}>Undo</button>}</div> : null);

/** What shows before the first answer from the server, or when there isn't one. */
export function Waiting({ phase, why, retry }: { phase: string; why: string; retry: () => void }) {
  if (phase === 'starting') return <div class="wait" role="status"><img src="/mark.svg" alt="" width="64" height="64" /><span class="sr">Opening</span></div>;
  return <main class="wait">{phase === 'stopped' ? <Empty title="This page is closed for now">{why}</Empty> : <Empty title="We can’t reach Malete Marketplace" action={<button class="btn" onClick={retry}>Try again</button>}>Check your connection. Nothing you’ve saved is lost.</Empty>}</main>;
}
