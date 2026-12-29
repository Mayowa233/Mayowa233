/** The first page: what was sold, what we keep, and what is waiting. */
import { useRef, useState } from 'preact/hooks';
import type { IconName } from '../icons';
import { Head, Ic, Thumb } from '../ui';
import { count } from '../words';
import { Columns, type Bar } from './chart';
import { doubt } from './orders';
import { cash, Filter, HOME, Loading, now, shortly, useLoad } from './parts';
import { Rating } from './points';

interface Sums { orders: number; going: number; done: number; cancelled: number; paid: number; back: number; sellers: number; drivers: number; trips: number; fee: number; delivery: number; kept: number; sales: number; market: number; food: number; people: number; shops: number }
interface Answer { sums: { days: number; from: number; by: 'day' | 'week' | 'month'; bars: { at: number; sales: number; market: number; food: number; orders: number; kept: number }[]; now: Sums; before: Sums | null; topShops: { id: number; name: string; sum: number; count: number }[]; topItems: { id: number; name: string; photo: string; shop: string; sum: number; count: number }[]; all: { people: number; shops: number; kitchens: number; drivers: number; items: number; boosted: number; count: number; rating: number } } }

const periods: [string, string][] = [['1', 'Today'], ['7', '7 days'], ['30', '30 days'], ['90', '90 days'], ['365', '12 months'], ['0', 'All time']];
const before: Record<string, string> = { 1: 'yesterday by this time', 7: 'the 7 days before', 30: 'the 30 days before', 90: 'the 90 days before', 365: 'the 12 months before' };
const PERIOD = 'malete-admin-days';
const kept = () => { try { return localStorage.getItem(PERIOD) || '30'; } catch { return '30'; } };

/** How a number moved, in words, with an arrow. */
function Moved({ is, was, than, good = true }: { is: number; was?: number; than: string; good?: boolean }) {
  if (was === undefined) return null;
  if (is === was) return <small class="moved">The same as {than}</small>;
  const up = is > was, part = was > 0 ? Math.round((Math.abs(is - was) / was) * 100) : 0;
  return <small class={`moved ${up === good ? 'good' : 'bad'}`}><Ic name={up ? 'up' : 'down'} size={16} /><span>{was <= 0 ? `Up from ${was === 0 ? 'none' : 'less than nothing'}` : `${part > 999 ? 'Over 10 times' : `${part}%`} ${up ? 'more' : 'less'}`}<span class="sr"> {was > 0 ? 'than' : 'in'} {than}</span></span></small>;
}
/** In full until it gets too long for the box. */
const big = (n: number) => (Math.abs(n) < 1e6 ? cash(n) : shortly(n));
const Tile = ({ label, value, is, was, than, good, children }: { label: string; value: string; is?: number; was?: number; than?: string; good?: boolean; children?: preact.ComponentChildren }) => <li class="box tile"><span>{label}</span><b>{value}</b>{is !== undefined && than ? <Moved is={is} was={was} than={than} good={good} /> : null}{children}</li>;

/** Everything someone on the team has to do something about. */
export function waiting(): [string, string, IconName, number][] {
  const { items, shops, drivers, orders, money } = now(), send = money ? money.pay.length + money.refund.length + money.drivers.length + money.cashouts.length : 0;
  return ([
    [`${HOME}/money`, 'transfers to confirm', 'bank', money ? money.pays.filter((p) => p.status === 'said').length : 0],
    [`${HOME}/orders?show=look`, 'orders to look at', 'bag', orders.filter((o) => (o.problem || o.report || doubt(o)) && !o.cancelled).length],
    [`${HOME}/money`, 'payments to send', 'bank', send],
    [`${HOME}/items`, 'items to check', 'tag', items.length],
    [`${HOME}/shops?show=badge`, 'badge requests', 'shield', shops.filter((s) => s.ask).length],
    [`${HOME}/drivers`, 'bikers to check', 'truck', drivers.filter((d) => d.status === 'waiting').length],
  ] as [string, string, IconName, number][]).filter(([, , , n]) => n > 0);
}
const one: Record<string, string> = { 'orders to look at': 'order to look at', 'transfers to confirm': 'transfer to confirm', 'payments to send': 'payment to send', 'items to check': 'item to check', 'badge requests': 'badge request', 'bikers to check': 'biker to check' };

const day = (at: number, o: Intl.DateTimeFormatOptions) => new Date(at).toLocaleDateString('en-GB', o);
function named(at: number, next: number | undefined, by: string): [string, string] {
  if (by === 'month') return [day(at, { month: 'short' }), day(at, { month: 'long', year: 'numeric' })];
  const short = day(at, { day: 'numeric', month: 'short' });
  if (by === 'week') return [short, `${short} to ${next ? day(next - 432e5, { day: 'numeric', month: 'short' }) : 'today'}`];
  return [short, new Date(at).toDateString() === new Date().toDateString() ? 'Today' : day(at, { weekday: 'long', day: 'numeric', month: 'long' })];
}

type Show = 'sales' | 'kept' | 'orders';
export function Overview() {
  const [days, setDays] = useState(kept), [show, setShow] = useState<Show>('sales'), { value, bad, waiting: asking, again } = useLoad<Answer>(`sums?days=${days}`, 60000), last = useRef<Answer | null>(null);
  if (value) last.current = value;
  const s = last.current?.sums, todo = waiting();
  const pick = (d: string) => { setDays(d); try { localStorage.setItem(PERIOD, d); } catch { /* Private browsing. */ } };
  return (
    <><Head title="Overview">{s && <a class="btn soft small" href={`/api/team/orders.csv?days=${days}`} download target="_blank"><Ic name="down" size={20} /><span>Download<span class="wideword"> the orders</span></span></a>}</Head>
      <div class="page board">
        {!now().early.open && <a class="box before" href={`${HOME}/early`}><span class="blob"><Ic name="send" /></span><span><b>{count(now().early.people, 'person', 'people')}</b> waiting for launch</span><Ic name="right" size={20} /></a>}
        <Filter label="Which days" options={periods} value={days} onPick={pick} />
        {!s ? <Loading bad={bad} again={again} /> : <Sheets s={s} dim={asking && !value} show={show} onShow={setShow} todo={todo} />}
      </div></>
  );
}

function Sheets({ s, dim, show, onShow, todo }: { s: Answer['sums']; dim: boolean; show: Show; onShow: (s: Show) => void; todo: ReturnType<typeof waiting> }) {
  const n = s.now, b = s.before, than = before[s.days], { shares, pay, fee, delivery, foodDelivery } = now(), sold = n.orders - n.cancelled, soldBefore = b ? b.orders - b.cancelled : undefined;
  const mean = (t: Sums | null) => (t ? (t.orders - t.cancelled ? Math.round(t.sales / (t.orders - t.cancelled)) : 0) : undefined);
  const bars: Bar[] = s.bars.map((x, i) => { const [short, long] = named(x.at, s.bars[i + 1]?.at, s.by); return { short, long, values: show === 'sales' ? [x.market, x.food] : [x[show]], also: show === 'sales' ? [['Orders', String(x.orders)], ['We keep', cash(x.kept)]] : [['Sales', cash(x.sales)]] }; });
  const shared = shares.reduce((a, x) => a + x.part, 0), part = (p: number) => Math.round((n.kept * p) / 100), what = { sales: 'Sales', kept: 'What we keep', orders: 'Orders' }[show], by = { day: 'each day', week: 'each week', month: 'each month' }[s.by];
  return (
    <div class={dim ? 'dim' : ''}>
      <div class="lead-row">
        <section class="box main-card">
          <header class="hero-sum"><div><h2>Sales</h2><p class="big-sum">{cash(n.sales)}</p>{b && <p class="compare"><Moved is={n.sales} was={b.sales} than={than} />{n.sales !== b.sales && <span> {b.sales > 0 ? 'than' : 'in'} {than}</span>}</p>}</div>
            {s.bars.length > 1 && <Filter label="What the chart shows" options={[['sales', 'Sales'], ['kept', 'We keep'], ['orders', 'Orders']]} value={show} onPick={onShow} />}</header>
          {show === 'sales' && <p class="legend"><span><i class="key s0" />Marketplace <b>{cash(n.market)}</b></span><span><i class="key s1" />Food <b>{cash(n.food)}</b></span></p>}
          {s.bars.length > 1 && <><Columns key={show} title={`${what}, ${by}`} bars={bars} names={show === 'sales' ? ['Marketplace', 'Food'] : [what]} money={show !== 'orders'} />
            <details class="astable"><summary>See it as a table</summary><div class="tablebox"><table class="table sums"><thead><tr><th scope="col">{{ day: 'Day', week: 'Week', month: 'Month' }[s.by]}</th><th scope="col" class="num">Orders</th><th scope="col" class="num">Marketplace</th><th scope="col" class="num">Food</th><th scope="col" class="num">We keep</th></tr></thead><tbody>{s.bars.map((x, i) => <tr key={x.at}><th scope="row">{bars[i].long}</th><td class="num">{x.orders}</td><td class="num">{cash(x.market)}</td><td class="num">{cash(x.food)}</td><td class="num">{cash(x.kept)}</td></tr>).reverse()}</tbody></table></div></details></>}
        </section>
        <section class="box todo"><h2>Waiting for you</h2>
          {todo.length ? <ul>{todo.map(([href, t, icon, k]) => <li key={t}><a href={href}><span class="blob"><Ic name={icon} /></span><span><b>{k}</b> {k === 1 ? one[t] : t}</span><Ic name="right" size={20} /></a></li>)}</ul> : <p class="calm"><Ic name="chk" size={20} />Nothing right now. New items, shops and problems show up here.</p>}
          <dl class="ever"><div><dt>People signed up</dt><dd>{s.all.people.toLocaleString('en-NG')}</dd></div><div><dt>Shops</dt><dd>{(s.all.shops - s.all.kitchens).toLocaleString('en-NG')}</dd></div><div><dt>Kitchens</dt><dd>{s.all.kitchens.toLocaleString('en-NG')}</dd></div><div><dt>Things on sale</dt><dd>{s.all.items.toLocaleString('en-NG')}</dd></div><div><dt>Bikers</dt><dd>{s.all.drivers.toLocaleString('en-NG')}</dd></div><div><dt><a href={`${HOME}/points`}>Boosted now</a></dt><dd>{s.all.boosted.toLocaleString('en-NG')}</dd></div><div><dt><a href={`${HOME}/reviews`}>Reviews</a></dt><dd>{s.all.count ? <Rating {...s.all} /> : 0}</dd></div></dl>
        </section>
      </div>
      <ul class="tiles">
        <Tile label="We keep" value={big(n.kept)} is={n.kept} was={b?.kept} than={than} />
        <Tile label="Orders" value={sold.toLocaleString('en-NG')} is={sold} was={soldBefore} than={than} />
        <Tile label="Average order" value={big(mean(n)!)} is={mean(n)} was={mean(b)} than={than} />
        <Tile label="Cancelled" value={n.cancelled.toLocaleString('en-NG')} is={n.cancelled} was={b?.cancelled} than={than} good={false} />
        <Tile label="New people" value={n.people.toLocaleString('en-NG')} is={n.people} was={b?.people} than={than} />
        <Tile label="New shops" value={n.shops.toLocaleString('en-NG')} is={n.shops} was={b?.shops} than={than} />
      </ul>
      <div class="halves">
        <div class="pile"><section class="box"><h2>Where the money goes</h2>
          <table class="ledger"><tbody>
            <tr><th scope="row">Buyers paid<small>For {count(n.orders, 'order')}, with delivery</small></th><td>{cash(n.paid)}</td></tr>
            <tr><th scope="row">Back to buyers<small>Cancelled orders, and delivery we didn’t do</small></th><td>{cash(-n.back)}</td></tr>
            <tr><th scope="row">To sellers<small>The prices they set</small></th><td>{cash(-n.sellers)}</td></tr>
            <tr><th scope="row">To bikers<small>For each trip they made</small></th><td>{cash(-n.drivers)}</td></tr>
            {n.trips > 0 && <tr><th scope="row">Trips that sellers pay for<small>When something came back because of them</small></th><td>{cash(n.trips)}</td></tr>}
          </tbody><tfoot><tr><th scope="row">We keep</th><td>{cash(n.kept)}</td></tr></tfoot></table>
          <p class="how">That’s our {fee}% fee, {cash(n.fee)}, and {cash(n.delivery)} for deliveries, less what bikers get.{n.going > 0 && ` ${count(n.going, 'order')} still on the way ${n.going === 1 ? 'is' : 'are'} counted, and ${n.going === 1 ? 'comes' : 'come'} off if cancelled.`}</p>
          {!pay && <div class="fix"><Ic name="ask" /><div><b>Bikers’ pay isn’t set</b><p>So nothing is taken off for them, and what we keep looks bigger than it is. Buyers pay {cash(delivery)} for a delivery, and {cash(foodDelivery)} for food.</p><a href={`${HOME}/settings`}>Set what bikers earn</a></div></div>}
        </section>
        <section class="box"><h2>Shops that sold most</h2><Best list={s.topShops.map((x) => ({ key: x.id, href: `${HOME}/shops/${x.id}`, name: x.name, sum: x.sum, note: count(x.count, 'order') }))} /></section></div>
        <div class="pile"><section class="box"><h2>Who gets what we keep</h2>
          {!shares.length ? <><p class="how">Add everyone who shares the profit and how much of it they get. We’ll work out each person’s amount for any days you choose.</p><a class="btn soft small" href={`${HOME}/settings`}>Set it up</a></>
            : <><table class="ledger"><tbody>{shares.map((x, i) => <tr key={i}><th scope="row">{x.name}<small>{x.part}%</small></th><td>{n.kept > 0 ? cash(part(x.part)) : '₦0'}</td></tr>)}{shared < 100 && <tr><th scope="row">Not shared<small>{+(100 - shared).toFixed(2)}%</small></th><td>{n.kept > 0 ? cash(n.kept - shares.reduce((a, x) => a + part(x.part), 0)) : '₦0'}</td></tr>}</tbody></table>
              <p class="how">{n.kept > 0 ? 'Before your other costs.' : 'There’s nothing to share for these days.'} <a href={`${HOME}/settings`}>Change it</a></p></>}
        </section>
        <section class="box"><h2>What sold most</h2><Best list={s.topItems.map((x) => ({ key: x.id, photo: x.photo, name: x.name, sum: x.sum, note: `${x.count} sold, ${x.shop}` }))} /></section></div>
      </div>
    </div>
  );
}
function Best({ list }: { list: { key: number; name: string; note: string; sum: number; photo?: string; href?: string }[] }) {
  if (!list.length) return <p class="how">Nothing was sold in these days.</p>;
  return <ol class="most">{list.map((x) => <li key={x.key}>{x.photo !== undefined && <Thumb src={x.photo} size={44} />}<div><p>{x.href ? <a href={x.href}>{x.name}</a> : <b>{x.name}</b>}<strong>{cash(x.sum)}</strong></p><i class="meter" style={{ width: `${Math.max(2, (x.sum / list[0].sum) * 100)}%` }} /><small>{x.note}</small></div></li>)}</ol>;
}
