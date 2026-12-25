import { useEffect, useRef, useState } from 'preact/hooks';
import { kinds } from '../art';
import { go, setDirty } from '../router';
import { sendPhoto, useBusy, type Bad, type Problem } from '../api';
import { isFood, itemBy, left, thing, things, naira, now, removeItem, saveItem, setStock, showItem, small, toast, withFee, type Ask, type Item, type Stock } from '../store';
import { Empty, Field, Head, Ic, Pick, Sheet, Switch, Tick, toFirstError, toneOf } from '../ui';

export const itemSays = (i: Item) => (i.status === 'checking' ? 'In review' : i.status === 'fix' ? 'Needs a fix' : i.status === 'refused' ? 'Not accepted' : i.status === 'hidden' ? 'Hidden' : left(i) ? 'Live' : 'Sold out');
const filters = ['All', 'Live', 'In review', 'Needs a fix', 'Not accepted', 'Sold out', 'Hidden'];

export function Items() {
  const [show, setShow] = useState('All'), [q, setQ] = useState(''), [counting, setCounting] = useState('');
  const there = filters.filter((f) => f === 'All' || now().items.some((i) => itemSays(i) === f));
  const shown = there.includes(show) ? show : 'All';
  const list = now().items.filter((i) => (shown === 'All' || itemSays(i) === shown) && `${i.name} ${i.kind}`.toLowerCase().includes(q.trim().toLowerCase()));
  return (
    <>
      <Head title={isFood() ? 'Menu' : 'Items'}>{now().items.length > 0 && <a class="btn small" href="/items/new"><Ic name="plus" size={20} />{isFood() ? 'Add a dish' : 'Add an item'}</a>}</Head>
      <div class="page">
        {!now().items.length ? <Empty title={isFood() ? 'Your menu is empty' : 'Nothing on the shelf yet'} icon="tag" action={<a class="btn" href="/items/new">Add your first {thing()}</a>}>Add a photo, a price and a few words. We’ll check it, and then buyers can order it.</Empty> : (
          <>
            <div class="tools">
              <div class="pills scroll" role="group" aria-label="Show">{there.map((f) => <button key={f} class="pill" aria-pressed={shown === f} onClick={() => setShow(f)}>{f}{f !== 'All' && <small>{now().items.filter((i) => itemSays(i) === f).length}</small>}</button>)}</div>
              <label class="find"><Ic name="se" size={20} /><span class="sr">Search your {things()}</span><input type="search" placeholder={`Search your ${things()}`} value={q} onInput={(e) => setQ(e.currentTarget.value)} /></label>
            </div>
            {!list.length && <Empty title={`Nothing for “${q}”`} icon="se" action={<button class="btn soft" onClick={() => { setQ(''); setShow('All'); }}>Show everything</button>}>Check the spelling, or look through all your {things()}.</Empty>}
            <ul class="shelf-list">
              {list.map((i) => {
                const says = itemSays(i), shut = i.status !== 'live';
                return (
                  <li key={i.id} class={says.replace(/ /g, '-').toLowerCase()}>
                    <a href={`/items/${i.id}`} aria-label={`${i.name}, ${says}`}>
                      <span class={`stand ${toneOf(i.kind)}`}><span class="in">{i.photos[0] && <img src={small(i.photos[0])} class="full" alt="" loading="lazy" />}{shut && <span class="shutdoor"><b>{says}</b></span>}</span>{says === 'Sold out' && <b class="gone">Sold out</b>}</span>
                      <b>{i.name}</b><span>{naira(i.price)}<small>Buyers pay {naira(withFee(i.price, now().fee))}</small></span>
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
type Draft = Omit<Item, 'id' | 'price' | 'was' | 'status' | 'note' | 'passed' | 'sent' | 'used'> & { used: boolean | null };
const words = ['name', 'kind', 'about', 'used', 'sealed'] as const;

export function ItemPage({ id }: { id?: string }) {
  const old = id ? itemBy(id) : undefined, food = isFood(), list = kinds[now().shop.side];
  const [d, setD] = useState<Draft>(() => structuredClone(old ? { name: old.name, kind: old.kind, about: old.about, used: old.used, sealed: old.sealed, large: old.large, photos: old.photos, stock: old.stock } : { name: '', kind: now().shop.kind, about: '', used: isFood() ? false : null, sealed: false, large: false, photos: [], stock: [{ label: '', left: isFood() ? 10 : 1 }] }));
  const [price, setPrice] = useState(old ? String(old.price) : ''), [was, setWas] = useState(old?.was ? String(old.was) : '');
  const [ask, setAsk] = useState<Ask | null>(null), sure = useRef({}), [bad, setBad] = useState<Bad>({}), [asking, setAsking] = useState(false), [adding, setAdding] = useState(0);
  const showBad = (b: Bad) => { setBad(b); toFirstError(); };
  const [busy, run] = useBusy(showBad), file = useRef<HTMLInputElement>(null), typed = useRef('');
  const number = (t: string) => Number(t.replace(/\D/g, '')) || 0;
  const draft = { ...d, name: d.name.trim(), about: d.about.trim(), price: number(price), was: number(was) };
  typed.current = JSON.stringify([d, price, was]);
  const [start] = useState(typed.current);
  useEffect(() => { setDirty(() => typed.current !== start); return () => setDirty(null); }, []);
  if (id && !old) return <><Head title={food ? 'Dish' : 'Item'} back="/items" /><div class="page"><Empty title={`We can’t find that ${thing()}`} icon="se" action={<a class="btn" href="/items">See your {things()}</a>}>It may have been deleted.</Empty></div></>;
  if (old?.status === 'refused') return (
    <><Head title={old.name} back="/items" /><div class="page narrow"><div class="fix"><Ic name="x" /><div><b>We can’t list this {thing()}</b><p>{old.note}</p></div></div>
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
  const sizes = food ? undefined : sizeSets[d.kind], sized = d.stock[0]?.label !== '';
  const kindTo = (kind: string) => set({ kind, stock: sizeSets[kind] ? (d.stock.some((s) => sizeSets[kind].includes(s.label)) ? d.stock.filter((s) => sizeSets[kind].includes(s.label)) : [{ label: '', left: 1 }]) : [{ label: '', left: d.stock[0]?.left ?? 1 }] });
  const toggle = (label: string) => {
    const has = d.stock.some((s) => s.label === label);
    const next: Stock[] = has ? d.stock.filter((s) => s.label !== label) : [...d.stock.filter((s) => s.label), { label, left: 1 }].sort((a, b) => sizes!.indexOf(a.label) - sizes!.indexOf(b.label));
    set({ stock: next.length ? next : [{ label: '', left: 1 }] });
  };
  const recheck = !old?.passed || words.some((k) => old[k] !== draft[k]) || old.photos.join() !== d.photos.join() || (old.large && !d.large);
  /** Sends it. The answer can be a question, and then "sure" says the seller has answered it. */
  const submit = (more: object = {}) => {
    setAsk(null);
    return run(async () => {
      const r = await saveItem({ ...draft, id: old?.id, ...sure.current, ...more });
      if (r.ask) return setAsk(r.ask);
      go('/items', { force: true });
      toast(r.how === 'checking' ? `${draft.name} sent. We’ll email you when it’s checked.` : `${draft.name} saved`);
    });
  };
  const save = (e: Event) => {
    e.preventDefault();
    const b: Bad = {};
    if (!d.photos.length) b.photos = 'Add a photo';
    if (draft.name.length < 3) b.name = 'Give it a name buyers would search for';
    if (draft.about.length < 10) b.about = 'Say a little more about it';
    if (draft.price < 50) b.price = 'Set a price';
    if (d.used === null) b.used = 'Say if it’s new or used';
    if (draft.was && draft.was <= draft.price) b.was = 'The old price has to be higher than the price now';
    if (Object.keys(b).length) return showBad(b);
    setBad({});
    sure.current = {};
    submit();
  };
  const money = (t: string) => { const n = number(t).toString().slice(0, 8); return n === '0' ? '' : n; };
  const state = d.used === null ? '' : d.used ? 'Fairly used' : 'New', { fee, ai } = now(), buyers = withFee(draft.price, fee);

  return (
    <>
      <Head title={old ? `Edit ${thing()}` : food ? 'Add a dish' : 'Add an item'} back="/items" />
      <form class="page edit" noValidate onSubmit={save}>
        <div>
          {old?.status === 'fix' && <div class="fix"><Ic name="pen" /><div><b>We need something fixed</b><p>{old.note}</p></div></div>}
          {old?.status === 'checking' && <p class="aside"><Ic name="clock" size={20} />This is in review. You can still change it.</p>}
          <fieldset class={`field photos${bad.photos ? ' wrong' : ''}`}><legend>Photos</legend>
            <ul>
              {d.photos.map((p, i) => (
                <li key={p}><img src={small(p)} alt={`Photo ${i + 1}`} class="full" />{i === 0 ? <span>First photo</span> : <button type="button" class="first" onClick={() => set({ photos: [p, ...d.photos.filter((x) => x !== p)] })}>Make first</button>}<button type="button" class="off" aria-label={`Remove photo ${i + 1}`} onClick={() => set({ photos: d.photos.filter((x) => x !== p) })}><Ic name="x" size={18} /></button></li>
              ))}
              {d.photos.length < 6 && <li class="add"><label><input ref={file} type="file" accept="image/*" multiple disabled={adding > 0} onChange={(e) => add(e.currentTarget.files)} /><Ic name="cam" size={30} />{adding ? 'Adding…' : d.photos.length ? 'Add more' : 'Add photos'}</label></li>}
            </ul>
            {bad.photos ? <p class="error" role="alert">{bad.photos}</p> : <p class="hint">{food ? 'Use your own photos of the food you serve. Up to 6.' : 'Use your own photos of the one you’re selling. Up to 6.'}</p>}
          </fieldset>
          <Field label="Name" maxLength={48} value={d.name} onInput={(e) => set({ name: e.currentTarget.value })} error={bad.name} hint={food ? 'Like “Jollof rice and chicken”' : 'Like “Canvas backpack”'} />
          <Field label="Your price" error={bad.price} hint={draft.price ? undefined : `What you want to get for it. We add our ${fee}% fee on top, and show you the new price here.`}>{(p) => <span class="money"><b>₦</b><input class="input" inputMode="numeric" value={price && Number(price).toLocaleString('en-NG')} onInput={(e) => { setPrice(money(e.currentTarget.value)); setBad(({ price: _, ...r }) => r); }} {...p} /></span>}</Field>
          {draft.price > 0 && <dl class="facts split" aria-live="polite"><div><dt>You get</dt><dd>{naira(draft.price)}</dd></div><div><dt>Malete’s {fee}% fee, added on top</dt><dd>{naira(buyers - draft.price)}</dd></div><div class="sum"><dt>Buyers pay</dt><dd>{naira(buyers)}</dd></div></dl>}
          <Field label="Description" error={bad.about} hint={food ? 'What’s in it, how much there is, and how hot it is.' : 'What it is, and anything wrong with it.'}>{(p) => <textarea class="input" rows={3} maxLength={600} value={d.about} onInput={(e) => set({ about: e.currentTarget.value })} {...p} />}</Field>
          <Pick label={food ? 'Where it goes on your menu' : 'Kind'} name="kind" options={list} value={d.kind} onPick={kindTo} />
          <fieldset class="field"><legend>{food ? 'How many you can serve' : sizes ? 'Sizes and stock' : 'Stock'}</legend>
            {sizes && <div class="pills">{sizes.map((s) => <button type="button" class="pill size" key={s} aria-pressed={d.stock.some((x) => x.label === s)} aria-label={`Size ${s}`} onClick={() => toggle(s)}>{s}</button>)}</div>}
            {sizes && !sized && <p class="hint">Pick the sizes you have, or leave them if it only comes in one.</p>}
            <ul class="counts">{d.stock.map((s, at) => <li key={s.label}><b>{s.label ? `Size ${s.label}` : food ? 'Plates or packs' : 'How many you have'}</b><Count n={s.left} label={s.label ? `size ${s.label}` : `this ${thing()}`} onChange={(n) => set({ stock: d.stock.map((x, i) => (i === at ? { ...x, left: n } : x)) })} /></li>)}</ul>
            {food && <p class="hint">Buyers can’t order more than this. Change it whenever you cook more.</p>}
          </fieldset>
          {!food && <><Pick label="Is it new or used?" name="used" options={['New', 'Fairly used']} value={state} onPick={(v) => set({ used: v === 'Fairly used', sealed: false })} error={bad.used} />
          <Tick on={d.large} onChange={(large) => set({ large })} label="It’s too big for a bike">Tick this for things like a fridge, a bed or a sofa. Buyers pay us no delivery fee. You deliver it, or they pick it up, and you agree on that in your chat.</Tick></>}
          <details class="more" open={d.sealed || !!was}><summary>More choices</summary>
            {!food && !d.used && <Pick label="Is it still sealed in its box or carton?" name="sealed" options={['No, it’s open', 'Yes, it’s sealed']} value={d.sealed ? 'Yes, it’s sealed' : 'No, it’s open'} onPick={(v) => set({ sealed: v.startsWith('Yes') })} />}
            <Field label="Old price" optional error={bad.was} hint={`Shown crossed out${draft.was > draft.price ? `, as ${naira(withFee(draft.was, fee))}` : ''}`}>{(p) => <span class="money"><b>₦</b><input class="input" inputMode="numeric" value={was && Number(was).toLocaleString('en-NG')} onInput={(e) => { setWas(money(e.currentTarget.value)); setBad(({ was: _, ...r }) => r); }} {...p} /></span>}</Field>
          </details>
          {old?.passed && old.status !== 'checking' && <Switch on={old.status !== 'hidden'} label="Show in the app" onChange={(v) => run(async () => { await showItem(old.id, v); toast(v ? 'Buyers can see it again' : 'Hidden from buyers'); })}>Hiding it keeps everything for later</Switch>}
          {old && <button type="button" class="link red" onClick={() => setAsking(true)}>Delete this {thing()}</button>}
          <div class="savebar"><p>{recheck ? 'Buyers see it once we’ve checked it.' : 'Price and stock changes show straight away.'}</p><button class="btn" disabled={busy || adding > 0}>{busy ? (recheck && ai ? 'Checking it…' : 'Sending…') : recheck ? 'Send for review' : 'Save'}</button></div>
        </div>
        <aside class="asbuyer"><h2>How buyers will see it</h2>
          <div class="card"><span class={`stand ${toneOf(d.kind)}`}><span class="in">{d.photos[0] ? <img src={small(d.photos[0])} class="full" alt="" /> : <Ic name="photo" size={34} />}</span></span>
            <span>{draft.name || `Your ${thing()}’s name`}</span><b>{naira(buyers)}{draft.was > draft.price && <s>{naira(withFee(draft.was, fee))}</s>}</b><small>{now().shop.name}{!food && d.used !== null && `, ${d.used ? 'fairly used' : 'new'}`}</small>{d.large && <small>Delivered by the seller, or picked up</small>}
            {left(draft) === 0 ? <em>Sold out</em> : left(draft) <= 3 && <em>Only {left(draft)} left</em>}</div>
        </aside>
      </form>
      {ask && <Question ask={ask} busy={busy} onClose={() => setAsk(null)} onLarge={(large) => { set({ large }); submit({ large }); }} onSure={(more) => { sure.current = { ...sure.current, ...more }; submit(); }} />}
      {asking && old && <Sheet title={`Delete ${old.name}?`} onClose={() => setAsking(false)}><p>It disappears from the app. Orders already made for it stay.</p><div class="both"><button class="btn soft" onClick={() => setAsking(false)}>Keep it</button><button class="btn red" disabled={busy} onClick={() => run(async () => { await removeItem(old); go('/items', { force: true }); })}>Delete</button></div></Sheet>}
    </>
  );
}

/** What we ask when something about a new item doesn't look right. The seller always has the last word. */
function Question({ ask, busy, onLarge, onSure, onClose }: { ask: Ask; busy: boolean; onLarge: (large: boolean) => void; onSure: (more: object) => void; onClose: () => void }) {
  if (ask.about === 'problems') return (
    <Sheet title="Look at this before you send it" onClose={onClose}>
      <p>Our AI looked at your photos and what you wrote, and it noticed:</p>
      <ul class="must">{ask.list.map((t) => <li key={t}>{t}</li>)}</ul>
      <p>It can be wrong. If everything is right, send it, and someone from the Malete team will look.</p>
      <div class="both"><button class="btn" onClick={onClose}>Change it</button><button class="btn soft" disabled={busy} onClick={() => onSure({ sure: true })}>It’s right, send it</button></div>
    </Sheet>
  );
  const big = ask.about === 'large';
  return (
    <Sheet title={big ? 'Is it too big for a bike?' : 'Could a bike carry it?'} onClose={onClose}>
      <p>{ask.ai ? <><b>Our AI thinks {big ? 'this is a large item' : 'a bike can carry this'}.</b> {ask.say}</> : <b>This sounds like a large item.</b>}</p>
      <p>{big ? 'Large items don’t go on our bikes. You deliver it yourself, or the buyer picks it up.' : 'If a bike can carry it, our drivers deliver it for you and more buyers can order it.'}</p>
      <div class="stacked"><button class="btn" disabled={busy} onClick={() => onLarge(big)}>{big ? 'Yes, it’s too big' : 'Yes, a bike can carry it'}</button><button class="btn soft" disabled={busy} onClick={() => onSure({ sureSize: true })}>{big ? 'No, a bike can carry it' : 'No, it’s too big'}</button></div>
    </Sheet>
  );
}
