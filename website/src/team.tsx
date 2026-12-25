/** The Malete team's own page: checking items, shops and drivers, and following orders. */
import './old';
import { render, type ComponentChildren } from 'preact';
import { useEffect, useState } from 'preact/hooks';
import { Enter, Join, LogIn } from './account';
import { Alerts, forgetPhone } from './alerts';
import { Live, post, useBusy, type Bad, type Who } from './api';
import { AppFrame, startApp } from './frame';
import type { IconName } from './icons';
import { go, setInside, usePath } from './router';
import type { Item, Order } from './store';
import { Badge, Empty, Field, Head, Ic, Password, Pick, Sheet, ShopFront, Switch, Thumb, Waiting } from './ui';
import { buyerPaid, count, first, lower, naira, small, toast, total, until, useShared, when, withFee } from './words';

type Queue = Item & { shop: string; shopId: number; badge: boolean; owner: string; phone: string; again: boolean; noticed: string[] };
interface LiveItem { id: number; name: string; price: number; large: boolean; photo: string; kind: string; shop: string; shopId: number }
interface ShopRow { id: number; shop: string; kind: string; area: string; badge: number; blocked: boolean; live: number; refused: number; owner: string; email: string; phone: string; since: number; ask: { id: string; address: string; landmark: string; day: string; time: string; files: Record<string, string> } | null }
interface DriverRow { id: number; status: string; note: string; duty: boolean; vehicle: string; plate: string; area: string; idKind: string; backer: string; backerPhone: string; sent: number; done: number; face: string; files: Record<string, string>; name: string; email: string; phone: string }
type TeamOrder = Order & { shop: string; phone: string; fee: number; /** What the AI saw in the video, and what it noticed. */ seen: string; noticed: string[]; code: string | null; fullPlace: string; packedAt: number; takenAt: number; collectedAt: number; doneAt: number };
interface Money { pay: { id: number; shop: string; phone: string; bank: { bank: string; number: string; name: string } | null; sum: number; less: number; count: number }[]; refund: { id: string; buyer: string; phone: string; why: string; sum: number }[]; held: number; heldCount: number }
interface AI { /** The last characters of the key, or nothing. */ key: string; on: boolean; most: number; today: number; trouble: { say: string; at: number } | null }
interface State { fee: number; ai: AI; me: { id: number; name: string }; items: Queue[]; live: LiveItem[]; shops: ShopRow[]; drivers: DriverRow[]; orders: TeamOrder[]; money: Money; team: { id: number; name: string; email: string; phone: string }[]; log: { who: string; did: string; at: number }[]; pay: number; mail: boolean }

const live = new Live<State>('team/state', (w) => w.team, 20000);
const act = (at: string, body?: object) => live.post(`team/${at}`, body);
const now = () => live.value!;
setInside((p) => /^\/team(\/|$)/.test(p));
const Call = ({ phone }: { phone: string }) => <a href={`tel:${phone.replace(/ /g, '')}`}>{phone}</a>;

/** Asks for a reason, with common ones ready to tap. */
function Why({ title, lead, ready, button, onSend, onClose }: { title: string; lead: string; ready: string[]; button: string; onSend: (note: string) => Promise<unknown>; onClose: () => void }) {
  const [note, setNote] = useState(''), [bad, setBad] = useState<Bad>({}), [busy, run] = useBusy(setBad);
  return (
    <Sheet title={title} onClose={onClose}><p>{lead}</p>
      <div class="reasons">{ready.map((r) => <button type="button" class="pill" key={r} onClick={() => { setNote((n) => (n.includes(r) ? n : `${n}${n && ' '}${r}`)); setBad({}); }}>{r}</button>)}</div>
      <Field label="What to tell them" error={bad.note}>{(p) => <textarea class="input" rows={4} maxLength={400} value={note} onInput={(e) => { setNote(e.currentTarget.value); setBad({}); }} {...p} />}</Field>
      <div class="both"><button class="btn soft" onClick={onClose}>Go back</button><button class="btn" disabled={busy} onClick={() => run(async () => { await onSend(note); onClose(); })}>{button}</button></div>
    </Sheet>
  );
}
const Facts = ({ rows }: { rows: [string, ComponentChildren][] }) => <dl class="facts">{rows.filter(([, v]) => v).map(([k, v]) => <div key={k}><dt>{k}</dt><dd>{v}</dd></div>)}</dl>;
const Shots = ({ files }: { files: [string, string][] }) => <ul class="shots">{files.filter(([, u]) => u).map(([t, u]) => <li key={u}><a href={u} target="_blank" rel="noopener"><img src={small(u)} alt={t} loading="lazy" /></a>{t}</li>)}</ul>;

/** What the AI thinks someone should look at. */
const Noticed = ({ title, list, children }: { title: string; list: string[]; children?: ComponentChildren }) => (list.length ? <div class="fix"><Ic name="ask" /><div><b>{title}</b>{list.map((t) => <p key={t}>{t}</p>)}{children}</div></div> : null);

// ——— Items

const itemWhy = ['The photos are too dark.', 'The photos are from the internet. Use your own.', 'We need a photo of the label or model.', 'The description doesn’t match the photos.', 'The price looks wrong.'];
const Items = () => {
  const { items } = now();
  return (
    <><Head title="Items to check" /><div class="page">
      {!items.length ? <Empty title="Nothing to check" action={<a class="btn soft" href="/team/live">See what’s on sale</a>}>New items from sellers show up here. We’ll email you too.</Empty> : (
        <><ul class="rows">{items.map((i) => <li key={i.id}><a class="row" href={`/team/items/${i.id}`}><Thumb src={i.photos[0]} /><span class="timed"><b>{i.name}</b><small>{i.shop}, {naira(i.price)}{i.large && ', large'}{i.again && ', sent again'}{i.noticed.length > 0 && '. Look closely.'}</small><em>{when(i.sent)}</em></span><Ic name="right" size={20} /></a></li>)}</ul><p class="after"><a href="/team/live">See what’s on sale</a></p></>
      )}
    </div></>
  );
};

function Review({ id }: { id: string }) {
  const { items } = now(), at = items.findIndex((i) => i.id === id), i = items[at], [ask, setAsk] = useState<'' | 'fix' | 'refuse'>(''), [busy, run] = useBusy();
  if (!i) return <><Head title="Item" back="/team" /><div class="page"><Empty title="This one is done" action={<a class="btn" href="/team">See what’s left</a>}>Someone has checked it, or the seller deleted it.</Empty></div></>;
  const next = items[at + 1] ?? items[at - 1], onward = () => go(next ? `/team/items/${next.id}` : '/team', { replace: true });
  const send = (what: string, note = '') => act('item', { id: i.id, sent: i.sent, do: what, note });
  return (
    <><Head title={i.name} back="/team" />
      <div class="page review">
        <div>
          <Noticed title="Our check noticed this" list={i.noticed}><p>The seller saw it and sent the item anyway.</p></Noticed>
          <Shots files={i.photos.map((p, n) => [`Photo ${n + 1}`, p])} />
        </div>
        <aside class="action">
          <h2>Check that</h2>
          <ul class="must"><li>The photos are their own, and clear</li><li>The description matches the photos{i.sealed && ', and names the model'}</li>{i.used && <li>Any damage is shown or mentioned</li>}<li>{i.large ? 'It’s really too big for a bike' : 'A bike can carry it'}</li><li>The price makes sense, and it’s something we allow</li></ul>
          <button class="btn" disabled={busy} onClick={() => run(async () => { await send('approve'); toast(`${i.name} is live`); onward(); })}>Approve it</button>
          <div class="both"><button class="btn soft" onClick={() => setAsk('fix')}>Ask for a fix</button><button class="btn soft redder" onClick={() => setAsk('refuse')}>Refuse it</button></div>
          <Facts rows={[['Buyers pay', <>{naira(withFee(i.price, now().fee))}{i.was && <s>{naira(withFee(i.was, now().fee))}</s>}</>], ['The seller gets', naira(i.price)], ['Delivery', i.large ? 'Too big for a bike, so the seller handles it' : 'By bike'], ['Kind', i.kind], ['Condition', i.used ? 'Fairly used' : i.sealed ? 'New, still sealed' : 'New'], ['In stock', i.stock.map((s) => (s.label ? `${s.label}: ${s.left}` : s.left)).join(', ')], ['Shop', <>{i.shop}{i.badge && <Badge size={18} />}</>], ['Seller', <>{i.owner}, <Call phone={i.phone} /></>], ['Sent', when(i.sent)]]} />
          <p class="about">{i.about}</p>
        </aside>
      </div>
      {ask && <Why key={ask} title={ask === 'fix' ? 'What needs fixing?' : 'Why can’t we list it?'} lead={ask === 'fix' ? 'They can change it and send it again.' : 'They can’t send this item again. Use this for things we don’t allow, or for fakes.'} ready={ask === 'fix' ? itemWhy : ['This looks like a copy of a brand.', 'We don’t allow this kind of item.', 'You’ve sent something different from what you’re selling.']} button={ask === 'fix' ? 'Send it back' : 'Refuse it'} onClose={() => setAsk('')} onSend={async (note) => { await send(ask, note); toast(ask === 'fix' ? 'Sent back to the seller' : 'Refused'); onward(); }} />}
    </>
  );
}

function OnSale() {
  const [q, setQ] = useState(''), [off, setOff] = useState<LiveItem | null>(null);
  const list = now().live.filter((i) => `${i.name} ${i.shop} ${i.kind}`.toLowerCase().includes(q.trim().toLowerCase()));
  return (
    <><Head title="On sale" back="/team" /><div class="page">
      <Find value={q} onValue={setQ} label="Search items and shops" />
      {!list.length ? <Empty title={q ? `Nothing for “${q}”` : 'Nothing is on sale yet'}>{q ? 'Try a shorter word.' : 'Items show here once you approve them.'}</Empty> : <ul class="rows">{list.map((i) => <li key={i.id}><div class="row"><Thumb src={i.photo} /><span><b>{i.name}</b><small>{i.shop}, {naira(i.price)}</small></span><button class="link red" onClick={() => setOff(i)}>Take down</button></div></li>)}</ul>}
      {off && <Why title={`Take down ${off.name}?`} lead="Buyers stop seeing it. The seller can fix it and send it again." ready={['A buyer received something different.', 'This item isn’t allowed.', 'The price is wrong.']} button="Take it down" onClose={() => setOff(null)} onSend={async (note) => { await act('item', { id: off.id, do: 'takedown', note }); toast('Taken down'); }} />}
    </div></>
  );
}
const Find = ({ value, onValue, label }: { value: string; onValue: (v: string) => void; label: string }) => <label class="find wide"><Ic name="se" size={20} /><span class="sr">{label}</span><input type="search" placeholder={label} value={value} onInput={(e) => onValue(e.currentTarget.value)} /></label>;

// ——— Shops and badges

function Shops() {
  const [q, setQ] = useState(''), { shops } = now(), asks = shops.filter((s) => s.ask).sort((a, b) => a.badge - b.badge);
  const list = shops.filter((s) => `${s.shop} ${s.owner} ${s.email} ${s.phone.replace(/ /g, '')}`.toLowerCase().includes(q.trim().toLowerCase()));
  return (
    <><Head title="Shops" /><div class="page">
      {asks.length > 0 && <section class="group"><h2>Badge requests</h2><ul class="rows">{asks.map((s) => <li key={s.id}><a class="row" href={`/team/shops/${s.id}`}><span class="blob"><Ic name={s.badge === 2 ? 'pin' : 'shield'} /></span><span><b>{s.shop}</b><small>{s.badge === 1 ? 'Read their details' : `Visit on ${s.ask!.day}, ${lower(s.ask!.time)}`}</small></span><Ic name="right" size={20} /></a></li>)}</ul></section>}
      <section class="group"><h2>{count(shops.length, 'shop')}</h2>
        {shops.length > 5 && <Find value={q} onValue={setQ} label="Search shops, people or numbers" />}
        {!shops.length ? <p class="lead">Shops show here as soon as sellers open them.</p> : <ul class="rows">{list.map((s) => <li key={s.id}><a class="row" href={`/team/shops/${s.id}`}><span class="blob"><Ic name="shop" /></span><span><b class="named">{s.shop}{s.badge === 3 && <Badge size={18} />}</b><small>{s.owner}, {count(s.live, 'item')} on sale{s.blocked && ', paused'}</small></span><Ic name="right" size={20} /></a></li>)}</ul>}
      </section>
    </div></>
  );
}

function ShopPage({ id }: { id: string }) {
  const s = now().shops.find((x) => String(x.id) === id), [ask, setAsk] = useState<'' | 'back' | 'remove' | 'pause'>(''), [busy, run] = useBusy();
  if (!s) return <><Head title="Shop" back="/team/shops" /><div class="page"><Empty title="We can’t find that shop">It may have been removed.</Empty></div></>;
  const badge = (what: string, say: string, note = '') => act('badge', { id: s.id, do: what, note }).then(() => toast(say));
  return (
    <><Head title={s.shop} back="/team/shops" /><div class="page review">
      <div>
        {!s.ask && <div class="scene peach tall"><ShopFront name={s.shop} kind={s.kind} open={!s.blocked} badge={s.badge === 3} /><div class="road" /></div>}
        {s.ask && <Shots files={[['The front', s.ask.files.front], ['Inside', s.ask.files.inside], [s.ask.id, s.ask.files.paper], ['Business papers', s.ask.files.cac]]} />}
      </div>
      <aside class="action">
        {s.badge === 1 && <><h2>They want the badge</h2><ul class="must"><li>The sign shows “{s.shop}”</li><li>The name on the ID is {s.owner}</li><li>You can go on {s.ask!.day}, {lower(s.ask!.time)}</li></ul><button class="btn" disabled={busy} onClick={() => run(() => badge('book', 'Visit booked. We’ve emailed them.'))}>Book the visit</button></>}
        {s.badge === 2 && <><h2>Visit on {s.ask!.day}, {lower(s.ask!.time)}</h2><ul class="must"><li>The shop is where they say it is</li><li>It looks like their photos</li><li>{s.owner} is there with their ID</li></ul><button class="btn" disabled={busy} onClick={() => run(() => badge('verify', `${s.shop} is verified`))}>We went, and it matches</button></>}
        {s.ask && <button class="btn soft" onClick={() => setAsk('back')}>Send it back</button>}
        <Facts rows={[['Where', s.ask?.address || s.area], ['Near', s.ask?.landmark], ['Owner', s.owner], ['Phone', <Call phone={s.phone} />], ['Email', s.email], ['Sells', s.kind], ['On sale', count(s.live, 'item')], ['Refused', s.refused > 0 && count(s.refused, 'item')], ['Opened', when(s.since)]]} />
        {s.badge === 3 && <button class="link red" onClick={() => setAsk('remove')}>Remove the badge</button>}
        {s.blocked ? <button class="btn soft" disabled={busy} onClick={() => run(async () => { await act('shop', { id: s.id, blocked: false }); toast('Shop reopened'); })}>Reopen this shop</button> : <button class="link red" onClick={() => setAsk('pause')}>Pause this shop</button>}
      </aside>
      {ask === 'back' && <Why title="Why are you sending it back?" lead="They can keep selling, and ask again." ready={['The photo of your ID isn’t clear.', 'We can’t see your shop’s sign.', 'The shop we visited doesn’t match your photos.', 'Nobody was there when we came.']} button="Send it back" onClose={() => setAsk('')} onSend={(n) => badge('back', 'Sent back', n)} />}
      {ask === 'remove' && <Why title="Remove the badge?" lead="They can keep selling without it." ready={['The shop has moved.', 'Buyers received the wrong items.']} button="Remove it" onClose={() => setAsk('')} onSend={(n) => badge('remove', 'Badge removed', n)} />}
      {ask === 'pause' && <Why title={`Pause ${s.shop}?`} lead="Buyers can’t see it, and the seller can’t use it until you reopen it." ready={['Buyers received items they didn’t order.', 'We couldn’t reach you about an order.']} button="Pause it" onClose={() => setAsk('')} onSend={async (note) => { await act('shop', { id: s.id, blocked: true, note }); toast('Shop paused'); }} />}
    </div></>
  );
}

// ——— Drivers

const driverSays: Record<string, string> = { waiting: 'Check their papers', fix: 'Waiting for them to fix something', approved: 'Approved', declined: 'Declined', paused: 'Paused' };
function Drivers() {
  const { drivers } = now(), groups: [string, DriverRow[]][] = [['To check', drivers.filter((d) => d.status === 'waiting')], ['Delivering', drivers.filter((d) => d.status === 'approved')], ['Everyone else', drivers.filter((d) => !['waiting', 'approved'].includes(d.status))]];
  return (
    <><Head title="Drivers" /><div class="page">
      {!drivers.length ? <Empty title="No drivers yet">Share {location.host}/drive with people who want to deliver. Their applications show up here.</Empty> : groups.filter(([, l]) => l.length).map(([t, l]) => <section class="group" key={t}><h2>{t}</h2><ul class="rows">{l.map((d) => <li key={d.id}><a class="row" href={`/team/drivers/${d.id}`}><img class="face" src={small(d.face)} alt="" /><span><b>{d.name}</b><small>{d.vehicle}, {d.status === 'approved' ? `${d.duty ? 'working now' : 'not working now'}, ${d.done} done` : lower(driverSays[d.status])}</small></span><Ic name="right" size={20} /></a></li>)}</ul></section>)}
    </div></>
  );
}

function DriverPage({ id }: { id: string }) {
  const d = now().drivers.find((x) => String(x.id) === id), [ask, setAsk] = useState<'' | 'fix' | 'decline' | 'pause'>(''), [busy, run] = useBusy();
  if (!d) return <><Head title="Driver" back="/team/drivers" /><div class="page"><Empty title="We can’t find that driver">They may have been removed.</Empty></div></>;
  const send = (what: string, say: string, note = '') => act('driver', { id: d.id, do: what, note }).then(() => toast(say));
  return (
    <><Head title={d.name} back="/team/drivers" /><div class="page review">
      <div><Shots files={[['Their face', d.face], ...Object.entries(d.files).map(([k, v]) => [k === 'ID' ? d.idKind : k, v] as [string, string])]} /></div>
      <aside class="action">
        {d.status === 'waiting' ? <><h2>Check that</h2><ul class="must"><li>Their face matches their ID</li><li>The name on the ID is {d.name}</li>{d.plate && <li>The plate says {d.plate}</li>}{d.files.Licence && <li>The licence hasn’t expired</li>}<li>{d.backer} knows them. Call <Call phone={d.backerPhone} /></li></ul>
          <button class="btn" disabled={busy} onClick={() => run(() => send('approve', `${first(d.name)} can start delivering`))}>Approve {first(d.name)}</button><div class="both"><button class="btn soft" onClick={() => setAsk('fix')}>Ask for a fix</button><button class="btn soft redder" onClick={() => setAsk('decline')}>Decline</button></div></>
          : <><h2>{driverSays[d.status]}</h2>{d.note && <p>{d.note}</p>}</>}
        <Facts rows={[['Phone', <Call phone={d.phone} />], ['Email', d.email], ['Delivers with', d.vehicle], ['Plate', d.plate], ['Works in', d.area], ['Speaks for them', <>{d.backer}, <Call phone={d.backerPhone} /></>], ['Deliveries done', d.done > 0 && d.done], ['Applied', when(d.sent)]]} />
        {d.status === 'approved' && <button class="link red" onClick={() => setAsk('pause')}>Pause this driver</button>}
        {d.status === 'paused' && <button class="btn soft" disabled={busy} onClick={() => run(() => send('resume', 'They can deliver again'))}>Let them deliver again</button>}
      </aside>
      {ask && <Why key={ask} title={{ fix: 'What needs fixing?', decline: `Decline ${first(d.name)}?`, pause: `Pause ${first(d.name)}?` }[ask]} lead={{ fix: 'They can change it and send it again.', decline: 'They can’t apply again with this account.', pause: 'They won’t see deliveries until you let them back.' }[ask]} ready={{ fix: ['The photo of your ID isn’t clear.', 'We can’t read the plate number.', 'We need a clearer photo of your face.', 'We couldn’t reach the person you named.'], decline: ['We have enough drivers for now.', 'Your papers don’t match your details.'], pause: ['An item didn’t reach its buyer.', 'We couldn’t reach you.'] }[ask]} button={{ fix: 'Send it back', decline: 'Decline', pause: 'Pause them' }[ask]} onClose={() => setAsk('')} onSend={(n) => send(ask, { fix: 'Sent back', decline: 'Declined', pause: 'Paused' }[ask], n)} />}
    </div></>
  );
}

// ——— Orders

const says = (o: TeamOrder) => (o.cancelled ? 'Cancelled' : o.back ? `${first(o.driver?.name ?? 'The driver')} is taking it back` : ['Waiting for the seller’s video', o.driver ? `${first(o.driver.name)} is collecting it` : 'No driver yet', o.way === 'pickup' ? 'Ready at the shop' : o.way === 'seller' ? 'The seller and buyer are agreeing on delivery' : `With ${first(o.driver?.name ?? 'the driver')}`, o.report ? 'The buyer reported a problem' : o.way === 'pickup' ? 'Collected' : 'Delivered'][o.stage]);
/** The AI noticed something in the video, and nobody on the team has looked at it yet. */
const doubt = (o: TeamOrder) => !o.cancelled && o.noticed.length > 0 && o.stage < 3;
function Orders() {
  const { orders, live: items } = now(), [testing, setTesting] = useState(false), going = (o: TeamOrder) => !o.cancelled && (o.stage < 3 || !!o.report), open = orders.filter(going), rest = orders.filter((o) => !going(o)), { pay, refund } = now().money;
  const row = (o: TeamOrder) => <li key={o.id}><a class="row" href={`/team/orders/${o.id}`}><Thumb src={o.lines[0]?.photo} tone={o.problem || o.report || doubt(o) ? 'blush' : 'peach'} /><span class="timed"><b>{o.shop} to {o.buyer}</b><small>{o.report && !o.cancelled ? `Reported: ${o.report}` : o.problem ? `Problem: ${o.problem}` : doubt(o) ? 'The video may not match' : says(o)}{o.test && ', a test'}</small><em>{when(o.at)}</em></span><Ic name="right" size={20} /></a></li>;
  return (
    <><Head title="Orders">{items.length > 0 && <button class="btn soft small" onClick={() => setTesting(true)}>Make a test order</button>}</Head><div class="page">
      {orders.length > 0 && <a class="row boxed" href="/team/money"><span class="blob"><Ic name="bank" /></span><span><b>{pay.length + refund.length ? 'Money to send' : 'Money'}</b><small>{pay.length + refund.length ? `${count(pay.length, 'shop')} to pay, ${count(refund.length, 'buyer')} to refund` : 'Nothing to send right now'}</small></span><Ic name="right" size={20} /></a>}
      {!orders.length ? <Empty title="No orders yet" action={items.length ? <button class="btn" onClick={() => setTesting(true)}>Make a test order</button> : undefined}>Real orders come once buyers can order in the app. {items.length ? 'A test order lets you try every step now.' : 'Approve an item, and you can make a test order to try every step.'}</Empty> : <>{open.length > 0 && <section class="group"><h2>Happening now</h2><ul class="rows">{open.map(row)}</ul></section>}{rest.length > 0 && <section class="group"><h2>Finished</h2><ul class="rows">{rest.map(row)}</ul></section>}</>}
      {testing && <Test onClose={() => setTesting(false)} />}
    </div></>
  );
}
function Test({ onClose }: { onClose: () => void }) {
  const { live: items } = now(), [item, setItem] = useState(String(items[0].id)), large = items.find((i) => String(i.id) === item)?.large, [way, setWay] = useState('A driver delivers it'), [busy, run] = useBusy();
  return (
    <Sheet title="Make a test order" onClose={onClose}><p>The seller, and drivers if you choose delivery, see it as a test. It doesn’t change sales or stock.</p>
      <Field label="Item">{(p) => <select class="input" value={item} onChange={(e) => setItem(e.currentTarget.value)} {...p}>{items.map((i) => <option key={i.id} value={i.id}>{i.name}, {i.shop}</option>)}</select>}</Field>
      {large ? <p>It’s too big for a bike, so the chat will ask the seller to deliver it.</p> : <Pick label="How does it get to the buyer?" name="way" options={['A driver delivers it', 'They collect it']} value={way} onPick={setWay} />}
      <button class="btn" disabled={busy} onClick={() => run(async () => { await act('test-order', { item: Number(item), way: way.startsWith('A') ? 'delivery' : 'pickup' }); onClose(); toast('Test order made. The seller can film it now.'); })}>Make the order</button></Sheet>
  );
}
function OrderPage({ id }: { id: string }) {
  const o = now().orders.find((x) => x.id === id), [ask, setAsk] = useState<'' | 'cancel' | 'report' | 'refund' | 'refilm'>(''), [busy, run] = useBusy();
  if (!o) return <><Head title="Order" back="/team/orders" /><div class="page"><Empty title="We can’t find that order">It may be too old to show here.</Empty></div></>;
  const send = (what: string, say: string, note = '') => act('order', { id: o.id, do: what, note }).then(() => toast(say)), done = !o.cancelled && o.stage === 3 && !o.settledAt, atShop = !o.cancelled && o.stage === (o.way === 'delivery' ? 1 : 2);
  return (
    <><Head title={o.id} back="/team/orders" /><div class="page review">
      <div>
        <h2 class="big">{says(o)}</h2>{o.cancelled && <p class="lead">{o.cancelled}</p>}
        {o.problem && !o.cancelled && <div class="fix"><Ic name="ask" /><div><b>{o.driver ? `${first(o.driver.name)} has a problem` : 'There’s a problem'}</b><p>{o.problem}</p>{o.stage > 0 && <button class="link" disabled={busy} onClick={() => run(() => send('solved', 'Marked as solved'))}>It’s solved</button>}{o.stage === 2 && o.driver && !o.back && <> <button class="link red" disabled={busy} onClick={() => run(() => send('back', 'We’ve told the driver and the seller'))}>Send it back to the shop</button></>}</div></div>}
        {doubt(o) && <Noticed title="The video may not match" list={o.noticed}><p>The seller sent it anyway. Compare it with the listing below.</p><button class="link" disabled={busy} onClick={() => run(() => send('looked', 'Thank you'))}>It’s fine</button></Noticed>}
        {o.report && done && <div class="fix"><Ic name="ask" /><div><b>What the buyer said</b><p>{o.report}</p><p>Compare it with the seller’s video below, and call them both.</p></div></div>}
        {o.video && <video src={o.video} controls playsInline preload="metadata" aria-label="The seller’s video of this order" />}
        {o.seen && <p class="aside"><Ic name="film" size={20} /><span>Our AI saw: {o.seen}</span></p>}
        <Shots files={o.lines.map((l) => [`Listed: ${l.name}`, l.photo] as [string, string])} />
      </div>
      <aside class="action">
        {o.code && !o.cancelled && o.stage < 3 && <div class="show"><span>The test buyer’s code</span><b>{o.code}</b></div>}
        {o.report && done && <><button class="btn" disabled={busy} onClick={() => run(() => send('keep', 'The seller will be paid'))}>Pay the seller</button><button class="btn soft redder" onClick={() => setAsk('refund')}>Return the buyer’s money</button></>}
        {o.back && !o.cancelled && <button class="btn" disabled={busy} onClick={() => run(() => send('returned', 'Marked as back at the shop'))}>It’s back at the shop</button>}
        <Facts rows={[['What', o.lines.map((l) => `${l.qty > 1 ? `${l.qty} × ` : ''}${l.name}${l.option && `, ${lower(l.option)}`}`).join('; ')], ['Shop', o.shop], ['Buyer', <>{o.buyer}, <Call phone={o.phone} /></>], ['Going to', o.way === 'pickup' ? 'They collect it' : o.fullPlace], ['Too big for a bike', o.way === 'seller' && 'They agree on delivery in their chat'], ['Buyer paid', <>{naira(buyerPaid(o) + o.fee)}{o.fee > 0 && <small> with {naira(o.fee)} delivery</small>}</>], ['The seller gets', naira(total(o))], ['Driver', o.driver && <>{o.driver.name}, <Call phone={o.driver.phone} /></>], ['Why it’s coming back', o.back], ['Paid', when(o.at)], ['Film before', !o.cancelled && o.stage === 0 && until(o.filmBy)], ['Filmed', o.packedAt > 0 && when(o.packedAt)], ['Accepted', o.takenAt > 0 && when(o.takenAt)], ['Collected', o.collectedAt > 0 && when(o.collectedAt)], ['Finished', o.doneAt > 0 && when(o.doneAt)], ['Seller’s money', !o.test && (o.settledAt ? `Sent ${lower(when(o.settledAt))}` : done && (o.report ? 'Held' : o.dueAt > Date.now() ? `Kept until ${until(o.dueAt)}` : 'Ready to send'))]]} />
        {atShop && <button class="btn soft" onClick={() => setAsk('refilm')}>Ask for a new video</button>}
        {!o.cancelled && o.stage < 3 && <button class="link red" onClick={() => setAsk('cancel')}>Cancel this order</button>}
        {done && !o.report && o.dueAt > Date.now() && <button class="link red" onClick={() => setAsk('report')}>The buyer says something is wrong</button>}
      </aside>
      {ask && <Why key={ask} title={{ refilm: 'What’s wrong with the video?', cancel: 'Cancel this order?', report: 'What did the buyer say?', refund: 'Return the buyer’s money?' }[ask]} lead={{ refilm: 'The seller films it again, and gets another 24 hours to do it.', cancel: 'The seller sees what you write.', report: 'The seller sees it, and their money stays with us until you decide.', refund: 'The seller won’t be paid, and sees what you write.' }[ask]} ready={{ refilm: ['It isn’t the item they bought.', 'We can’t see it clearly.', 'It looks damaged.'], cancel: ['The buyer changed their mind.', 'No driver could collect it.', 'The seller couldn’t send it.'], report: ['It stopped working.', 'It’s not what they ordered.', 'It was damaged.'], refund: ['The item isn’t the one in the video.', 'The item didn’t work.'] }[ask]} button={{ refilm: 'Ask for a new video', cancel: 'Cancel it', report: 'Hold the money', refund: 'Return the money' }[ask]} onClose={() => setAsk('')} onSend={(note) => send(ask, { refilm: 'We’ve asked the seller', cancel: 'Order cancelled', report: 'The money is on hold', refund: 'Added to money to send' }[ask], note)} />}
    </div></>
  );
}

// ——— Money

function MoneyPage() {
  const { pay, refund, held, heldCount } = now().money, [busy, run] = useBusy(), [sure, setSure] = useState<{ title: string; text: string; send: () => Promise<unknown> } | null>(null);
  return (
    <><Head title="Money to send" back="/team/orders" /><div class="page">
      {!pay.length && !refund.length && <Empty title="Nothing to send">Sellers show here 2 days after their buyer gets the item. Buyers show here when we owe them money for an order.</Empty>}
      {pay.length > 0 && <section class="group"><h2>To sellers</h2><ul class="rows">{pay.map((p) => <li key={p.id}><div class="row send"><span><b>{naira(p.sum)} to {p.shop}</b><small>{p.bank ? `${p.bank.bank}, ${p.bank.number}, ${p.bank.name}` : <>No bank account yet. Call <Call phone={p.phone} /></>}</small><small>{count(p.count, 'order')}{p.less > 0 && `, less ${naira(p.less)} for returns`}</small></span>{p.bank && <button class="btn soft small" onClick={() => setSure({ title: `Have you sent ${naira(p.sum)}?`, text: `To ${p.bank!.name}, ${p.bank!.bank}, ${p.bank!.number}. We’ll tell ${p.shop} it’s on its way.`, send: () => act('paid', { shop: p.id, sum: p.sum }) })}>I’ve sent it</button>}</div></li>)}</ul></section>}
      {refund.length > 0 && <section class="group"><h2>Back to buyers</h2><ul class="rows">{refund.map((r) => <li key={r.id}><div class="row send"><span><b>{naira(r.sum)} to {r.buyer}</b><small><a href={`/team/orders/${r.id}`}>{r.id}</a>, <Call phone={r.phone} /></small><small>{r.why}</small></span><button class="btn soft small" onClick={() => setSure({ title: `Have you sent ${naira(r.sum)}?`, text: `Back to ${r.buyer}, for ${r.id}.`, send: () => act('refunded', { id: r.id, sum: r.sum }) })}>I’ve sent it</button></div></li>)}</ul></section>}
      {heldCount > 0 && <p class="lead">We’re keeping {naira(held)} from {count(heldCount, 'order')}, either for the 2 days after delivery or because the buyer reported a problem.</p>}
      {sure && <Sheet title={sure.title} onClose={() => setSure(null)}><p>{sure.text}</p><div class="both"><button class="btn soft" onClick={() => setSure(null)}>Not yet</button><button class="btn" disabled={busy} onClick={() => run(async () => { await sure.send(); setSure(null); toast('Marked as sent'); })}>Yes, I’ve sent it</button></div></Sheet>}
    </div></>
  );
}

// ——— The team itself

function Team() {
  const { team, log, pay, me, mail } = now(), [email, setEmail] = useState(''), [link, setLink] = useState(''), [bad, setBad] = useState<Bad>({}), [amount, setAmount] = useState(pay ? String(pay) : ''), [busy, run] = useBusy(setBad), [out, setOut] = useState<State['team'][0] | null>(null);
  return (
    <><Head title="Team" /><div class="page narrow">
      {!mail && <div class="fix"><Ic name="msg" /><div><b>Email isn’t set up yet</b><p>Sellers and drivers can use the website, but nobody gets emails or sign-up codes until it is.</p></div></div>}
      <Alerts title="Alerts on this phone" url="/team">Your phone tells you when an item, a shop or a driver needs checking.</Alerts>
      <a class="row boxed" href="/team/ai"><span class="blob"><Ic name="se" /></span><span><b>AI checks</b><small>{now().ai.trouble ? now().ai.trouble!.say : now().ai.on ? `On. ${count(now().ai.today, 'check')} today.` : now().ai.key ? 'Turned off' : 'Not set up yet'}</small></span><Ic name="right" size={20} /></a>
      <form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { await act('pay', { pay: Number(amount) || 0 }); toast('Saved. New deliveries use it.'); }); }}>
        <h2>What drivers earn</h2>
        <Field label="For each delivery" hint={amount ? 'Drivers see it before they accept. Deliveries already waiting keep the old amount.' : 'Leave it empty and drivers won’t see an amount.'}>{(p) => <span class="money"><b>₦</b><input class="input" inputMode="numeric" value={amount && Number(amount).toLocaleString('en-NG')} onInput={(e) => setAmount(e.currentTarget.value.replace(/\D/g, '').replace(/^0+/, '').slice(0, 6))} {...p} /></span>}</Field>
        <button class="btn soft" disabled={busy || Number(amount || 0) === pay}>Save</button>
      </form>
      <section><h2>People on the team</h2>
        <ul class="rows">{team.map((t) => <li key={t.id}><div class="row"><span><b>{t.name}{t.id === me.id && ' (you)'}</b><small>{t.email}</small></span>{t.id !== me.id && <button class="link red" onClick={() => setOut(t)}>Remove</button>}</div></li>)}</ul>
        <form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { setLink((await act('invite', { email })).link); setEmail(''); }); }}>
          <Field label="Invite someone" type="email" value={email} onInput={(e) => { setEmail(e.currentTarget.value); setBad({}); }} error={bad.email} hint="They can do everything you can, including removing people." />
          <button class="btn soft" disabled={busy || !email.trim()}>Make an invitation</button></form>
        {link && <div class="aside"><Ic name="lock" size={20} /><div><b>Send them this link.</b> It works once, for 7 days.<br /><code>{link}</code><br /><button class="link" onClick={() => navigator.clipboard.writeText(link).then(() => toast('Link copied'), () => toast('Press and hold the link to copy it'))}>Copy the link</button></div></div>}
      </section>
      <section><h2>What the team has done</h2>{log.length ? <ul class="log">{log.map((l, i) => <li key={i}>{l.did}<small>{l.who}, {lower(when(l.at))}</small></li>)}</ul> : <p class="lead">Every approval and refusal is written here, with who did it.</p>}</section>
      <button class="link red" onClick={async () => { await forgetPhone(); await live.logOut(); go('/team', { force: true }); }}><Ic name="out" size={20} />Log out</button>
      {out && <Sheet title={`Remove ${out.name}?`} onClose={() => setOut(null)}><p>They won’t be able to open this page any more.</p><div class="both"><button class="btn soft" onClick={() => setOut(null)}>Keep them</button><button class="btn red" disabled={busy} onClick={() => run(async () => { await act('remove', { id: out.id }); setOut(null); })}>Remove</button></div></Sheet>}
    </div></>
  );
}

// ——— The AI

function AIPage() {
  const { ai } = now(), [key, setKey] = useState(''), [most, setMost] = useState(String(ai.most)), [bad, setBad] = useState<Bad>({}), [said, setSaid] = useState(''), [change, setChange] = useState(false), [busy, run] = useBusy(setBad);
  return (
    <><Head title="AI checks" back="/team/people" /><div class="page narrow">
      <p class="lead">Claude, an AI made by Anthropic, looks at new items and at sellers’ videos. It tells sellers what looks wrong, and tells you when they carry on anyway. It never stops anyone.</p>
      {ai.trouble && <div class="fix"><Ic name="ask" /><div><b>The last check didn’t work</b><p>{ai.trouble.say} That was {lower(when(ai.trouble.at))}. Sellers can still sell and film as usual.</p></div></div>}
      {said && <div class="aside"><Ic name="chk" size={20} /><div><b>It works.</b> We showed it a photo of slippers listed as a fridge, and it said: “{said}”</div></div>}
      {ai.key && (
        <>
          <Switch on={ai.on} label={ai.on ? 'The AI checks are on' : 'The AI checks are off'} onChange={(on) => run(() => act('ai', { on }))}>{ai.on ? `${ai.today} of ${ai.most} checks used today` : 'Sellers go straight on without them'}</Switch>
          <form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { await act('ai', { most: Number(most) || 0 }); toast('Saved'); }); }}>
            <Field label="Most checks in a day" hint="Each check costs about 5 US cents. After this many, sellers go on without one until tomorrow." inputMode="numeric" value={most} onInput={(e) => setMost(e.currentTarget.value.replace(/\D/g, '').slice(0, 4))} />
            <button class="btn soft" disabled={busy || Number(most || 0) === ai.most}>Save</button>
          </form>
        </>
      )}
      {!ai.key || change ? (
        <form noValidate onSubmit={(e) => { e.preventDefault(); setSaid(''); run(async () => { const r = await act('ai', { key }); setKey(''); setChange(false); setSaid(r.said); }); }}>
          <h2>{ai.key ? 'Change the key' : 'Turn it on'}</h2>
          {!ai.key && <ol class="path"><li class="on"><b>Make a key</b><p>Go to <a href="https://platform.claude.com" target="_blank" rel="noopener">platform.claude.com</a>, make an account and add a little credit. Set a monthly spending limit there too.</p></li><li class="on"><b>Copy it</b><p>Open “API keys” and create one. It starts with “sk-ant-”.</p></li><li class="on"><b>Paste it here</b><p>We try it on a photo first. It’s kept on our server, and nobody can see it again.</p></li></ol>}
          <Password label="Claude key" auto="new-password" value={key} onInput={(v) => { setKey(v); setBad({}); }} error={bad.key} />
          <button class="btn" disabled={busy || !key.trim()}>{busy ? 'Trying it…' : 'Try it and save'}</button>
        </form>
      ) : <section><h2>The key</h2><p class="lead">It ends in {ai.key}.</p><div class="outs"><button class="link" onClick={() => setChange(true)}>Change it</button><button class="link red" disabled={busy} onClick={() => run(async () => { await act('ai', { forget: true }); toast('Key removed. The AI checks are off.'); })}>Remove it</button></div></section>}
    </div></>
  );
}

// ——— Getting in

async function welcome(w: Who) {
  live.who = w;
  if (w.team) { await live.pull(); go('/team', { replace: true, force: true }); } else { toast('That account isn’t on the Malete team. Ask someone on the team to invite you.'); }
}
function Invited() {
  const [key] = useState(() => new URLSearchParams(location.search).get('key') ?? ''), { who } = live, [busy, run] = useBusy();
  if (who) return <div class="form"><h1>Join the team</h1><p class="lead">You’re logged in as {who.user.name}. Use this account for the Malete team?</p><button class="btn" disabled={busy} onClick={() => run(async () => welcome((await post('team/join', { key })).who))}>Join with this account</button><button class="btn soft" onClick={() => live.logOut()}>Use another account</button></div>;
  return <Join title="Join the Malete team" lead="Make your account. You’ll use it to check items, shops and drivers." at="team/join" extra={{ key }} onWho={welcome} />;
}

const tabs: [string, string, IconName, () => number][] = [['/team', 'Items', 'tag', () => now().items.length], ['/team/shops', 'Shops', 'shop', () => now().shops.filter((s) => s.badge === 1).length], ['/team/drivers', 'Drivers', 'truck', () => now().drivers.filter((d) => d.status === 'waiting').length], ['/team/orders', 'Orders', 'bag', () => now().orders.filter((o) => (o.problem || o.report || doubt(o)) && !o.cancelled).length + now().money.pay.length + now().money.refund.length], ['/team/people', 'Team', 'people', () => 0]];
function App() {
  useShared();
  const path = usePath(), { phase, value } = live;
  useEffect(() => { if (phase === 'ready' && !value && path !== '/team/join' && path !== '/team') go('/team', { replace: true, force: true }); }, [phase, path, !!value]);
  if (phase !== 'ready') return <Waiting phase={phase} why={live.why} retry={() => live.start()} />;
  if (!value) return <AppFrame><Enter scene={<ShopFront name="Malete team" kind="Home" open />}>{path === '/team/join' ? <Invited /> : <LogIn title="Malete team" onWho={welcome} />}</Enter></AppFrame>;
  const [, , sub, id] = path.split('/').map(decodeURIComponent);
  const page = sub === 'items' && id ? <Review key={id} id={id} /> : sub === 'live' ? <OnSale /> : sub === 'shops' ? (id ? <ShopPage key={id} id={id} /> : <Shops />) : sub === 'drivers' ? (id ? <DriverPage key={id} id={id} /> : <Drivers />) : sub === 'orders' ? (id ? <OrderPage key={id} id={id} /> : <Orders />) : sub === 'money' ? <MoneyPage /> : sub === 'ai' ? <AIPage /> : sub === 'people' ? <Team /> : <Items />;
  const on = (p: string) => (p === '/team' ? !['shops', 'drivers', 'orders', 'money', 'people', 'ai'].includes(sub) : path.startsWith(p) || (p === '/team/people' && sub === 'ai') || (p === '/team/orders' && sub === 'money'));
  return <AppFrame name="Malete team" home="/team" brand="Malete team" title="Malete team" path={path} deep={!!id || sub === 'money' || sub === 'ai'} tabs={tabs.map(([href, label, icon, dot]) => ({ href, label, icon, dot: dot(), on: on(href) }))}>{page}</AppFrame>;
}

startApp(live);
render(<App />, document.getElementById('app')!);
