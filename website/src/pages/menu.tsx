/** A kitchen adds its menu: a name and a price for each dish, and a photo if there is one. */
import { useEffect, useRef, useState } from 'preact/hooks';
import { kinds } from '../art';
import { sendPhoto, useBusy, type Bad, type Problem } from '../api';
import { go, setDirty } from '../router';
import { count, drawn, naira, now, saveItem, small, toast, withFee } from '../store';
import { Head, Ic, toFirstError } from '../ui';
import { Count, money, number } from './items';

/** Where a dish goes on the menu, from what it's called. The first match counts, so “rice and chicken” is rice. */
const sorts: [string, RegExp][] = [
  ['Grills', /pepper ?soup/],
  ['Swallow', /amala|\beba\b|garri|fufu|pounded|poundo|iyan|semo|tuwo|swallow|lafun|starch|wheat|ewedu|gbegiri|abula|egusi|ogbono|\befo\b|okro|okra|banga|oha|bitter ?leaf|vegetable soup|\bsoup\b/],
  ['Snacks', /\bpies?\b|roll|puff|burger|shawarma|chin ?chin|dough ?nut|donut|(?:^|[^n])cake|chips|fries|pizza|samosa|ice ?cream|parfait|pop ?corn|cookie|biscuit|hot ?dog|buns?\b|kilishi/],
  ['Rice', /rice|jollof|ofada|spag|pasta|macaroni|noodle|indomie|beans|\bewa\b/],
  ['Breakfast', /akara|\bpap\b|\bogi\b|akamu|bread|toast|egg|pancake|m[ao]i ?m[ao]i|moin|\boats?\b|yam|custard|corn ?flakes|sandwich|ekuru|\beko\b|agidi/],
  ['Drinks', /zobo|kunu|water|juice|drink|coke|coca|fanta|sprite|pepsi|malt|\btea\b|coffee|smoothie|chapman|yogh?urt|fura|soda|mineral|lemonade|tiger ?nut|shake|7 ?up/],
  ['Grills', /suya|grill|barbecue|bbq|roast|asun|fish|chicken|turkey|meat|beef|goat|gizzard|wings?|ponmo|nkwobi|kebab|snail|boli/],
  ['Snacks', /plantain|dodo|mosa|fruit/],
];
export const sortOf = (name: string) => sorts.find(([, has]) => has.test(name.toLowerCase()))?.[0];

interface Row { key: number; name: string; price: string; /** What the seller chose. Until then it follows the name. */ kind: string; photo: string; adding: boolean; bad: Bad; ask: string[]; sure: boolean }
let last = 0;
const blank = (more: Partial<Row> = {}): Row => ({ key: ++last, name: '', price: '', kind: '', photo: '', adding: false, bad: {}, ask: [], sure: false, ...more });
const empty = (r: Row) => !r.name.trim() && !r.price && !r.photo && !r.adding;
const kindOf = (r: Row) => r.kind || sortOf(r.name) || now().shop.kind;

/** What's typed is kept for this tab, because a phone short of memory closes the page while its camera is open. */
const KEPT = 'malete-menu';
const keep = (rows: Row[]) => { try { if (rows.some((r) => !empty(r))) sessionStorage.setItem(KEPT, JSON.stringify(rows.filter((r) => !empty(r)).map(({ name, price, kind, photo }) => ({ name, price, kind, photo })))); else sessionStorage.removeItem(KEPT); } catch { /* Private browsing. */ } };
const kept = (): Row[] => { try { return (JSON.parse(sessionStorage.getItem(KEPT) || '[]') as Partial<Row>[]).map(blank); } catch { return []; } };
const start = () => { const had = kept(); return [...had, ...Array.from({ length: Math.max(1, 3 - had.length) }, () => blank())]; };

export function MenuPage() {
  const [rows, setRows] = useState<Row[]>(start), [each, setEach] = useState(20), [busy, run] = useBusy(), at = useRef(rows), box = useRef<HTMLUListElement>(null);
  at.current = rows;
  useEffect(() => { setDirty(() => at.current.some((r) => !empty(r))); return () => { setDirty(null); keep([]); }; }, []);
  useEffect(() => keep(rows), [rows]);
  const edit = (key: number, more: Partial<Row>) => setRows((all) => all.map((r) => (r.key === key ? { ...r, ...more } : r)));
  const { fee } = now(), ready = rows.filter((r) => !empty(r)), sending = rows.some((r) => r.adding);

  const picture = async (key: number, f: File) => {
    edit(key, { adding: true, bad: {} });
    try { edit(key, { photo: await sendPhoto(f), adding: false, ask: [], sure: false }); } catch (e) { edit(key, { adding: false, bad: { photos: (e as Problem).message } }); }
  };
  /** One dish for each photo, starting with the dishes nothing was written for. */
  const pictures = async (files: FileList | null) => {
    const all = [...(files ?? [])].slice(0, 30), free = rows.filter(empty).slice(0, all.length), more = all.slice(free.length).map(() => blank());
    if (more.length) setRows((r) => [...r, ...more]);
    const to = [...free, ...more];
    await Promise.all([0, 1, 2].map(async (lane) => { for (let i = lane; i < all.length; i += 3) await picture(to[i].key, all[i]); }));
  };
  const add = () => {
    setRows((r) => [...r, blank()]);
    requestAnimationFrame(() => requestAnimationFrame(() => box.current?.querySelector<HTMLInputElement>('li:last-child .input')?.focus()));
  };

  const send = (e: Event) => {
    e.preventDefault();
    if (busy || sending) return;
    const wrong = (r: Row): Bad => ({ ...(r.name.trim().length < 3 && { name: 'What is it called?' }), ...(number(r.price) < 50 && { price: 'Set a price' }) });
    const look = ready.length ? ready : rows.slice(0, 1), bad = new Map(look.map((r) => [r.key, wrong(r)] as const).filter(([, b]) => Object.keys(b).length));
    setRows((all) => all.filter((r) => !ready.length || !empty(r)).map((r) => ({ ...r, bad: bad.get(r.key) ?? {} })));
    if (bad.size) return toFirstError();
    run(async () => {
      let sent = 0, left = 0, first = '';
      try {
        for (const r of ready) {
          try {
            const a = await saveItem({ name: r.name.trim(), kind: kindOf(r), about: '', price: number(r.price), was: 0, photos: r.photo ? [r.photo] : [], stock: [{ label: '', left: each }], sure: r.sure });
            if (a.ask) { left++; edit(r.key, { ask: a.ask.list }); continue; }
            sent++; first ||= r.name.trim();
            setRows((all) => all.filter((x) => x.key !== r.key));
          } catch (x) {
            const p = x as Problem;
            if (!p.fields || !Object.keys(p.fields).length) throw x;
            left++; edit(r.key, { bad: p.fields });
          }
        }
      } finally { if (sent && (left || sent < ready.length)) toast(`${count(sent, 'dish', 'dishes')} sent`); }
      if (left) return toFirstError();
      at.current = [];
      go('/items', { force: true });
      toast(sent === 1 ? `${first} sent. We’ll tell you when buyers can see it.` : `${sent} dishes sent. We’ll tell you when buyers can see them.`);
    });
  };

  return (
    <>
      <Head title="Add dishes" back="/items" />
      <form class="page adding" noValidate onSubmit={send}>
        <ul class="newdishes" ref={box}>{rows.map((r, n) => {
          const kind = kindOf(r), price = number(r.price), id = `d${r.key}`, called = r.name.trim() || `dish ${n + 1}`;
          return (
            <li key={r.key} class={`field${Object.keys(r.bad).length || r.ask.length ? ' wrong' : ''}`}>
              <label class={`snap${r.photo ? ' has' : ''}${r.adding ? ' busy' : ''}`}><input type="file" accept="image/*" disabled={r.adding || busy} aria-label={`${r.photo ? 'Change the' : 'Add a'} photo of ${called}`} onChange={(e) => { const i = e.currentTarget, f = i.files?.[0]; if (f) picture(r.key, f).then(() => { i.value = ''; }); }} />
                <img src={r.photo ? small(r.photo) : drawn(kind)} alt="" /><i><Ic name="cam" size={17} /></i></label>
              <div>
                <input id={id} class="input" aria-label={`Name of dish ${n + 1}`} placeholder={['Jollof rice and chicken', 'Amala and ewedu', 'Cold zobo'][n] ?? 'Another dish'} maxLength={48} value={r.name} aria-invalid={r.bad.name ? 'true' : undefined} onInput={(e) => edit(r.key, { name: e.currentTarget.value, ask: [], sure: false, bad: {} })} />
                <span class="money"><b>₦</b><input class="input" inputMode="numeric" aria-label={`Price of ${called}`} placeholder="Price" value={r.price && Number(r.price).toLocaleString('en-NG')} aria-invalid={r.bad.price ? 'true' : undefined} onInput={(e) => edit(r.key, { price: money(e.currentTarget.value), ask: [], sure: false, bad: {} })} /></span>
                <select class="input" aria-label={`Where ${called} goes on your menu`} value={kind} onChange={(e) => edit(r.key, { kind: e.currentTarget.value })}>{kinds.food.map((k) => <option key={k}>{k}</option>)}</select>
                {(price > 0 || r.photo || r.adding) && <p class="hint">{r.adding ? 'Adding the photo…' : price > 0 ? `Buyers pay ${naira(withFee(price, fee))}` : ''}{r.photo && !r.adding && <button type="button" class="link" onClick={() => edit(r.key, { photo: '', bad: {}, ask: [] })}>Remove photo</button>}</p>}
                {Object.values(r.bad).map((t) => <p class="error" role="alert" key={t}>{t}</p>)}
                {r.ask.length > 0 && <div class="asks" role="alert">{r.ask.map((t) => <p class="error" key={t}>{t}</p>)}<button type="button" class="pill" aria-pressed={r.sure} onClick={() => edit(r.key, { sure: !r.sure })}>{r.sure && <Ic name="chk" size={18} />}It’s right, send it</button></div>}
              </div>
              <button type="button" class="icon" aria-label={`Remove ${called}`} disabled={busy} onClick={() => setRows((all) => (all.length > 1 ? all.filter((x) => x.key !== r.key) : [blank()]))}><Ic name="x" size={20} /></button>
            </li>);
        })}</ul>
        <div class="morerows"><button type="button" class="btn soft" onClick={add}><Ic name="plus" size={20} />Another dish</button>
          <label class="btn soft"><input type="file" accept="image/*" multiple disabled={sending || busy} onChange={(e) => { const i = e.currentTarget; pictures(i.files).then(() => { i.value = ''; }); }} /><Ic name="photo" size={20} />Add from photos</label></div>
        <div class="counts serve"><b>Portions of each</b><Count n={each} label="of each dish" onChange={(n) => setEach(Math.max(1, n))} /></div>
        <div class="savebar"><button class="btn" disabled={busy || sending}>{busy ? 'Sending…' : sending ? 'Adding photos…' : ready.length > 1 ? `Send ${ready.length} dishes` : 'Send'}</button></div>
      </form>
    </>
  );
}
