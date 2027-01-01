/** Items, shops and bikers: checking them, and looking after the ones we have. */
import { useState } from 'preact/hooks';
import { useBusy } from '../api';
import { go } from '../router';
import { Badge, Empty, Head, ShopFront, Thumb } from '../ui';
import { count, first, lower, naira, often, small, toast, when, withFee } from '../words';
import { act, boss, Call, Chip, Facts, Filter, Find, HOME, Noticed, now, shortly, Shots, sideName, Table, useLoad, Why, type DriverRow, type LiveItem, type Queue, type Rated, type ShopRow } from './parts';
import { GivePoints, Rating } from './points';

// ——— Items

const dishWhy = ['The photos are too dark.', 'The photos are from the internet. Use your own.', 'The name isn’t clear.', 'Say what’s in it.', 'The price looks wrong.'];
const itemWhy = ['The photos are too dark.', 'The photos are from the internet. Use your own.', 'We need a photo of the label or model.', 'The description doesn’t match the photos.', 'The price looks wrong.'];
const Both = ({ on }: { on: 'items' | 'live' }) => <nav class="tabs links" aria-label="Items"><a href={`${HOME}/items`} aria-current={on === 'items' ? 'page' : undefined}>To check{now().items.length > 0 && ` (${now().items.length})`}</a><a href={`${HOME}/live`} aria-current={on === 'live' ? 'page' : undefined}>On sale ({now().live.length})</a></nav>;
export const Items = () => {
  const { items } = now();
  return (
    <><Head title="Items" /><div class="page board"><Both on="items" />
      {!items.length ? <Empty title="Nothing to check" icon="chk" action={<a class="btn soft" href={`${HOME}/live`}>See what’s on sale</a>}>New items and dishes from sellers show up here. We’ll email you too.</Empty>
        : <Table name="Items to check" first="Item" rows={items} id={(i) => i.id} href={(i) => `${HOME}/items/${i.id}`}
          main={(i) => ({ pic: <Thumb src={i.pic} size={52} />, title: i.name, sub: i.noticed.length ? 'Look closely at this one' : i.again ? 'Sent again' : i.large ? 'Large item' : undefined, phone: <>{i.shop}, {naira(i.price)}<br />{when(i.sent)}</> })}
          cols={[{ head: 'Shop', cell: (i) => i.shop }, { head: 'Side', cell: (i) => sideName(i.side) }, { head: 'Kind', cell: (i) => i.kind }, { head: 'Seller’s price', num: true, cell: (i) => naira(i.price) }, { head: 'Sent', tight: true, cell: (i) => when(i.sent) }]} />}
    </div></>
  );
};

export function Review({ id }: { id: string }) {
  const { items } = now(), at = items.findIndex((i) => i.id === id), i = items[at], [ask, setAsk] = useState<'' | 'fix' | 'refuse'>(''), [busy, run] = useBusy();
  if (!i) return <><Head title="Item" back={`${HOME}/items`} /><div class="page"><Empty title="This one is done" action={<a class="btn" href={`${HOME}/items`}>See what’s left</a>}>Someone has checked it, or the seller deleted it.</Empty></div></>;
  const fine = items.filter((x) => x.side === 'food' && x.shopId === i.shopId && !x.noticed.length);
  const next = items[at + 1] ?? items[at - 1], onward = () => go(next ? `${HOME}/items/${next.id}` : `${HOME}/items`, { replace: true });
  const send = (what: string, note = '') => act('item', { id: i.id, sent: i.sent, do: what, note });
  return (
    <><Head title={i.name} back={`${HOME}/items`} />
      <div class="page review">
        <div>
          {i.side === 'food' && fine.length > 1 && <Menu dishes={fine} />}
          <Noticed title="Our check noticed this" list={i.noticed}><p>The seller saw it and sent the item anyway.</p></Noticed>
          {i.photos.length ? <Shots files={i.photos.map((p, n) => [`Photo ${n + 1}`, p])} /> : <Shots files={[['No photo', i.pic]]} />}
        </div>
        <aside class="action">
          <h2>Check that</h2>
          <ul class="must">{i.side === 'food' ? <><li>It’s food or a drink, with a name buyers will understand</li>{i.photos.length > 0 && <li>The photos are their own, and show this dish</li>}</> : <><li>The photos are their own, and clear</li><li>The description matches the photos{i.sealed && ', and names the model'}</li>{i.used && <li>Any damage is shown or mentioned</li>}<li>{i.large ? 'It’s really too big for a bike' : 'A bike can carry it'}</li></>}<li>The price makes sense, and it’s something we allow</li></ul>
          <button class="btn" disabled={busy} onClick={() => run(async () => { await send('approve'); toast(`${i.name} is live`); onward(); })}>Approve it</button>
          <div class="both"><button class="btn soft" onClick={() => setAsk('fix')}>Ask for a fix</button><button class="btn soft redder" onClick={() => setAsk('refuse')}>Refuse it</button></div>
          <Facts rows={[['Buyers pay', <>{naira(withFee(i.price, now().fee))}{i.was && <s>{naira(withFee(i.was, now().fee))}</s>}</>], ['The seller gets', naira(i.price)], ['Delivery', i.large ? 'Too big for a bike, so the seller handles it' : 'By bike'], ['Kind', i.side === 'market' && i.kind], ['Goes under', i.side === 'food' && i.kind], ['Condition', i.side === 'market' && (i.used ? 'Fairly used' : i.sealed ? 'New, still sealed' : 'New')], [i.side === 'food' ? 'Can serve' : 'In stock', i.stock.map((s) => (s.label ? `${s.label}: ${s.left}` : s.left)).join(', ')], ['Shop', <>{i.shop}{i.badge && <Badge size={18} />}</>], ['Seller', <>{i.owner}, <Call phone={i.phone} /></>], ['Sent', when(i.sent)]]} />
          {i.about && <p class="about">{i.about}</p>}
        </aside>
      </div>
      {ask && <Why key={ask} title={ask === 'fix' ? 'What needs fixing?' : 'Why can’t we list it?'} lead={ask === 'fix' ? 'They can change it and send it again.' : 'They can’t send this item again. Use this for things we don’t allow, or for fakes.'} ready={ask === 'fix' ? (i.side === 'food' ? dishWhy : itemWhy) : ['This looks like a copy of a brand.', 'We don’t allow this kind of item.', 'You’ve sent something different from what you’re selling.']} button={ask === 'fix' ? 'Send it back' : 'Refuse it'} onClose={() => setAsk('')} onSend={async (note) => { await send(ask, note); toast(ask === 'fix' ? 'Sent back to the seller' : 'Refused'); onward(); }} />}
    </>
  );
}

/** The rest of what a kitchen sent, to approve in one go. What our check noticed something about stays out of it. */
function Menu({ dishes }: { dishes: Queue[] }) {
  const [busy, run] = useBusy(), { shop, shopId } = dishes[0];
  return (
    <section class="box sentmenu"><h2>{shop} sent {count(dishes.length, 'dish', 'dishes')}</h2>
      <ul>{dishes.map((d) => <li key={d.id}><a href={`${HOME}/items/${d.id}`}><Thumb src={d.pic} size={52} /><span><b>{d.name}</b><small>{d.kind}{!d.photos.length && ', no photo'}</small></span><em>{naira(withFee(d.price, now().fee))}</em></a></li>)}</ul>
      <button class="btn" disabled={busy} onClick={() => run(async () => { await act('menu', { shop: shopId, dishes: dishes.map(({ id, sent }) => ({ id, sent })) }); toast(`${dishes.length} dishes from ${shop} are live`); go(`${HOME}/items`, { replace: true }); })}>Approve all {dishes.length}</button>
    </section>
  );
}

export function OnSale() {
  const [q, setQ] = useState(''), [off, setOff] = useState<LiveItem | null>(null);
  const list = now().live.filter((i) => `${i.name} ${i.shop} ${i.kind}`.toLowerCase().includes(q.trim().toLowerCase()));
  return (
    <><Head title="Items" /><div class="page board"><Both on="live" />
      <Find value={q} onValue={setQ} label="Search items and shops" />
      {!list.length ? <Empty title={q ? `Nothing for “${q}”` : 'Nothing is on sale yet'} icon="tag">{q ? 'Try a shorter word.' : 'Items show here once you approve them.'}</Empty>
        : <Table name="On sale" first="Item" rows={list} id={(i) => i.id} main={(i) => ({ pic: <Thumb src={i.photo} size={48} />, title: i.name, phone: `${i.shop}, ${naira(i.price)}` })}
          cols={[{ head: 'Shop', cell: (i) => <a href={`${HOME}/shops/${i.shopId}`}>{i.shop}</a> }, { head: 'Kind', cell: (i) => i.kind }, { head: 'Rating', tight: true, cell: (i) => <Rating {...i} /> }, { head: 'Boost', tight: true, cell: (i) => (i.boost ? `${i.boost} a day` : '–') }, { head: 'Buyers pay', num: true, cell: (i) => naira(i.price) }, { head: 'Change', cell: (i) => <button class="link red" onClick={() => setOff(i)}>Take down</button>, end: true }]} />}
      {off && <Why title={`Take down ${off.name}?`} lead="Buyers stop seeing it. The seller can fix it and send it again." ready={['A buyer received something different.', 'This item isn’t allowed.', 'The price is wrong.']} button="Take it down" onClose={() => setOff(null)} onSend={async (note) => { await act('item', { id: off.id, do: 'takedown', note }); toast('Taken down'); }} />}
    </div></>
  );
}
// ——— Shops and badges

interface Sold { about: string; hours: string; open: boolean; userId: number; orders: number; cancelled: number; gets: number; fee: number; points: number; items: (Rated & { id: number; name: string; price: number; photo: string; status: string; left: number; boost: number })[] }
const itemSays: Record<string, ['calm' | 'good' | 'look' | 'bad', string]> = { live: ['good', 'On sale'], checking: ['look', 'To check'], fix: ['calm', 'Needs a fix'], refused: ['bad', 'Refused'], hidden: ['calm', 'Hidden'] };
type Show = 'all' | 'market' | 'food' | 'badge' | 'verified' | 'paused';
const match: Record<Show, (s: ShopRow) => boolean> = { all: () => true, market: (s) => s.side === 'market', food: (s) => s.side === 'food', badge: (s) => !!s.ask, verified: (s) => s.badge === 3, paused: (s) => s.blocked };
export function Shops() {
  const { shops } = now(), asked = new URLSearchParams(location.search).get('show') as Show | null, n = (k: Show) => shops.filter(match[k]).length;
  const [q, setQ] = useState(''), [show, setShow] = useState<Show>(asked && match[asked] ? asked : 'all');
  const list = shops.filter(match[show]).filter((s) => `${s.shop} ${s.owner} ${s.email} ${s.phone.replace(/ /g, '')} ${s.area}`.toLowerCase().includes(q.trim().toLowerCase())).sort((a, b) => (show === 'badge' ? a.badge - b.badge : 0));
  return (
    <><Head title="Shops" /><div class="page board">
      {!shops.length ? <Empty title="No shops yet" icon="shop">Shops show here as soon as sellers open them.</Empty> : <>
        <Find value={q} onValue={setQ} label="Search shops, people or numbers" />
        <Filter label="Which shops" options={[['all', 'All', n('all')], ['market', 'Marketplace', n('market')], ['food', 'Food', n('food')], ['badge', 'Want the badge', n('badge')], ['verified', 'Verified', n('verified')], ['paused', 'Paused', n('paused')]]} value={show} onPick={setShow} />
        {!list.length ? <Empty title={q ? `Nothing for “${q}”` : 'None right now'} icon="se">{q ? 'Try a shorter word.' : 'Shops like this show up here.'}</Empty>
          : <Table name="Shops" first="Shop" rows={list} id={(s) => s.id} href={(s) => `${HOME}/shops/${s.id}`}
            main={(s) => ({ pic: <img class="shoppic" src={s.photo ? small(s.photo) : `/img/${s.side === 'food' ? 'kitchen' : 'shop'}.svg`} alt="" loading="lazy" />, title: <span class="named">{s.shop}{s.badge === 3 && <Badge size={18} />}</span>, phone: `${s.owner}, ${count(s.live, 'item')} on sale` })}
            cols={[{ head: 'Owner', cell: (s) => s.owner }, { head: 'Side', cell: (s) => sideName(s.side) }, { head: 'Sells', cell: (s) => s.kind }, { head: 'Rating', tight: true, cell: (s) => <Rating {...s} /> }, { head: 'On sale', num: true, cell: (s) => s.live }, { head: 'Opened', tight: true, cell: (s) => when(s.since) }, { head: 'Now', cell: (s) => (s.leaving ? <Chip tone="look">Closing</Chip> : s.blocked ? <Chip tone="bad">Paused</Chip> : s.badge === 1 ? <Chip tone="look">Wants the badge</Chip> : s.badge === 2 ? <Chip tone="look">Visit {s.ask!.day}</Chip> : <Chip tone="good">Selling</Chip>), end: true }]} />}</>}
    </div></>
  );
}

export function ShopPage({ id }: { id: string }) {
  const s = now().shops.find((x) => String(x.id) === id), [ask, setAsk] = useState<'' | 'back' | 'remove' | 'pause' | 'picture' | 'points'>(''), [busy, run] = useBusy(), more = useLoad<{ shop: Sold }>(`shop?id=${id}`), m = more.value?.shop;
  if (!s) return <><Head title="Shop" back={`${HOME}/shops`} /><div class="page"><Empty title="We can’t find that shop">It may have been removed.</Empty></div></>;
  const badge = (what: string, say: string, note = '') => act('badge', { id: s.id, do: what, note }).then(() => toast(say));
  return (
    <><Head title={s.shop} back={`${HOME}/shops`} /><div class="page review">
      <div>
        <ShopFront name={s.shop} side={s.side} photo={s.photo} open={!s.blocked} badge={s.badge === 3} />
        {s.photo && <button class="link red" onClick={() => setAsk('picture')}>Take down this picture</button>}
        {s.ask && <Shots files={[['The front', s.ask.files.front], ['Inside', s.ask.files.inside], [s.ask.id, s.ask.files.paper], ['Business papers', s.ask.files.cac]]} />}
        {m && <ul class="tiles five"><li class="box tile"><span>Orders</span><b>{m.orders.toLocaleString('en-NG')}</b>{m.cancelled > 0 && <small>{m.cancelled} cancelled</small>}</li><li class="box tile"><span>They get</span><b>{shortly(m.gets)}</b></li><li class="box tile"><span>Our fee</span><b>{shortly(m.fee)}</b></li><li class="box tile"><span>Rating</span><b>{s.count ? s.rating.toFixed(1) : 'New'}</b>{s.count > 0 && <small>{count(s.count, 'review')}</small>}</li><li class="box tile"><span>Points</span><b>{m.points.toLocaleString('en-NG')}</b>{boss() && <button class="link" onClick={() => setAsk('points')}>Give or take</button>}</li></ul>}
        {m && m.items.length > 0 && <section class="group"><h2>{s.side === 'food' ? 'Their menu' : 'Their items'}</h2><Table name="Items" first="Item" rows={m.items} id={(i) => i.id} main={(i) => ({ pic: <Thumb src={i.photo} size={44} />, title: i.name, sub: <>{i.count > 0 && <Rating {...i} />}{i.count > 0 && i.boost > 0 && ', '}{i.boost > 0 && `${i.boost} points a day`}</>, phone: `${naira(i.price)}, ${i.left} left` })} cols={[{ head: 'Price', num: true, cell: (i) => naira(i.price) }, { head: 'Left', num: true, cell: (i) => i.left }, { head: 'Where it is', cell: (i) => { const [t, w] = itemSays[i.status] || ['calm', i.status]; return <Chip tone={t}>{w}</Chip>; }, end: true }]} /></section>}
      </div>
      <aside class="action">
        {s.badge === 1 && <><h2>They want the badge</h2><ul class="must"><li>The sign shows “{s.shop}”</li><li>The name on the ID is {s.owner}</li><li>You can go on {s.ask!.day}, {lower(s.ask!.time)}</li></ul><button class="btn" disabled={busy} onClick={() => run(() => badge('book', 'Visit booked. We’ve emailed them.'))}>Book the visit</button></>}
        {s.badge === 2 && <><h2>Visit on {s.ask!.day}, {lower(s.ask!.time)}</h2><ul class="must"><li>The shop is where they say it is</li><li>It looks like their photos</li><li>{s.owner} is there with their ID</li></ul><button class="btn" disabled={busy} onClick={() => run(() => badge('verify', `${s.shop} is verified`))}>We went, and it matches</button></>}
        {s.ask && <button class="btn soft" onClick={() => setAsk('back')}>Send it back</button>}
        <Facts rows={[['Where', s.ask?.address || s.area], ['Near', s.ask?.landmark], ['Owner', boss() && m ? <a href={`${HOME}/people/${m.userId}`}>{s.owner}</a> : s.owner], ['Phone', <Call phone={s.phone} />], ['Email', s.email], ['Side', sideName(s.side)], ['Sells', s.kind], ['Open', m && (m.open ? m.hours : `Closed for now. ${m.hours}`)], ['On sale', count(s.live, 'item')], ['Refused', s.refused > 0 && count(s.refused, 'item')], ['Opened', when(s.since)]]} />
        {m && m.about && <p class="about">{m.about}</p>}
        {boss() && m && <a class="btn soft" href={`${HOME}/emails?to=${m.userId}`}>Email {first(s.owner)}</a>}
        {s.badge === 3 && <button class="link red" onClick={() => setAsk('remove')}>Remove the badge</button>}
        {s.leaving ? <p class="how">The owner is deleting their account. It goes once they’ve been paid.</p> : s.blocked ? <button class="btn soft" disabled={busy} onClick={() => run(async () => { await act('shop', { id: s.id, blocked: false }); toast('Shop reopened'); })}>Reopen this shop</button> : <button class="link red" onClick={() => setAsk('pause')}>Pause this shop</button>}
      </aside>
      {ask === 'points' && m && <GivePoints shop={{ id: s.id, shop: s.shop, has: m.points }} onClose={() => setAsk('')} onDone={() => more.again()} />}
      {ask === 'back' && <Why title="Why are you sending it back?" lead="They can keep selling, and ask again." ready={['The photo of your ID isn’t clear.', 'We can’t see your shop’s sign.', 'The shop we visited doesn’t match your photos.', 'Nobody was there when we came.']} button="Send it back" onClose={() => setAsk('')} onSend={(n) => badge('back', 'Sent back', n)} />}
      {ask === 'remove' && <Why title="Remove the badge?" lead="They can keep selling without it." ready={['The shop has moved.', 'Buyers received the wrong items.']} button="Remove it" onClose={() => setAsk('')} onSend={(n) => badge('remove', 'Badge removed', n)} />}
      {ask === 'picture' && <Why title="Take down this picture?" lead="Buyers see our drawing instead. The seller can add another one." ready={['It doesn’t show your shop.', 'It’s someone else’s photo.', 'We can’t see it clearly.']} button="Take it down" onClose={() => setAsk('')} onSend={async (note) => { await act('shop-picture', { id: s.id, note }); toast('Picture taken down'); }} />}
      {ask === 'pause' && <Why title={`Pause ${s.shop}?`} lead="Buyers can’t see it, and the seller can’t use it until you reopen it." ready={['Buyers received items they didn’t order.', 'We couldn’t reach you about an order.']} button="Pause it" onClose={() => setAsk('')} onSend={async (note) => { await act('shop', { id: s.id, blocked: true, note }); toast('Shop paused'); }} />}
    </div></>
  );
}

// ——— Drivers

const driverSays: Record<string, string> = { waiting: 'Check their papers', fix: 'Waiting for them to fix something', approved: 'Approved', declined: 'Declined', paused: 'Paused' };
export function Drivers() {
  const { drivers } = now(), groups: [string, DriverRow[]][] = [['To check', drivers.filter((d) => d.status === 'waiting')], ['Delivering', drivers.filter((d) => d.status === 'approved')], ['Everyone else', drivers.filter((d) => !['waiting', 'approved'].includes(d.status))]];
  return (
    <><Head title="Bikers" /><div class="page board">
      {!drivers.length ? <Empty title="No bikers yet" icon="truck">Share {location.host}/bikers with people who want to deliver. Their applications show up here.</Empty> : groups.filter(([, l]) => l.length).map(([t, l]) => <section class="group" key={t}><h2>{t}</h2><Table name={t} first="Biker" rows={l} id={(d) => d.id} href={(d) => `${HOME}/drivers/${d.id}`} main={(d) => ({ pic: <img class="face" src={small(d.face)} alt="" />, title: d.name, phone: `${d.vehicle}, ${d.done} done` })}
        cols={[{ head: 'Phone', tight: true, cell: (d) => d.phone }, { head: 'Delivers with', cell: (d) => d.vehicle }, { head: 'Works in', cell: (d) => d.area }, { head: 'Deliveries', num: true, cell: (d) => d.done }, { head: 'Now', cell: (d) => <Chip tone={d.status === 'waiting' ? 'look' : d.status !== 'approved' ? 'calm' : d.duty ? 'good' : 'calm'}>{d.status === 'waiting' ? 'Check papers' : d.status === 'approved' ? (d.duty ? 'Working now' : 'Not working') : driverSays[d.status]}</Chip>, end: true }]} /></section>)}
    </div></>
  );
}

export function DriverPage({ id }: { id: string }) {
  const d = now().drivers.find((x) => String(x.id) === id), [ask, setAsk] = useState<'' | 'fix' | 'decline' | 'pause'>(''), [busy, run] = useBusy();
  if (!d) return <><Head title="Biker" back={`${HOME}/drivers`} /><div class="page"><Empty title="We can’t find that biker">They may have been removed.</Empty></div></>;
  // Only managers see the money.
  const owed = [...(now().money?.payouts ?? []).filter((p) => p.driver === d.id), ...(now().money?.drivers ?? []).filter((p) => p.id === d.id)].reduce((n, p) => n + p.sum, 0);
  const send = (what: string, say: string, note = '') => act('driver', { id: d.id, do: what, note }).then(() => toast(say));
  return (
    <><Head title={d.name} back={`${HOME}/drivers`} /><div class="page review">
      <div><Shots files={[['Their face', d.face], ...Object.entries(d.files).map(([k, v]) => [k === 'ID' ? d.idKind : k, v] as [string, string])]} /></div>
      <aside class="action">
        {d.status === 'waiting' ? <><h2>Check that</h2><ul class="must"><li>Their face matches their ID</li><li>The name on the ID is {d.name}</li>{d.plate && <li>The plate says {d.plate}</li>}{d.files.Licence && <li>The licence hasn’t expired</li>}<li>{d.backer} knows them. Call <Call phone={d.backerPhone} /></li></ul>
          <button class="btn" disabled={busy} onClick={() => run(() => send('approve', `${first(d.name)} can start delivering`))}>Approve {first(d.name)}</button><div class="both"><button class="btn soft" onClick={() => setAsk('fix')}>Ask for a fix</button><button class="btn soft redder" onClick={() => setAsk('decline')}>Decline</button></div></>
          : <><h2>{driverSays[d.status]}</h2>{d.note && <p>{d.note}</p>}</>}
        <Facts rows={[['Phone', <Call phone={d.phone} />], ['Email', d.email], ['Delivers with', d.vehicle], ['Plate', d.plate], ['Works in', d.area], ['Speaks for them', <>{d.backer}, <Call phone={d.backerPhone} /></>], ['Deliveries done', d.done > 0 && d.done], ['Paid', often(d.every)], ['Still to pay', owed > 0 && naira(owed)], ['Applied', when(d.sent)]]} />
        {d.status === 'approved' && <button class="link red" onClick={() => setAsk('pause')}>Pause this biker</button>}
        {d.status === 'paused' && <button class="btn soft" disabled={busy} onClick={() => run(() => send('resume', 'They can deliver again'))}>Let them deliver again</button>}
      </aside>
      {ask && <Why key={ask} title={{ fix: 'What needs fixing?', decline: `Decline ${first(d.name)}?`, pause: `Pause ${first(d.name)}?` }[ask]} lead={{ fix: 'They can change it and send it again.', decline: 'They can’t apply again with this account.', pause: 'They won’t see deliveries until you let them back.' }[ask]} ready={{ fix: ['The photo of your ID isn’t clear.', 'We can’t read the plate number.', 'We need a clearer photo of your face.', 'We couldn’t reach the person you named.'], decline: ['We have enough bikers for now.', 'Your papers don’t match your details.'], pause: ['An item didn’t reach its buyer.', 'We couldn’t reach you.'] }[ask]} button={{ fix: 'Send it back', decline: 'Decline', pause: 'Pause them' }[ask]} onClose={() => setAsk('')} onSend={(n) => send(ask, { fix: 'Sent back', decline: 'Declined', pause: 'Paused' }[ask], n)} />}
    </div></>
  );
}
