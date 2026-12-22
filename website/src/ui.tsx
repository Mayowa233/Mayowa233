import type { ComponentChildren, TargetedEvent } from 'preact';
import { useEffect, useId, useRef, useState } from 'preact/hooks';
import { goods, packedBag, rider } from './art';
import { badgePath, icons, type IconName } from './icons';

export const Ic = ({ name, size = 24 }: { name: IconName; size?: number }) => (
  <svg class="ic" width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d={icons[name]} /></svg>
);
export const Badge = ({ size = 22 }: { size?: number }) => (
  <svg class="tick" width={size} height={size} viewBox="0 0 24 24" role="img" aria-label="Verified"><path d={badgePath} fill="var(--violet)" /><path d="M8 12.2l2.700 2.700L16 9.500" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" /></svg>
);
export const Draw = ({ what }: { what: 'rider' | 'bag' }) => <div class={`draw ${what}`} dangerouslySetInnerHTML={{ __html: what === 'rider' ? rider : packedBag }} />;

/** An item's photo, standing in a small doorway. */
export const Thumb = ({ src, size = 64, tone = 'lilac', shut = false }: { src?: string; size?: number; tone?: string; shut?: boolean }) => (
  <span class={`thumb${shut ? ' shut' : ''}`} style={{ '--s': `${size}px`, background: `var(--${tone})` }}>
    {src ? <img src={src} alt="" class={src.startsWith('data:') ? 'full' : ''} /> : <Ic name="photo" />}
  </span>
);
const tones: Record<string, string> = { Shoes: 'lilac', Clothes: 'sage', Bags: 'sky', Gadgets: 'sand', Drinks: 'blush', Home: 'sand', Accessories: 'sky' };
export const toneOf = (kind?: string) => tones[kind ?? ''] ?? 'lilac';

/** The seller's shop, drawn like the logo. The door is open when the shop is. */
export function ShopFront({ name, kind, open, badge }: { name: string; kind: string; open: boolean; badge?: boolean }) {
  const g = goods[kind] ?? goods.Clothes, sign = useRef<HTMLDivElement>(null);
  useEffect(() => {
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
    document.fonts?.ready.then(() => fit());
    const watch = new ResizeObserver(fit);
    watch.observe(sign.current!.parentElement!);
    document.fonts?.addEventListener('loadingdone', fit);
    return () => { watch.disconnect(); document.fonts?.removeEventListener('loadingdone', fit); };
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
  type?: 'text' | 'tel'; inputMode?: 'numeric'; autocomplete?: string; maxLength?: number; value?: string;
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
    <div class="pills">{options.map((o) => <label class="pill" key={o}><input type="radio" name={name} checked={value === o} onChange={() => onPick(o)} />{o}</label>)}</div>
    {error && <p class="error" role="alert">{error}</p>}
  </fieldset>
);
export const Switch = ({ on, onChange, label, children }: { on: boolean; onChange: (v: boolean) => void; label: string; children?: ComponentChildren }) => (
  <label class="switch"><span><b>{label}</b>{children && <small>{children}</small>}</span><input type="checkbox" role="switch" checked={on} onChange={(e) => onChange(e.currentTarget.checked)} /></label>
);

/** After a failed save, goes to the first box that needs fixing. */
export const toFirstError = () => requestAnimationFrame(() => requestAnimationFrame(() => {
  const el = document.querySelector<HTMLElement>('.field.wrong :is(input, textarea, select)');
  el?.focus({ preventScroll: true });
  el?.closest('.field')?.scrollIntoView({ block: 'center', behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
}));

export function Sheet({ title, onClose, children }: { title: string; onClose: () => void; children: ComponentChildren }) {
  const box = useRef<HTMLDialogElement>(null), id = useId();
  useEffect(() => { box.current!.showModal(); }, []);
  return (
    <dialog ref={box} class="sheet" aria-labelledby={id} onClose={onClose} onClick={(e) => { if (e.target === box.current) box.current?.close(); }}>
      <div><header><h2 id={id}>{title}</h2><button class="icon" aria-label="Close" onClick={() => box.current!.close()}><Ic name="x" /></button></header>{children}</div>
    </dialog>
  );
}

/** Makes a photo small enough to keep in the browser. */
export async function shrink(file: File, max = 900): Promise<string> {
  const url = URL.createObjectURL(file);
  try {
    const img = new Image();
    img.src = url;
    await img.decode();
    const k = Math.min(1, max / Math.max(img.naturalWidth, img.naturalHeight)), c = document.createElement('canvas');
    c.width = Math.max(1, Math.round(img.naturalWidth * k));
    c.height = Math.max(1, Math.round(img.naturalHeight * k));
    const g = c.getContext('2d')!;
    g.fillStyle = '#fff';
    g.fillRect(0, 0, c.width, c.height);
    g.drawImage(img, 0, 0, c.width, c.height);
    return c.toDataURL('image/jpeg', .78);
  } finally {
    URL.revokeObjectURL(url);
  }
}
