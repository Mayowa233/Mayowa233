import type { ComponentChildren, TargetedEvent } from 'preact';
import { useLayoutEffect, useId, useRef, useState } from 'preact/hooks';
import { drawing, packedBag, rider, type Side } from './art';
import { fitSign } from './sign';
import { FAR, sendPhoto, useBusy } from './api';
import { badgePath, icons, type IconName } from './icons';
import { useStep } from './router';
import { hideToast, small, toast, toastNow } from './words';

export const Ic = ({ name, size = 24 }: { name: IconName; size?: number }) => (
  <svg class="ic" width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d={icons[name]} /></svg>
);
export const Badge = ({ size = 22 }: { size?: number }) => (
  <svg class="tick" width={size} height={size} viewBox="0 0 24 24" role="img" aria-label="Verified"><path d={badgePath} fill="var(--main)" /><path d="M8 12.2l2.700 2.700L16 9.500" fill="none" stroke="var(--on)" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" /></svg>
);
export const Draw = ({ what }: { what: 'rider' | 'bag' }) => <div class={`draw ${what}`} dangerouslySetInnerHTML={{ __html: what === 'rider' ? rider : packedBag }} />;

/** A photo that's never cut: all of it, in front of a soft copy that fills the space around it. */
export const Photo = ({ src, alt = '', lazy }: { src: string; alt?: string; lazy?: boolean }) => <><img src={src} class="soft-back" alt="" aria-hidden="true" loading={lazy ? 'lazy' : undefined} /><img src={src} class="full" alt={alt} loading={lazy ? 'lazy' : undefined} /></>;
/** An item's photo. */
export const Thumb = ({ src, size = 64, tone = 'peach', shut = false }: { src?: string; size?: number; tone?: string; shut?: boolean }) => (
  <span class={`thumb${shut ? ' shut' : ''}`} style={{ '--s': `${size}px`, background: `var(--t-${tone})` }}>
    {src ? <Photo src={small(src)} lazy /> : <Ic name="photo" />}
  </span>
);
const tones: Record<string, string> = { Shoes: 'peach', Clothes: 'sage', Bags: 'sky', Gadgets: 'sand', Drinks: 'blush', Home: 'sand', Accessories: 'sky', Rice: 'sand', Swallow: 'sage', Grills: 'blush', Snacks: 'peach', Breakfast: 'sand' };
export const toneOf = (kind?: string) => tones[kind ?? ''] ?? 'peach';

/** A shop as buyers see it: its own picture, or our drawing with its name on the sign. */
export function ShopFront({ name, side = 'market', photo, open = true, badge, children }: { name: string; side?: Side; photo?: string; open?: boolean; badge?: boolean; children?: ComponentChildren }) {
  const sign = useRef<HTMLSpanElement>(null);
  // Long names get smaller letters: before it's first shown, and again when the picture or the font changes size.
  useLayoutEffect(() => {
    const board = sign.current;
    if (!board) return;
    const fit = () => fitSign(board);
    fit();
    addEventListener('resize', fit);
    const watch = 'ResizeObserver' in window ? new ResizeObserver(fit) : null; // Not in phones from before 2019.
    watch?.observe(board);
    watch?.observe(board.firstElementChild!);
    return () => { removeEventListener('resize', fit); watch?.disconnect(); };
  }, [name, badge, photo, side]);
  return (
    <div class={`front${open ? '' : ' shut'}`}>
      {photo ? <Photo src={photo} /> : <img src={drawing[side]} alt="" width="1200" height="750" />}
      {!photo && <span class="sign" ref={sign} aria-hidden="true"><span>{name || (side === 'food' ? 'Your kitchen' : 'Your shop')}{badge && <Badge />}</span></span>}
      {!open && <b class="shutnote">Closed</b>}
      {children}
    </div>
  );
}

/** How well a shop's video matches the listing. */
export const Score = ({ o }: { o: { score: number | null; checking?: boolean; look: string[] } }) => (o.checking ? <p class="aside"><Ic name="clock" size={20} />Checking the video</p> : o.score === null ? null
  : <div class={`scored ${o.score >= 75 ? 'good' : o.score >= 50 ? 'fair' : 'low'}`}><b>{o.score}%</b><div><span>{o.score >= 75 ? 'It matches the listing' : o.score >= 50 ? 'It partly matches the listing' : 'It may be the wrong item'}</span>{o.look.map((t) => <small key={t}>{t}</small>)}</div></div>);

export const Empty = ({ title, icon = 'bag', children, action }: { title: string; icon?: IconName; children: ComponentChildren; action?: ComponentChildren }) => (
  <div class="empty"><span class="blob"><Ic name={icon} size={34} /></span><h2>{title}</h2><p>{children}</p>{action}</div>
);

export const Head = ({ title, back, children, as: H = 'h1' }: { title: string; back?: string; as?: 'h1' | 'h2'; children?: ComponentChildren }) => (
  <header class="head">{back && <a class="icon" href={back} data-back aria-label="Back"><Ic name="back" /></a>}<H>{title}</H>{children}</header>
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
  const box = document.querySelector('.field.wrong'), el = box?.querySelector<HTMLElement>(':is(input:not([type=file]), textarea, select)') ?? box?.querySelector<HTMLElement>(':is(input, button)');
  el?.focus({ preventScroll: true });
  el?.closest('.field')?.scrollIntoView({ block: 'center', behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
}));

/** Google's own mark. */
export const Google = () => <svg viewBox="0 0 48 48" width="20" height="20" aria-hidden="true"><path fill="#EA4335" d="M24 9.500c3.540 0 6.710 1.220 9.210 3.600l6.850-6.850C35.900 2.380 30.470 0 24 0 14.620 0 6.510 5.380 2.560 13.220l7.980 6.190C12.430 13.720 17.740 9.500 24 9.500z" /><path fill="#4285F4" d="M46.980 24.550c0-1.570-.150-3.090-.380-4.550H24v9.020h12.940c-.580 2.960-2.260 5.480-4.780 7.180l7.730 6c4.510-4.180 7.090-10.360 7.090-17.650z" /><path fill="#FBBC05" d="M10.530 28.590c-.480-1.450-.760-2.990-.760-4.590s.270-3.140.760-4.590l-7.980-6.190C.920 16.460 0 20.120 0 24c0 3.880.920 7.540 2.560 10.780l7.970-6.190z" /><path fill="#34A853" d="M24 48c6.480 0 11.930-2.130 15.890-5.810l-7.730-6c-2.150 1.450-4.920 2.300-8.160 2.300-6.260 0-11.570-4.220-13.470-9.910l-7.980 6.190C6.510 42.620 14.620 48 24 48z" /></svg>;

/** Opens the phone app at one of its pages. A computer has no such app, so there it says where to look. */
export const InApp = ({ to, class: c, children }: { to: string; class: string; children: ComponentChildren }) => (
  <a class={c} href={`malete://${to}`} onClick={() => { setTimeout(() => { if (document.visibilityState === 'visible' && document.hasFocus()) toast('Open Malete on your phone to do this'); }, 1500); }}>{children}</a>
);

export function Sheet({ title, onClose, children }: { title: string; onClose: () => void; children: ComponentChildren }) {
  const box = useRef<HTMLDialogElement>(null), id = useId(), ended = useRef(false);
  // The browser says a sheet has closed a little after it has, when the next one may already be asked for.
  const end = () => { if (!ended.current) { ended.current = true; onClose(); } };
  useLayoutEffect(() => { box.current!.showModal(); }, []);
  useStep(true, () => { box.current?.close(); end(); });
  return (
    <dialog ref={box} class="sheet" aria-labelledby={id} onClose={end} onClick={(e) => { if (e.target === box.current) box.current?.close(); }}>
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
      <span class="hole">{value ? <Photo src={small(value)} /> : <Ic name={icon} size={28} />}</span>
      <span><b>{label}</b><small>{hint}</small></span><u>{busy ? 'Adding…' : value ? 'Change' : 'Add'}</u></label>
      {error && <p class="error" role="alert">{error}</p>}</div>
  );
}
export const Toasts = () => (toastNow ? <div class="toast" role="status"><span>{toastNow.text}</span>{toastNow.undo && <button onClick={() => { toastNow?.undo?.(); hideToast(); }}>Undo</button>}</div> : null);

/** What shows before the first answer from the server, or when there isn't one. */
export function Waiting({ phase, why, retry }: { phase: string; why: string; retry: () => void }) {
  if (phase === 'starting') return <div class="wait" role="status"><img src="/mark.svg?2" alt="" width="64" height="64" /><span class="sr">Opening</span></div>;
  return <main class="wait">{phase === 'stopped' ? <Empty title="This page is closed for now">{why}</Empty> : <Empty title="We can’t reach Malete Marketplace" action={<button class="btn" onClick={retry}>Try again</button>}>{navigator.onLine ? why || FAR : 'Check your connection. Nothing you’ve saved is lost.'}</Empty>}</main>;
}
