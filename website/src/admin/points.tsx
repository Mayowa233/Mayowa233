/** Points and what sellers boost with them, and what buyers say about the shops. */
import { useEffect, useState } from 'preact/hooks';
import type { Side } from '../art';
import { useBusy, type Bad } from '../api';
import { Empty, Field, Head, Ic, Pick, Sheet, Thumb } from '../ui';
import { count, first, small, toast, until, when } from '../words';
import { act, boss, Filter, Find, HOME, Loading, sideName, Table, useLoad, Why } from './parts';

/** One star and the number beside it. */
export const Rating = ({ rating, count: n }: { rating: number; count: number }) => (n ? <span class="rating"><Ic name="star" size={17} /><b>{rating.toFixed(1)}</b> ({n.toLocaleString('en-NG')})</span> : <span class="rating none">New</span>);
export const Stars = ({ n }: { n: number }) => <span class="rating" role="img" aria-label={count(n, 'star')}>{[1, 2, 3, 4, 5].map((k) => <Ic key={k} name="star" size={18} />).slice(0, n)}{[1, 2, 3, 4, 5].slice(n).map((k) => <i key={k}><Ic name="star" size={18} /></i>)}</span>;
const plus = (n: number) => (n < 0 ? `−${(-n).toLocaleString('en-NG')}` : `+${n.toLocaleString('en-NG')}`);
const place = (n: number) => `${n}${n % 100 > 10 && n % 100 < 14 ? 'th' : ['th', 'st', 'nd', 'rd'][n % 10] ?? 'th'}`;

interface Boosted { id: number; name: string; kind: string; side: Side; photo: string; shop: string; shopId: number; power: number; until: number; then: number; ends: number; place: number }
interface Holder { id: number; shop: string; side: Side; photo: string; has: number; earned: number; spent: number }
interface Line { id: number; shop: string; shopId: number; name: string; about: string; order: string; sum: number; at: number }
type Rules = Record<string, number>;
interface Answer { points: { on: Boosted[]; rules: Rules; shops: Holder[]; lines: Line[] } }

export function Points() {
  const { value, bad, again, put } = useLoad<Answer>('points', 60000), [show, setShow] = useState<'boosted' | 'shops' | 'lines' | 'rules'>('boosted'), [q, setQ] = useState(''), [stop, setStop] = useState<Boosted | null>(null), [give, setGive] = useState<Holder | null>(null);
  if (!value) return <><Head title="Points" /><div class="page board"><Loading bad={bad} again={again} /></div></>;
  const { on, shops, lines, rules } = value.points, fits = (t: string) => t.toLowerCase().includes(q.trim().toLowerCase()), n = (k: number) => k.toLocaleString('en-NG');
  const list = { boosted: on.filter((b) => fits(`${b.name} ${b.shop} ${b.kind}`)), shops: shops.filter((s) => fits(s.shop)), lines: lines.filter((l) => fits(`${l.name} ${l.shop} ${l.order} ${l.about}`)), rules: [0] }[show];
  return (
    <><Head title="Points" /><div class="page board">
      <ul class="tiles four"><li class="box tile"><span>Boosted now</span><b>{n(on.length)}</b></li><li class="box tile"><span>Points a day</span><b>{n(on.reduce((a, b) => a + b.power, 0))}</b></li><li class="box tile"><span>Earned by all shops</span><b>{n(shops.reduce((a, s) => a + s.earned, 0))}</b></li><li class="box tile"><span>Not used yet</span><b>{n(shops.reduce((a, s) => a + Math.max(0, s.has), 0))}</b></li></ul>
      <Filter label="What to see" options={[['boosted', 'Boosted now', on.length], ['shops', 'Shops', shops.length], ['lines', 'Latest'], ...(boss() ? [['rules', 'What gives points'] as [typeof show, string]] : [])]} value={show} onPick={(k) => { setShow(k); setQ(''); }} />
      {show !== 'rules' && <Find value={q} onValue={setQ} label={show === 'shops' ? 'Search shops' : 'Search items and shops'} />}
      {!list.length ? <Empty title={q ? `Nothing for “${q}”` : { boosted: 'Nothing is boosted now', shops: 'No shop has points yet', lines: 'Nothing yet', rules: '' }[show]} icon="star">{q ? 'Try a shorter word.' : show === 'boosted' ? 'Items and dishes that sellers boost show up here.' : 'Shops get points as they set up and sell.'}</Empty>
        : show === 'boosted' ? <Table name="Boosted now" first="Item" rows={list as Boosted[]} id={(b) => b.id} main={(b) => ({ pic: <Thumb src={b.photo} size={48} />, title: b.name, phone: `${b.shop}. ${b.power} a day, ${place(b.place)} in ${b.kind}` })}
          cols={[{ head: 'Shop', cell: (b) => <a href={`${HOME}/shops/${b.shopId}`}>{b.shop}</a> }, { head: 'Points a day', num: true, cell: (b) => <b>{b.power}</b> }, { head: 'Place', tight: true, cell: (b) => `${place(b.place)} in ${b.kind}` }, { head: 'Until', cell: (b) => <>{until(b.until)}{b.then > 0 && <small class="sub">then {b.then} a day until {until(b.ends)}</small>}</> }, ...(boss() ? [{ head: 'Change', end: true, cell: (b: Boosted) => <button class="link red" onClick={() => setStop(b)}>End it</button> }] : [])]} />
        : show === 'shops' ? <Table name="Shops with points" first="Shop" rows={list as Holder[]} id={(s) => s.id} href={(s) => `${HOME}/shops/${s.id}`} main={(s) => ({ pic: <img class="shoppic" src={s.photo ? small(s.photo) : `/img/${s.side === 'food' ? 'kitchen' : 'shop'}.svg`} alt="" loading="lazy" />, title: s.shop, phone: `${n(s.has)} now, ${n(s.earned)} earned` })}
          cols={[{ head: 'Side', cell: (s) => sideName(s.side) }, { head: 'Earned', num: true, cell: (s) => n(s.earned) }, { head: 'Used on boosts', num: true, cell: (s) => n(s.spent) }, { head: 'Has now', num: true, cell: (s) => <b>{s.has < 0 ? plus(s.has) : n(s.has)}</b> }, ...(boss() ? [{ head: 'Change', end: true, cell: (s: Holder) => <button class="link" onClick={() => setGive(s)}>Give or take</button> }] : [])]} />
        : show === 'lines' ? <Table name="Latest" first="What" rows={list as Line[]} id={(l) => l.id} main={(l) => ({ title: l.name, sub: l.about || undefined, phone: `${l.shop}, ${when(l.at)}` })}
          cols={[{ head: 'Shop', cell: (l) => <a href={`${HOME}/shops/${l.shopId}`}>{l.shop}</a> }, { head: 'Order', cell: (l) => l.order && <a href={`${HOME}/orders/${l.order}`}>{l.order}</a> }, { head: 'When', tight: true, cell: (l) => when(l.at) }, { head: 'Points', num: true, end: true, cell: (l) => <b class={l.sum > 0 ? 'in' : ''}>{plus(l.sum)}</b> }]} />
        : <RulesForm key={JSON.stringify(rules)} rules={rules} onSaved={put} />}
      {stop && <Why title={`End the boost of ${stop.name}?`} lead={`${stop.shop} gets back the points for the time that’s left.`} ready={['The photo or description isn’t right.', 'Buyers received something different.', 'This item isn’t allowed.']} button="End it" onClose={() => setStop(null)} onSend={async (note) => { put(await act('boost-stop', { id: stop.id, note }) as unknown as Answer); toast('The boost ended'); }} />}
      {give && <GivePoints shop={give} onClose={() => setGive(null)} onDone={put} />}
    </div></>
  );
}

/** Points for a shop, or fewer of them, and why. */
export function GivePoints({ shop, onClose, onDone }: { shop: { id: number; shop: string; has: number }; onClose: () => void; onDone: (a: Answer) => void }) {
  const [way, setWay] = useState('Give'), [sum, setSum] = useState(''), [note, setNote] = useState(''), [bad, setBad] = useState<Bad>({}), [busy, run] = useBusy(setBad), take = way === 'Take';
  const say = take ? ['The orders weren’t real.', 'We gave them by mistake.'] : ['Thank you for helping us.', 'We made a mistake with your order.', 'You won this week.'];
  return (
    <Sheet title={shop.shop} onClose={onClose}><p>{count(shop.has, 'point')} now</p>
      <form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { onDone(await act('points', { shop: shop.id, sum: Number(sum) || 0, take, note }) as unknown as Answer); onClose(); toast(take ? 'Points taken off' : 'Points given'); }); }}>
        <Pick label="Give or take" name="way" options={['Give', 'Take']} value={way} onPick={(w) => { setWay(w); setNote(''); setBad({}); }} />
        <Field label="Points" inputMode="numeric" value={sum} error={bad.sum} onInput={(e) => { setSum((e.currentTarget as HTMLInputElement).value.replace(/\D/g, '').slice(0, 5)); setBad({}); }} />
        <div class="reasons">{say.map((r) => <button type="button" class="pill" key={r} onClick={() => { setNote(r); setBad({}); }}>{r}</button>)}</div>
        <Field label="Why" error={bad.note}>{(p) => <textarea class="input" rows={3} maxLength={200} value={note} onInput={(e) => { setNote(e.currentTarget.value); setBad({}); }} {...p} />}</Field>
        <button class="btn" disabled={busy}>{take ? 'Take' : 'Give'} {sum ? count(Number(sum), 'point') : 'points'}</button>
      </form></Sheet>
  );
}

const groups: [string, [string, string][]][] = [
  ['Once', [['early', 'Joined before launch'], ['hours', 'Sets opening hours'], ['photo', 'Adds a shop picture'], ['about', 'Writes about the shop'], ['bank', 'Adds a bank account'], ['item', 'First item on sale'], ['five', 'Five items on sale'], ['badge', 'Gets verified']]],
  ['On every order', [['match', 'Video matches 90% or more'], ['quick', 'Accepts in 10 minutes'], ['done', 'Order delivered'], ['stars', 'A 5-star rating'], ['from', 'Smallest order that counts, in ₦']]],
  ['Boosts', [['least', 'Fewest points a day']]],
];
function RulesForm({ rules, onSaved }: { rules: Rules; onSaved: (a: Answer) => void }) {
  const [d, setD] = useState<Record<string, string>>(() => Object.fromEntries(Object.entries(rules).map(([k, v]) => [k, String(v)]))), [bad, setBad] = useState<Bad>({}), [busy, run] = useBusy(setBad), same = Object.entries(rules).every(([k, v]) => d[k] === String(v));
  return (
    <form class="box rules" noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { onSaved(await act('points-rules', { rules: Object.fromEntries(Object.entries(d).map(([k, v]) => [k, v === '' ? -1 : Number(v)])) }) as unknown as Answer); toast('Saved'); }); }}>
      {groups.map(([t, l]) => <fieldset key={t}><legend>{t}</legend><div>{l.map(([k, label]) => <Field key={k} label={label} inputMode="numeric" value={d[k]} error={bad[k]} onInput={(e) => { setD({ ...d, [k]: (e.currentTarget as HTMLInputElement).value.replace(/\D/g, '').slice(0, 7) }); setBad({}); }} />)}</div></fieldset>)}
      <button class="btn" disabled={busy || same}>Save</button>
    </form>
  );
}

// ——— Reviews

interface Said { id: number; order: string; shop: string; shopId: number; buyer: string; what: string; stars: number; words: string; hidden: boolean; at: number }
type Which = '' | 'low' | 'words' | 'hidden';
export function Reviews() {
  const [show, setShow] = useState<Which>(''), [q, setQ] = useState(''), [sent, setSent] = useState(''), [page, setPage] = useState(0), [busy, run] = useBusy();
  useEffect(() => { const t = setTimeout(() => { setSent(q.trim()); setPage(0); }, 300); return () => clearTimeout(t); }, [q]);
  const { value, bad, again } = useLoad<{ reviews: Said[]; count: number; each: number; by: number[] }>(`reviews?show=${show}&q=${encodeURIComponent(sent)}&page=${page}`), last = value ? Math.ceil(value.count / value.each) - 1 : 0;
  const all = value?.by.reduce((a, n) => a + n, 0) ?? 0, mean = all ? value!.by.reduce((a, n, i) => a + n * (5 - i), 0) / all : 0;
  const hide = (r: Said) => run(async () => { await act('review', { id: r.id, hidden: !r.hidden }); await again(); toast(r.hidden ? 'Everyone can see it again' : 'Nobody sees it now'); });
  return (
    <><Head title="Reviews" /><div class="page board">
      {!value ? <Loading bad={bad} again={again} /> : <>
        {all > 0 && <section class="box score"><p><b>{mean.toFixed(1)}</b><Stars n={Math.round(mean)} /><small>{count(all, 'review')}</small></p>
          <ul>{value.by.map((n, i) => <li key={i}><span>{5 - i}</span><i class="meter"><i style={{ width: `${(n / all) * 100}%` }} /></i><span>{n.toLocaleString('en-NG')}</span></li>)}</ul></section>}
        <Filter label="Which reviews" options={[['', 'All'], ['low', '1 and 2 stars'], ['words', 'With words'], ['hidden', 'Hidden']]} value={show} onPick={(k) => { setShow(k); setPage(0); }} />
        <Find value={q} onValue={setQ} label="Search shops, items, buyers or words" />
        {!value.reviews.length ? <Empty title={sent ? `Nothing for “${sent}”` : 'None yet'} icon="star">{sent ? 'Try a shorter word.' : 'What buyers say shows up here.'}</Empty> : <>
          <ul class="box said">{value.reviews.map((r) => <li key={r.id} class={r.hidden ? 'gone' : ''}><div><p><Stars n={r.stars} /><span>{r.buyer}, {when(r.at)}</span></p>{r.words && <p class="words">{r.words}</p>}
            <small>{r.what}. <a href={`${HOME}/shops/${r.shopId}`}>{r.shop}</a>, <a href={`${HOME}/orders/${r.order}`}>{r.order}</a></small></div>
            <button class={`link${r.hidden ? '' : ' red'}`} disabled={busy} aria-label={`${r.hidden ? 'Show' : 'Hide'} the review of ${first(r.buyer)}`} onClick={() => hide(r)}>{r.hidden ? 'Show' : 'Hide'}</button></li>)}</ul>
          {last > 0 && <nav class="turn" aria-label="Pages"><button class="btn soft small" disabled={!page} onClick={() => setPage(page - 1)}>Newer</button><span>Page {page + 1} of {last + 1}</span><button class="btn soft small" disabled={page >= last} onClick={() => setPage(page + 1)}>Older</button></nav>}</>}</>}
    </div></>
  );
}
