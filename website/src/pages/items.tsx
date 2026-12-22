import { useEffect, useRef, useState } from 'preact/hooks';
import { kinds } from '../art';
import { go, setDirty } from '../router';
import { sendPhoto, useBusy, type Bad, type Problem } from '../api';
import { Film, type Filmed } from '../film';
import { itemBy, left, naira, now, removeItem, saveItem, setStock, showItem, small, toast, type Item, type Stock } from '../store';
import { Empty, Field, Head, Ic, Pick, Sheet, Switch, toFirstError, toneOf } from '../ui';

export const itemSays = (i: Item) => (i.status === 'checking' ? 'Being checked' : i.status === 'fix' ? 'Needs a fix' : i.status === 'refused' ? 'Not accepted' : i.status === 'hidden' ? 'Hidden' : left(i) ? 'Live' : 'Sold out');
const filters = ['All', 'Live', 'Being checked', 'Needs a fix', 'Not accepted', 'Sold out', 'Hidden'];

export function Items() {
  const [show, setShow] = useState('All'), [q, setQ] = useState(''), [counting, setCounting] = useState('');
  const there = filters.filter((f) => f === 'All' || now().items.some((i) => itemSays(i) === f));
  const shown = there.includes(show) ? show : 'All';
  const list = now().items.filter((i) => (shown === 'All' || itemSays(i) === shown) && `${i.name} ${i.kind}`.toLowerCase().includes(q.trim().toLowerCase()));
  return (
    <>
      <Head title="Items">{now().items.length > 0 && <a class="btn small" href="/items/new"><Ic name="plus" size={20} />Add an item</a>}</Head>
      <div class="page">
        {!now().items.length ? <Empty title="Nothing on the shelf yet" action={<a class="btn" href="/items/new">Add your first item</a>}>Add an item with a few photos, a short video and a price. We’ll check it, and then buyers can order it.</Empty> : (
          <>
            <div class="tools">
              <div class="pills scroll" role="group" aria-label="Show">{there.map((f) => <button key={f} class="pill" aria-pressed={shown === f} onClick={() => setShow(f)}>{f}{f !== 'All' && <small>{now().items.filter((i) => itemSays(i) === f).length}</small>}</button>)}</div>
              <label class="find"><Ic name="se" size={20} /><span class="sr">Search your items</span><input type="search" placeholder="Search your items" value={q} onInput={(e) => setQ(e.currentTarget.value)} /></label>
            </div>
            {!list.length && <Empty title={`Nothing for “${q}”`} action={<button class="btn soft" onClick={() => { setQ(''); setShow('All'); }}>Show everything</button>}>Check the spelling, or look through all your items.</Empty>}
            <ul class="shelf-list">
              {list.map((i) => {
                const says = itemSays(i), shut = i.status !== 'live';
                return (
                  <li key={i.id} class={says.replace(/ /g, '-').toLowerCase()}>
                    <a href={`/items/${i.id}`} aria-label={`${i.name}, ${says}`}>
                      <span class={`stand ${toneOf(i.kind)}`}><span class="in">{i.photos[0] && <img src={small(i.photos[0])} class="full" alt="" loading="lazy" />}{shut && <span class="shutdoor"><b>{says}</b></span>}</span>{says === 'Sold out' && <b class="gone">Sold out</b>}</span>
                      <b>{i.name}</b><span>{naira(i.price)}{i.was && <s>{naira(i.was)}</s>}</span>
                    </a>
                    {i.status === 'fix' || i.status === 'refused' ? <p class="why">{i.note}</p> : <button class="stockline" onClick={() => setCounting(i.id)}>{left(i) ? `${left(i)} left` : 'None left'}<span>Change<span class="sr"> stock of {i.name}</span></span></button>}
                  </li>
                );
              })}
            </ul>
          </>
        )}
      </div>
      {counting && itemBy(counting) && <Sheet title={itemBy(counting)!.name} onClose={() => setCounting('')}><p>How many do you have? Buyers see the change straight away.</p><Counts item={itemBy(counting)!} /></Sheet>}
    </>
  );
}

const Counts = ({ item }: { item: Item }) => (
  <ul class="counts">{item.stock.map((s, at) => <li key={s.label}><b>{s.label ? `Size ${s.label}` : 'In stock'}</b><Count n={s.left} label={s.label ? `size ${s.label}` : item.name} onChange={(n) => setStock(item.id, at, n)} /></li>)}</ul>
);
const Count = ({ n, onChange, label }: { n: number; onChange: (n: number) => void; label: string }) => (
  <span class="count">
    <button type="button" aria-label={`One less, ${label}`} disabled={!n} onClick={() => onChange(n - 1)}><Ic name="minus" size={20} /></button>
    <input inputMode="numeric" aria-label={`How many, ${label}`} value={String(n)} onFocus={(e) => e.currentTarget.select()} onInput={(e) => onChange(Math.min(999, Number(e.currentTarget.value.replace(/\D/g, ''))))} />
    <button type="button" aria-label={`One more, ${label}`} onClick={() => onChange(Math.min(999, n + 1))}><Ic name="plus" size={20} /></button>
  </span>
);

const sizeSets: Record<string, string[]> = { Shoes: ['36', '37', '38', '39', '40', '41', '42', '43', '44', '45', '46'], Clothes: ['S', 'M', 'L', 'XL', 'XXL'] };
type Draft = Omit<Item, 'id' | 'price' | 'was' | 'video' | 'videoCode' | 'status' | 'note' | 'passed' | 'sent'>;
const words = ['name', 'kind', 'about', 'used', 'sealed'] as const;

export function ItemPage({ id }: { id?: string }) {
  const old = id ? itemBy(id) : undefined;
  const [d, setD] = useState<Draft>(() => structuredClone(old ? { name: old.name, kind: old.kind, about: old.about, used: old.used, sealed: old.sealed, photos: old.photos, stock: old.stock } : { name: '', kind: now().shop.kind, about: '', used: false, sealed: false, photos: [], stock: [{ label: '', left: 1 }] }));
  const [price, setPrice] = useState(old ? String(old.price) : ''), [was, setWas] = useState(old?.was ? String(old.was) : ''), [film, setFilm] = useState<Filmed | null>(null);
  const [bad, setBad] = useState<Bad>({}), [asking, setAsking] = useState(false), [adding, setAdding] = useState(0);
  const showBad = (b: Bad) => { setBad(b); toFirstError(); };
  const [busy, run] = useBusy(showBad), file = useRef<HTMLInputElement>(null), typed = useRef('');
  const number = (t: string) => Number(t.replace(/\D/g, '')) || 0;
  const draft = { ...d, name: d.name.trim(), about: d.about.trim(), price: number(price), was: number(was) };
  typed.current = JSON.stringify([d, price, was, film]);
  const [start] = useState(typed.current);
  useEffect(() => { setDirty(() => typed.current !== start); return () => setDirty(null); }, []);
  if (id && !old) return <><Head title="Item" back="/items" /><div class="page"><Empty title="We can’t find that item" action={<a class="btn" href="/items">See your items</a>}>It may have been deleted.</Empty></div></>;
  if (old?.status === 'refused') return (
    <><Head title={old.name} back="/items" /><div class="page narrow"><div class="fix"><Ic name="x" /><div><b>We can’t list this item</b><p>{old.note}</p></div></div>
      <button class="btn soft" disabled={busy} onClick={() => run(async () => { await removeItem(old); go('/items', { force: true }); })}>Delete it</button></div></>
  );

  const set = (more: Partial<Draft>) => { setD((o) => ({ ...o, ...more })); setBad((b) => Object.fromEntries(Object.entries(b).filter(([k]) => !(k in more)))); };
  const add = async (files: FileList | null) => {
    const all = [...(files ?? [])].slice(0, 6 - d.photos.length);
    setAdding(all.length);
    setBad(({ photos: _, ...rest }) => rest);
    for (const f of all) {
      try { const url = await sendPhoto(f); setD((o) => ({ ...o, photos: [...o.photos, url].slice(0, 6) })); } catch (e) { setBad((b) => ({ ...b, photos: (e as Problem).message })); }
      setAdding((n) => n - 1);
    }
    file.current!.value = '';
  };
  const sizes = sizeSets[d.kind], sized = d.stock[0]?.label !== '';
  const kindTo = (kind: string) => set({ kind, stock: sizeSets[kind] ? (d.stock.some((s) => sizeSets[kind].includes(s.label)) ? d.stock.filter((s) => sizeSets[kind].includes(s.label)) : [{ label: '', left: 1 }]) : [{ label: '', left: d.stock[0]?.left ?? 1 }] });
  const toggle = (label: string) => {
    const has = d.stock.some((s) => s.label === label);
    const next: Stock[] = has ? d.stock.filter((s) => s.label !== label) : [...d.stock.filter((s) => s.label), { label, left: 1 }].sort((a, b) => sizes.indexOf(a.label) - sizes.indexOf(b.label));
    set({ stock: next.length ? next : [{ label: '', left: 1 }] });
  };
  const needsVideo = !!old?.passed && d.photos.some((p) => !old.photos.includes(p));
  const recheck = !old?.passed || !!film || words.some((k) => old[k] !== draft[k]) || old.photos.join() !== d.photos.join();
  const save = (e: Event) => {
    e.preventDefault();
    const b: Bad = {};
    if (!d.photos.length) b.photos = 'Add at least one photo';
    if (!film && (!old || needsVideo)) b.video = old ? 'You added new photos, so we need a new video that matches them.' : 'Add a video of the item';
    if (draft.name.length < 3) b.name = 'Give it a name buyers would search for';
    if (draft.about.length < 20) b.about = 'Say a little more, like what it’s made of and how it fits';
    if (draft.price < 50) b.price = 'Set a price';
    if (draft.was && draft.was <= draft.price) b.was = 'The old price has to be higher than the price now';
    if (Object.keys(b).length) return showBad(b);
    setBad({});
    run(async () => {
      const how = await saveItem({ ...draft, id: old?.id, video: old?.video, ...film });
      go('/items', { force: true });
      toast(how === 'checking' ? `${draft.name} sent. We’ll email you when it’s checked.` : `${draft.name} saved`);
    });
  };
  const money = (t: string) => { const n = number(t).toString().slice(0, 8); return n === '0' ? '' : n; };
  const state = d.used ? 'Fairly used' : 'New';

  return (
    <>
      <Head title={old ? 'Edit item' : 'Add an item'} back="/items" />
      <form class="page edit" noValidate onSubmit={save}>
        <div>
          {old?.status === 'fix' && <div class="fix"><Ic name="pen" /><div><b>We need something fixed</b><p>{old.note}</p></div></div>}
          {old?.status === 'checking' && <p class="aside"><Ic name="clock" size={20} />We’re checking this now. You can still change it.</p>}
          <Pick label="Condition" name="used" options={['New', 'Fairly used']} value={state} onPick={(v) => set({ used: v === 'Fairly used', sealed: false })} />
          {!d.used && <Pick label="Is it still sealed in its box or carton?" name="sealed" options={['No, it’s open', 'Yes, it’s sealed']} value={d.sealed ? 'Yes, it’s sealed' : 'No, it’s open'} onPick={(v) => set({ sealed: v.startsWith('Yes') })} />}
          <fieldset class={`field photos${bad.photos ? ' wrong' : ''}`}><legend>Photos</legend>
            <ul>
              {d.photos.map((p, i) => (
                <li key={p}><img src={small(p)} alt={`Photo ${i + 1}`} class="full" />{i === 0 ? <span>First photo</span> : <button type="button" class="first" onClick={() => set({ photos: [p, ...d.photos.filter((x) => x !== p)] })}>Make first</button>}<button type="button" class="off" aria-label={`Remove photo ${i + 1}`} onClick={() => set({ photos: d.photos.filter((x) => x !== p) })}><Ic name="x" size={18} /></button></li>
              ))}
              {d.photos.length < 6 && <li class="add"><label><input ref={file} type="file" accept="image/*" multiple disabled={adding > 0} onChange={(e) => add(e.currentTarget.files)} /><Ic name="cam" size={30} />{adding ? 'Adding…' : d.photos.length ? 'Add more' : 'Add photos'}</label></li>}
            </ul>
            {bad.photos ? <p class="error" role="alert">{bad.photos}</p> : <p class="hint">{d.sealed ? 'Up to 6. Show the front, the back, the seal, and the label with the model.' : 'Up to 6. Take them in daylight, and show any marks or damage.'} Use your own photos of the one you’re selling.</p>}
          </fieldset>
          <Film how={d} old={old?.video ?? ''} needsNew={needsVideo && !film} error={bad.video} onDone={(f) => { setFilm(f); setBad(({ video: _, ...r }) => r); }} />
          <Field label="Name" maxLength={48} value={d.name} onInput={(e) => set({ name: e.currentTarget.value })} error={bad.name} hint="Like “Canvas backpack”. Leave the price and size out." />
          <Pick label="Kind" name="kind" options={kinds} value={d.kind} onPick={kindTo} />
          <Field label="Description" error={bad.about} hint={d.sealed ? 'The brand, the exact model, and everything that’s in the box.' : 'What it’s made of, how it fits, and anything wrong with it.'}>{(p) => <textarea class="input" rows={4} maxLength={600} value={d.about} onInput={(e) => set({ about: e.currentTarget.value })} {...p} />}</Field>
          <div class="pair">
            <Field label="Price" error={bad.price}>{(p) => <span class="money"><b>₦</b><input class="input" inputMode="numeric" value={price && Number(price).toLocaleString('en-NG')} onInput={(e) => { setPrice(money(e.currentTarget.value)); setBad(({ price: _, ...r }) => r); }} {...p} /></span>}</Field>
            <Field label="Old price" optional error={bad.was} hint="Shown crossed out">{(p) => <span class="money"><b>₦</b><input class="input" inputMode="numeric" value={was && Number(was).toLocaleString('en-NG')} onInput={(e) => { setWas(money(e.currentTarget.value)); setBad(({ was: _, ...r }) => r); }} {...p} /></span>}</Field>
          </div>
          <fieldset class="field"><legend>{sizes ? 'Sizes and stock' : 'Stock'}</legend>
            {sizes && <div class="pills">{sizes.map((s) => <button type="button" class="pill size" key={s} aria-pressed={d.stock.some((x) => x.label === s)} aria-label={`Size ${s}`} onClick={() => toggle(s)}>{s}</button>)}</div>}
            {sizes && !sized && <p class="hint">Pick the sizes you have, or leave them if it only comes in one.</p>}
            <ul class="counts">{d.stock.map((s, at) => <li key={s.label}><b>{s.label ? `Size ${s.label}` : 'How many you have'}</b><Count n={s.left} label={s.label ? `size ${s.label}` : 'this item'} onChange={(n) => set({ stock: d.stock.map((x, i) => (i === at ? { ...x, left: n } : x)) })} /></li>)}</ul>
          </fieldset>
          {old?.passed && old.status !== 'checking' && <Switch on={old.status !== 'hidden'} label="Show in the app" onChange={(v) => run(async () => { await showItem(old.id, v); toast(v ? 'Buyers can see it again' : 'Hidden from buyers'); })}>Hiding it keeps everything for later</Switch>}
          {old && <button type="button" class="link red" onClick={() => setAsking(true)}>Delete this item</button>}
          <div class="savebar"><p>{recheck ? 'We check it before buyers see it.' : 'Price and stock changes show straight away.'}</p><button class="btn" disabled={busy || adding > 0}>{busy ? 'Sending…' : recheck ? 'Send for checking' : 'Save'}</button></div>
        </div>
        <aside class="asbuyer"><h2>How buyers will see it</h2>
          <div class="card"><span class={`stand ${toneOf(d.kind)}`}><span class="in">{d.photos[0] ? <img src={small(d.photos[0])} class="full" alt="" /> : <Ic name="photo" size={34} />}</span></span>
            <span>{draft.name || 'Your item’s name'}</span><b>{draft.price ? naira(draft.price) : '₦0'}{draft.was > draft.price && <s>{naira(draft.was)}</s>}</b><small>{now().shop.name}</small>
            {left(draft) === 0 ? <em>Sold out</em> : left(draft) <= 3 && <em>Only {left(draft)} left</em>}</div>
        </aside>
      </form>
      {asking && old && <Sheet title={`Delete ${old.name}?`} onClose={() => setAsking(false)}><p>It disappears from the app. Orders already made for it stay.</p><div class="both"><button class="btn soft" onClick={() => setAsking(false)}>Keep it</button><button class="btn red" disabled={busy} onClick={() => run(async () => { await removeItem(old); go('/items', { force: true }); })}>Delete</button></div></Sheet>}
    </>
  );
}
