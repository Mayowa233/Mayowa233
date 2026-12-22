import { Alerts } from '../alerts';
import { useBusy } from '../api';
import { count, itemBy, left, naira, now, setOpen, toPack, total, unread, when } from '../store';
import { Badge, Draw, Ic, ShopFront, Switch, Thumb } from '../ui';

const day = (back: number, how: 'short' | 'long') => new Date(Date.now() - back * 864e5).toLocaleDateString('en-GB', { weekday: how });

/** Seven bars. The amount is written on the best day and on today. */
export function Week({ days }: { days: number[] }) {
  const top = Math.max(...days, 1), best = days.indexOf(top);
  return (
    <ol class="week" aria-label="Sales in the last 7 days">
      {days.map((n, i) => (
        <li key={i} class={i === 6 ? 'now' : ''}>
          <span class={i === 6 || (i === best && best < 5) ? 'amount' : 'sr'}>{naira(n)}</span>
          <i style={{ height: `calc((100% - 54px) * ${Math.max(.02, n / top)})` }} />
          <small>{i === 6 ? 'Today' : day(6 - i, 'short')}</small>
        </li>
      ))}
    </ol>
  );
}

export function Today() {
  const { shop, check, orders, items, chats, days } = now(), [, run] = useBusy();
  const pack = toPack(), waiting = chats.filter((c) => c.unread), fix = items.filter((i) => i.status === 'fix');
  const out = items.filter((i) => i.status === 'live' && left(i) === 0);
  const ready = orders.filter((o) => !o.cancelled && o.stage === 2 && o.way === 'pickup');
  const riders = orders.filter((o) => !o.cancelled && (o.stage === 1 || (o.stage === 2 && o.way === 'delivery')));
  const checking = items.filter((i) => i.status === 'checking').length;
  const todo = pack.length + waiting.length + fix.length + out.length + ready.length;
  const title = pack.length ? `${count(pack.length, 'order')} to pack` : todo ? 'A few things to do' : items.length ? 'You’re all caught up' : 'Your shop is open';

  return (
    <>
      <section class={`facade ${shop.open ? '' : 'closed'}`}>
        <ShopFront name={shop.name} kind={shop.kind} open={shop.open} badge={check.stage === 3} />
        {riders.length > 0 && <Draw what="rider" />}
        <div class="says">
          <h1>{title}</h1>
          <Switch on={shop.open} label={shop.open ? 'Open for orders' : 'Closed'} onChange={(v) => run(() => setOpen(v))}>{shop.open ? 'Buyers can order now' : 'Buyers can look, but not order'}</Switch>
        </div>
        <div class="road" aria-hidden="true" />
      </section>

      <div class="page two">
        <div>
          {!items.length ? <Start /> : todo > 0 && (
            <section><h2 class="sr">To do</h2>
              <ul class="rows">
                {pack.map((o) => <li key={o.id}><a class="row" href={`/orders/${o.id}`}><Thumb src={o.lines[0].photo} tone="lilac" /><span class="timed"><b>Pack {o.buyer}’s order</b><small>{o.lines.map((l) => l.name).join(', ')}</small><em>{when(o.at)}</em></span><Ic name="right" size={20} /></a></li>)}
                {ready.map((o) => <li key={o.id}><a class="row" href={`/orders/${o.id}`}><Thumb src={o.lines[0].photo} tone="sky" /><span><b>{o.buyer} is coming to collect</b><small>{o.paid ? 'Already paid' : `Take ${naira(total(o))} when they come`}</small></span><Ic name="right" size={20} /></a></li>)}
                {waiting.map((c) => <li key={c.id}><a class="row" href={`/messages/${c.id}`}><Thumb src={itemBy(c.item)?.photos[0] ?? orders.find((o) => o.id === c.order)?.lines[0].photo} tone="sage" /><span><b>Answer {c.buyer}</b><small>{c.messages.at(-1)?.text}</small></span><Ic name="right" size={20} /></a></li>)}
                {fix.map((i) => <li key={i.id}><a class="row" href={`/items/${i.id}`}><Thumb src={i.photos[0]} tone="sand" shut /><span><b>Fix {i.name}</b><small>{i.note}</small></span><Ic name="right" size={20} /></a></li>)}
                {out.map((i) => <li key={i.id}><a class="row" href={`/items/${i.id}`}><Thumb src={i.photos[0]} tone="blush" /><span><b>{i.name} is sold out</b><small>Add more, or hide it until you have it again</small></span><Ic name="right" size={20} /></a></li>)}
              </ul>
            </section>
          )}
          {items.length > 0 && !todo && <p class="lead">No orders to pack and nobody waiting for an answer. {checking > 0 && `We’re checking ${count(checking, 'item')} you added.`}</p>}
          {todo > 0 && checking > 0 && <p class="aside"><Ic name="clock" size={20} />We’re checking {count(checking, 'item')} you added. You don’t need to do anything.</p>}
        </div>
        <aside>
          {items.length > 0 && <Alerts title="Hear about orders straight away" url="/today" quiet>Your phone tells you when someone orders, even when this page is closed.</Alerts>}
          {items.length > 0 && <section class="sold"><div><h2>{naira(days.reduce((a, b) => a + b, 0))}</h2><p>sold in the last 7 days</p></div><Week days={days} /><a href="/sales">See your sales</a></section>}
          {check.stage < 3 && items.length > 0 && <section class="ask"><Badge size={40} /><div><h2>{check.stage ? 'Your badge is on its way' : 'Show buyers you’re real'}</h2><p>{check.stage ? (check.stage === 1 ? 'We’re reading the details you sent.' : `We’re visiting on ${check.day}, ${check.time.toLowerCase()}.`) : 'Ask for a verified badge. We’ll visit your shop to check it.'}</p><a href="/verify">{check.stage ? 'See where it is' : 'Get verified'}</a></div></section>}
        </aside>
      </div>
      {unread() > 0 && <span class="sr" role="status">{count(unread(), 'new message')}</span>}
    </>
  );
}

/** A shop with nothing in it yet. */
const Start = () => (
  <section class="start">
    <h2>Now put something on the shelf</h2>
    <p>Add your first item with photos and a short video. We’ll check it, and then buyers can order it in the app.</p>
    <a class="btn" href="/items/new">Add your first item</a>
    <ul class="rows">
      <li><a class="row" href="/shop"><span class="blob"><Ic name="shop" /></span><span><b>Tell buyers about your shop</b><small>Opening hours, and what you’re good at</small></span><Ic name="right" size={20} /></a></li>
      <li><a class="row" href="/settings"><span class="blob"><Ic name="bank" /></span><span><b>Say where to send your money</b><small>Add the bank account for your sales</small></span><Ic name="right" size={20} /></a></li>
      <li><a class="row" href="/verify"><span class="blob"><Ic name="shield" /></span><span><b>Get verified</b><small>Only if you want the badge. You can sell without it.</small></span><Ic name="right" size={20} /></a></li>
    </ul>
  </section>
);
