/** Everyone with an account: buyers, shop owners and bikers. */
import { useEffect, useState } from 'preact/hooks';
import { useBusy } from '../api';
import type { Side } from '../art';
import { go } from '../router';
import { Empty, Head, Ic } from '../ui';
import { count, first, lower, naira, toast, when } from '../words';
import { act, Call, cash, Certain, Chip, Facts, Filter, Find, HOME, Loading, Table, useLoad, Why } from './parts';

export interface Person { id: number; name: string; email: string; phone: string; since: number; shops: { id: number; name: string; side: Side }[]; driver: string | null; driverId: number; blocked: boolean; closing: number; gone: number; news: boolean; proved: boolean; orders: number; spent: number }
interface Wallet { sum: number; lines: { id: number; sum: number; why: string; at: number }[] }
type Whole = Person & { agreed: number; /** When they joined the early list, or 0. */ early: number; wallet: Wallet; bought: { id: string; shop: string; what: string; sum: number; at: number; stage: number; cancelled: boolean }[] };
type Who = 'everyone' | 'customers' | 'shops' | 'drivers' | 'paused';
const owns = (s: { side: Side }) => (s.side === 'food' ? 'Kitchen owner' : 'Shop owner');
const is = (p: Person) => [p.shops.length > 1 ? 'Shop and kitchen owner' : p.shops[0] ? owns(p.shops[0]) : '', p.driver ? 'Biker' : ''].filter(Boolean).join(', ') || 'Customer';

const names = (p: Person) => p.shops.map((s) => s.name).join(' and ');

export function People() {
  const [who, setWho] = useState<Who>('everyone'), [q, setQ] = useState(''), [sent, setSent] = useState(''), [page, setPage] = useState(0);
  useEffect(() => { const t = setTimeout(() => { setSent(q.trim()); setPage(0); }, 300); return () => clearTimeout(t); }, [q]);
  const { value, bad, again } = useLoad<{ people: Person[]; count: number; each: number }>(`people?who=${who}&q=${encodeURIComponent(sent)}&page=${page}`), last = value ? Math.ceil(value.count / value.each) - 1 : 0;
  return (
    <><Head title="Customers"><a class="btn soft small" href={`${HOME}/emails`}><Ic name="mail" size={20} /><span>Email<span class="wideword"> people</span></span></a></Head><div class="page board">
      <Find value={q} onValue={setQ} label="Search a name, email, phone or shop" />
      <Filter label="Who" options={[['everyone', 'Everyone'], ['customers', 'Customers'], ['shops', 'Shop owners'], ['drivers', 'Bikers'], ['paused', 'Paused']]} value={who} onPick={(w) => { setWho(w); setPage(0); }} />
      {!value ? <Loading bad={bad} again={again} /> : !value.people.length ? <Empty title={sent ? `Nobody for “${sent}”` : 'Nobody here yet'} icon="people">{sent ? 'Try part of their name, or their number.' : 'People show up here when they make an account.'}</Empty> : <>
        <p class="counted">{count(value.count, 'person', 'people')}</p>
        <Table name="People" first="Name" rows={value.people} id={(p) => p.id} href={(p) => `${HOME}/people/${p.id}`} main={(p) => ({ title: p.name, sub: p.email, phone: names(p) || undefined })}
          cols={[{ head: 'Phone', tight: true, cell: (p) => p.phone }, { head: 'They are', cell: (p) => (p.blocked ? <Chip tone="bad">Paused</Chip> : p.closing ? <Chip tone="look">Leaving</Chip> : is(p)), end: true }, { head: 'Shop', cell: (p) => names(p) || '–' }, { head: 'Orders', num: true, cell: (p) => p.orders }, { head: 'Spent', num: true, cell: (p) => naira(p.spent) }, { head: 'Joined', tight: true, cell: (p) => when(p.since) }]} />
        {last > 0 && <nav class="turn" aria-label="Pages"><button class="btn soft small" disabled={!page} onClick={() => setPage(page - 1)}>Newer</button><span>Page {page + 1} of {last + 1}</span><button class="btn soft small" disabled={page >= last} onClick={() => setPage(page + 1)}>Older</button></nav>}</>}
    </div></>
  );
}

export function PersonPage({ id }: { id: string }) {
  const { value, bad, again, put } = useLoad<{ person: Whole }>(`person?id=${id}`), [ask, setAsk] = useState(false), [erase, setErase] = useState(false), [busy, run] = useBusy(), p = value?.person;
  if (!p) return <><Head title="Customer" back={`${HOME}/people`} /><div class="page"><Loading bad={bad} again={again} /></div></>;
  return (
    <><Head title={p.name} back={`${HOME}/people`} /><div class="page review">
      <div>
        <ul class="tiles three"><li class="box tile"><span>Orders</span><b>{p.orders}</b></li><li class="box tile"><span>Spent</span><b>{naira(p.spent)}</b></li><li class="box tile"><span>In their wallet</span><b>{naira(p.wallet.sum)}</b></li></ul>
        <section class="group"><h2>What they bought</h2>{!p.bought.length ? <p class="lead">Nothing yet.</p> : <Table name="What they bought" first="Order" rows={p.bought} id={(o) => o.id} href={(o) => `${HOME}/orders/${o.id}`} main={(o) => ({ title: o.what, sub: `${o.shop}, ${lower(when(o.at))}` })} cols={[{ head: 'Paid', num: true, cell: (o) => naira(o.sum) }, { head: 'Where it is', cell: (o) => <Chip tone={o.cancelled ? 'bad' : o.stage === 3 ? 'good' : 'calm'}>{o.cancelled ? 'Cancelled' : o.stage === 3 ? 'Finished' : 'Going'}</Chip>, end: true }]} />}</section>
        {p.wallet.lines.length > 0 && <section class="group"><h2>Their wallet</h2><Table name="Their wallet" first="What for" rows={p.wallet.lines} id={(w) => w.id} main={(w) => ({ title: w.why, sub: lower(when(w.at)) })} cols={[{ head: 'How much', num: true, end: true, cell: (w) => (w.sum > 0 ? `+${naira(w.sum)}` : cash(w.sum)) }]} /></section>}
      </div>
      <aside class="action">
        <a class="btn" href={`${HOME}/emails?to=${p.id}`}>Email {first(p.name)}</a>
        <Facts rows={[['They are', is(p)], ['Phone', p.phone && <Call phone={p.phone} />], ['Email', p.proved ? p.email : `${p.email}, not checked yet`], [p.shops.length > 1 ? 'Shops' : 'Shop', p.shops.length > 0 && <span class="many">{p.shops.map((s) => <a key={s.id} href={`${HOME}/shops/${s.id}`}>{s.name}</a>)}</span>], ['Biker', p.driver && <a href={`${HOME}/drivers/${p.driverId}`}>See their papers</a>], ['Gets our news emails', p.news ? 'Yes' : 'No, they turned them off'], ['Joined', when(p.since)], ['On the early list', p.early > 0 && `Since ${lower(when(p.early))}`], ['Agreed to the terms', p.agreed > 0 && when(p.agreed)]]} />
        {p.blocked ? <button class="btn soft" disabled={busy} onClick={() => run(async () => { put(await act('person', { id: p.id, blocked: false })); toast('They can log in again'); })}>Let them back in</button> : <button class="link red" onClick={() => setAsk(true)}>Pause this account</button>}
        <button class="link red" onClick={() => setErase(true)}>Delete this account</button>
      </aside>
      {erase && <Certain ask={{ title: `Delete ${p.name}?`, text: 'Only do this when they’ve asked for it. Their details, shop, papers and messages are gone for good.', yes: 'Delete it', done: 'Account deleted', send: async () => { await act('erase', { id: p.id }); go(`${HOME}/people`, { force: true }); } }} onClose={() => setErase(false)} />}
      {ask && <Why title={`Pause ${first(p.name)}?`} lead={`They’re logged out and can’t log in until you let them back.${p.shops.length ? ` Their ${p.shops.length > 1 ? 'shops stay open unless you pause them' : 'shop stays open unless you pause it'} too.` : ''}`} ready={['We think someone else is using your account.', 'We couldn’t reach you about an order.', 'Your orders broke our rules.']} button="Pause it" onClose={() => setAsk(false)} onSend={async (note) => { put(await act('person', { id: p.id, blocked: true, note })); toast('Account paused'); }} />}
    </div></>
  );
}
