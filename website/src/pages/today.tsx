import { Alerts } from '../alerts';
import { useBusy } from '../api';
import { openSays } from '../hours';
import { PictureButton } from '../picture';
import { count, first, isFood, itemBy, left, naira, lower, now, dayOf, setOpen, thing, things, toStart, unread, until } from '../store';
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

interface Job { key: string; href: string; title: string; sub: string; button: string; photo?: string; tone: string }
/** Everything waiting for the seller, most urgent first. */
function jobs(): Job[] {
  const { orders, items, chats } = now(), what = (o: { lines: { name: string }[] }) => o.lines.map((l) => l.name).join(', '), open = orders.filter((o) => !o.cancelled);
  return [
    ...toStart().filter((o) => !o.waitDay || o.accepted).map((o) => ({ key: o.id, href: `/orders/${o.id}`, title: o.video && !isFood() ? `Accept ${o.buyer}’s order` : o.accepted ? (isFood() ? `Cook ${o.buyer}’s order` : `Record ${o.buyer}’s order`) : `New order from ${o.buyer}`, sub: `${what(o)}. ${o.accepted ? (isFood() ? 'Tell them when it’s ready.' : `Record it before ${until(o.filmBy)}.`) : `Answer before ${until(o.answerBy)}.`}`, button: o.accepted ? 'See the order' : 'Answer it', photo: o.lines[0].photo, tone: 'peach' })),
    ...(isFood() ? open.filter((o) => o.stage === 1).map((o) => ({ key: o.id, href: `/orders/${o.id}`, title: `Cook ${o.buyer}’s order`, sub: `${what(o)}. ${o.self ? `Then take it to ${o.place}.` : o.driver ? `${first(o.driver.name)} is coming for it.` : 'We’re finding a biker.'}`, button: 'See the order', photo: o.lines[0].photo, tone: 'peach' })) : []),
    ...open.filter((o) => o.self && (o.stage === 2 || (o.stage === 1 && !isFood()))).map((o) => ({ key: o.id, href: `/orders/${o.id}`, title: `Take ${what(o)} to ${o.buyer}`, sub: o.place, button: 'See the order', photo: o.lines[0].photo, tone: 'peach' })),
    ...open.filter((o) => o.back && o.stage === 2).map((o) => ({ key: o.id, href: `/orders/${o.id}`, title: `${o.buyer}’s order is coming back`, sub: 'Tell us when you have it', button: 'See the order', photo: o.lines[0].photo, tone: 'blush' })),
    ...open.filter((o) => o.stage === 2 && o.way === 'pickup').map((o) => ({ key: o.id, href: `/orders/${o.id}`, title: `${o.buyer} is coming to collect`, sub: what(o), button: 'Hand it over', photo: o.lines[0].photo, tone: 'sky' })),
    ...open.filter((o) => o.stage === 2 && o.way === 'seller').map((o) => ({ key: o.id, href: `/orders/${o.id}`, title: `Get ${what(o)} to ${o.buyer}`, sub: 'Agree on delivery in your chat', button: 'See the order', photo: o.lines[0].photo, tone: 'sky' })),
    ...toStart().filter((o) => o.waitDay && !o.accepted).map((o) => ({ key: o.id, href: `/orders/${o.id}`, title: `${o.buyer} is waiting for ${what(o)}`, sub: `You said you’ll have it ${dayOf(o.waitDay)}`, button: 'See the order', photo: o.lines[0].photo, tone: 'sand' })),
    ...chats.filter((c) => c.unread).map((c) => ({ key: `c${c.id}`, href: `/messages/${c.id}`, title: `Answer ${c.buyer}`, sub: c.messages.at(-1)?.text ?? '', button: 'Read the message', photo: itemBy(c.item)?.pic ?? orders.find((o) => o.id === c.order)?.lines[0].photo, tone: 'sage' })),
    ...items.filter((i) => i.status === 'fix').map((i) => ({ key: `i${i.id}`, href: `/items/${i.id}`, title: `Fix ${i.name}`, sub: i.note ?? '', button: 'Fix it', photo: i.pic, tone: 'sand' })),
    ...items.filter((i) => i.status === 'live' && left(i) === 0).map((i) => ({ key: `i${i.id}`, href: `/items/${i.id}`, title: `${i.name} is sold out`, sub: isFood() ? 'Cook more, or hide it until you do' : 'Add more, or hide it until you have it again', button: 'Change the stock', photo: i.pic, tone: 'blush' })),
  ];
}

export function Today() {
  const { shop, check, orders, items, days } = now(), [, run] = useBusy(), [next, ...rest] = jobs();
  const riders = orders.filter((o) => !o.cancelled && o.way === 'delivery' && !o.self && (o.stage === 1 || o.stage === 2));
  const checking = items.filter((i) => i.status === 'checking').length;
  const review = checking > 0 && `${count(checking, thing(), things())} in review. We’ll tell you when buyers can see ${checking === 1 ? 'it' : 'them'}.`;

  return (
    <>
      <section class="facade">
        <div class="view"><ShopFront name={shop.name} side={shop.side} photo={shop.photo} open={shop.now.open} badge={check.stage === 3}>{riders.length > 0 && !shop.photo && <Draw what="rider" />}<PictureButton class="over" /></ShopFront></div>
        <div class="says">
          <p class="whose">{shop.name}{check.stage === 3 && <Badge size={20} />}</p>
          <h1>{next?.title ?? (items.length ? 'Nothing to do right now' : `Add your first ${thing()}`)}</h1>
          <p>{next?.sub ?? (items.length ? review || 'New orders show up here.' : isFood() ? 'Let’s get your kitchen ready.' : 'Let’s get your shop ready.')}</p>
          <a class="btn go" href={next?.href ?? '/items/new'}>{next?.button ?? (isFood() ? 'Add dishes' : 'Add an item')}</a>
        </div>
      </section>

      <div class="page two">
        <div>
          {rest.length > 0 && <section><h2>After that</h2><ul class="rows">{rest.map((j) => <li key={j.key}><a class="row" href={j.href}><Thumb src={j.photo} tone={j.tone} /><span><b>{j.title}</b><small>{j.sub}</small></span><Ic name="right" size={20} /></a></li>)}</ul></section>}
          {next && review && <p class="aside"><Ic name="clock" size={20} />{review}</p>}
          {!items.length && <Later />}
          <Switch on={shop.open} label="Take orders" onChange={(v) => run(() => setOpen(v))}>{openSays(shop)}</Switch>
          {!shop.hours.set && <a class="row boxed" href="/shop"><span class="blob"><Ic name="clock" /></span><span><b>Choose your working days and hours</b><small>Now {shop.hours.days.replace(/^Every/, 'every')}, {shop.hours.opens} to {shop.hours.closes}</small></span><Ic name="right" size={20} /></a>}
        </div>
        <aside>
          {items.length > 0 && <Alerts title="Get order alerts" url="/today" quiet>Know as soon as someone buys from you.</Alerts>}
          {days.some(Boolean) && <section class="sold"><div><h2>{naira(days.reduce((a, b) => a + b, 0))}</h2><p>sold in the last 7 days</p></div><Week days={days} /><a href="/sales">See your sales</a></section>}
          {check.stage < 3 && items.length > 0 && <section class="ask"><Badge size={40} /><div><h2>{check.stage ? 'Your badge is on its way' : 'Show buyers you’re real'}</h2><p>{check.stage ? (check.stage === 1 ? 'We’re reading the details you sent.' : `We’re visiting on ${check.day}, ${lower(check.time)}.`) : 'Ask for a verified badge. We’ll visit you to check it.'}</p><a href="/verify">{check.stage ? 'See where it is' : 'Get verified'}</a></div></section>}
        </aside>
      </div>
      {unread() > 0 && <span class="sr" role="status">{count(unread(), 'new message')}</span>}
    </>
  );
}

/** What a new seller can do once their first item is in. */
const Later = () => (
  <section class="start">
    <h2>When you have time</h2>
    <ul class="rows">
      <li><a class="row" href="/settings"><span class="blob"><Ic name="bank" /></span><span><b>Add your bank account</b><small>We send your sales money there</small></span><Ic name="right" size={20} /></a></li>
      <li><a class="row" href="/shop"><span class="blob"><Ic name="shop" /></span><span><b>Tell buyers about your {isFood() ? 'kitchen' : 'shop'}</b><small>What you sell, and why people come back</small></span><Ic name="right" size={20} /></a></li>
      <li><a class="row" href="/verify"><span class="blob"><Ic name="shield" /></span><span><b>Get verified</b><small>Show buyers you’re real</small></span><Ic name="right" size={20} /></a></li>
    </ul>
  </section>
);
