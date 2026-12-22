import { useState } from 'preact/hooks';
import { go } from '../router';
import { sendPhoto, useBusy } from '../api';
import { cancelOrder, chatFor, count, first, handOver, isOpen, lower, naira, now, orderSays, packOrder, small, stages, toast, total, when, type Order } from '../store';
import { Draw, Empty, Field, Head, Ic, Sheet, Thumb } from '../ui';

const tone = (o: Order) => (o.cancelled ? 'field' : o.stage === 3 ? 'sage' : o.stage === 0 ? 'sand' : o.way === 'pickup' ? 'sky' : 'lilac');

export function Orders() {
  const [tab, setTab] = useState<'open' | 'done'>('open');
  const open = now().orders.filter(isOpen).sort((a, b) => a.stage - b.stage || a.at - b.at), done = now().orders.filter((o) => !isOpen(o));
  const list = tab === 'open' ? open : done;
  return (
    <>
      <Head title="Orders" />
      <div class="page">
        <div class="tabs" role="tablist" aria-label="Orders">
          <button role="tab" aria-selected={tab === 'open'} onClick={() => setTab('open')}>To do{open.length > 0 && ` (${open.length})`}</button>
          <button role="tab" aria-selected={tab === 'done'} onClick={() => setTab('done')}>Finished</button>
        </div>
        {!list.length ? <Empty title={tab === 'open' ? 'No orders right now' : 'Nothing finished yet'} action={tab === 'open' && !now().items.length ? <a class="btn" href="/items/new">Add an item</a> : undefined}>{tab === 'open' ? 'When a buyer orders something, it shows up here and we email you.' : 'Orders move here once the buyer has them.'}</Empty> : (
          <ul class="orders">
            {list.map((o) => (
              <li key={o.id}><a href={`/orders/${o.id}`}>
                <span class="stack">{o.lines.slice(0, 2).map((l, i) => <Thumb key={i} src={l.photo} size={76} tone={tone(o)} />)}</span>
                <span class="what"><b>{o.buyer}</b><span>{o.lines.map((l) => `${l.qty > 1 ? `${l.qty} × ` : ''}${l.name}${l.option ? `, ${lower(l.option)}` : ''}`).join('; ')}</span><small>{o.id}, {lower(when(o.at))}</small></span>
                <span class="state"><strong class={o.stage === 0 && !o.cancelled ? 'now' : ''}>{orderSays(o)}</strong>{o.test && <small>Test order</small>}</span>
                <span class="price">{naira(total(o))}</span>
              </a></li>
            ))}
          </ul>
        )}
      </div>
    </>
  );
}

export function OrderPage({ id }: { id: string }) {
  const o = now().orders.find((x) => x.id === id);
  const [stopping, setStopping] = useState(false), [code, setCode] = useState(''), [wrong, setWrong] = useState(''), [photo, setPhoto] = useState('');
  const [busy, run] = useBusy((b) => setWrong(b.code ?? b.photo ?? '')), [adding, add] = useBusy();
  if (!o) return <><Head title="Order" back="/orders" /><div class="page"><Empty title="We can’t find that order" action={<a class="btn" href="/orders">See all orders</a>}>It may belong to another shop.</Empty></div></>;
  const names = stages(o), rider = o.way === 'delivery', pickup = !rider, who = o.driver && first(o.driver.name);
  const packed = () => run(async () => { await packOrder(o.id, photo); toast(rider ? 'Marked as packed. We’re telling drivers now.' : `Marked as packed. We’ll tell ${o.buyer}.`); });
  const hand = (e: Event) => { e.preventDefault(); run(async () => { await handOver(o.id, code); setCode(''); toast(rider ? `${who} has the bag` : 'Collected. This order is done.'); }); };
  const codeBox = (whose: string, hint: string) => (
    <Field label={`${whose}’s 4-digit code`} error={wrong} hint={hint}>{(p) => <input class="input codebox" inputMode="numeric" maxLength={4} autocomplete="off" value={code} onInput={(e) => { setCode(e.currentTarget.value); setWrong(''); }} {...p} />}</Field>
  );
  const title = o.cancelled ? 'This order was cancelled' : ['Pack this order', who ? `${who} is coming to collect it` : 'Packed. We’re finding a driver.', rider ? `${who ?? 'The driver'} has it` : `Waiting for ${o.buyer}`, rider ? `${o.buyer} has it` : `${o.buyer} collected it`][o.stage];
  return (
    <>
      <Head title={o.id} back="/orders"><button class="btn soft small" disabled={busy} onClick={() => run(async () => go(`/messages/${await chatFor(o)}`))}><Ic name="msg" size={20} />Message<span class="wideword"> {o.buyer}</span></button></Head>
      <div class={`scene ${tone(o)}`} aria-hidden="true">
        <div class="mini ink">{o.stage === 0 && !o.cancelled && <img src={small(o.lines[0].photo)} alt="" />}{(o.stage === 1 || (o.stage === 2 && pickup)) && !o.cancelled && <Draw what="bag" />}</div>
        {((o.stage === 1 && who) || (o.stage === 2 && rider)) && !o.cancelled && <Draw what="rider" />}
        <div class="mini violet">{o.stage === 3 ? <img src={small(o.lines[0].photo)} alt="" /> : <i>{first(o.buyer)}</i>}</div>
        <div class="road" />
      </div>
      <div class="page two">
        <div>
          <h2 class="big">{title}</h2>
          {o.cancelled ? <p class="lead">{o.cancelled} {o.paid && 'Their money goes back to them.'}</p> : (
            <ol class="stages" aria-label="Progress">{names.map((n, i) => <li key={n} class={i <= o.stage ? 'on' : ''} aria-current={i === o.stage ? 'step' : undefined}>{n}</li>)}</ol>
          )}
          {o.test && <p class="aside"><Ic name="ask" size={20} />This is a test order from the Malete team. Nobody is waiting for it, and it doesn’t change your sales or stock.</p>}
          {o.note && isOpen(o) && <p class="aside"><Ic name="msg" size={20} />“{o.note}”</p>}
          <h3>{o.stage === 0 && !o.cancelled ? 'What to put in' : 'What they ordered'}</h3>
          <ul class="lines">{o.lines.map((l, i) => <li key={i}><Thumb src={l.photo} size={76} tone={tone(o)} /><span><b>{l.name}</b><small>{l.option}</small></span><span class="qty">{l.qty > 1 && <b>{l.qty} of them</b>}{naira(l.price * l.qty)}</span></li>)}</ul>
          {o.stage < 2 && !o.cancelled && <button class="link red" onClick={() => setStopping(true)}>I can’t fill this order</button>}
        </div>
        <aside class="action">
          {isOpen(o) && o.stage === 0 && (
            <>
              <h3>Show what goes in the bag</h3>
              <p>Lay everything out and take one photo before you close it. {rider ? 'The driver checks the bag against it, and' : 'We keep it, and'} it protects you if a buyer says they got something else.</p>
              <label class={`packshot${wrong ? ' wrong' : ''}`}><input type="file" accept="image/*" capture="environment" disabled={adding} onChange={(e) => { const box = e.currentTarget, f = box.files?.[0]; if (f) add(async () => { setPhoto(await sendPhoto(f)); setWrong(''); }).then(() => { box.value = ''; }); }} />
                {photo ? <><img src={small(photo)} alt="What’s going in the bag" /><u>Take it again</u></> : <><Ic name="cam" size={30} />{adding ? 'Adding…' : 'Take the photo'}</>}</label>
              {wrong && <p class="error" role="alert">{wrong}</p>}
              <button class="btn" disabled={busy || adding || !photo} onClick={packed}>{rider ? 'It’s packed' : 'It’s packed and ready'}</button>
            </>
          )}
          {isOpen(o) && o.driver && (
            <div class="who">{o.driver.face && <img src={small(o.driver.face)} alt={o.driver.name} />}<div><b>{o.driver.name}</b><span>{o.driver.vehicle}{o.driver.plate && `, ${o.driver.plate}`}</span><a href={`tel:${o.driver.phone.replace(/ /g, '')}`}><Ic name="call" size={18} />{o.driver.phone}</a></div></div>
          )}
          {isOpen(o) && o.stage === 1 && !o.driver && <p>We’ve told the drivers who are working now. We’ll let you know who is coming.</p>}
          {isOpen(o) && o.stage === 1 && o.driver && <form onSubmit={hand} noValidate>{codeBox(who!, 'Ask for it before you hand over the bag. It proves they’re the right driver.')}<button class="btn" disabled={busy}>Hand over the bag</button></form>}
          {isOpen(o) && o.stage === 2 && pickup && (
            <form onSubmit={hand} noValidate>
              {!o.paid && <p class="take">Take <b>{naira(total(o))}</b> before you hand it over.</p>}
              {codeBox(o.buyer, 'They’ll find it on the order in their app.')}
              <button class="btn" disabled={busy}>Hand it over</button>
            </form>
          )}
          {isOpen(o) && o.stage === 2 && rider && <p>{o.buyer} gives the driver a code when it arrives. You’re done with this one.</p>}
          <dl>
            <div><dt>{rider ? 'Going to' : 'How'}</dt><dd>{o.place}</dd></div>
            <div><dt>Ordered</dt><dd>{when(o.at)}</dd></div>
            <div><dt>Payment</dt><dd>{o.cancelled ? 'Cancelled' : o.paid ? 'Paid' : rider ? 'Paying the driver' : 'Paying you when they collect'}</dd></div>
            {o.photo && o.stage > 0 && <div class="kept"><dt>What you packed</dt><dd><a href={o.photo} target="_blank" rel="noopener"><img src={small(o.photo)} alt="The packing photo" /></a></dd></div>}
            <div class="sum"><dt>{count(o.lines.reduce((n, l) => n + l.qty, 0), 'item')}</dt><dd>{naira(total(o))}</dd></div>
          </dl>
        </aside>
      </div>
      {stopping && <Stop o={o} onClose={() => setStopping(false)} />}
    </>
  );
}

function Stop({ o, onClose }: { o: Order; onClose: () => void }) {
  const why = ['It’s sold out', 'It’s damaged', 'The shop is closed'];
  const [pick, setPick] = useState(''), [busy, run] = useBusy();
  return (
    <Sheet title="Why can’t you fill it?" onClose={onClose}>
      <p>We’ll cancel the order, tell {o.buyer} why{o.paid ? ' and send their money back' : ''}.</p>
      <div class="choices">{why.map((w) => <label key={w}><input type="radio" name="why" checked={pick === w} onChange={() => setPick(w)} />{w}{w === why[0] && <small>We’ll also set it to 0 in your stock</small>}</label>)}</div>
      <div class="both"><button class="btn soft" onClick={onClose}>Keep the order</button><button class="btn red" disabled={!pick || busy} onClick={() => run(async () => { await cancelOrder(o.id, pick); onClose(); toast('Order cancelled'); })}>Cancel the order</button></div>
    </Sheet>
  );
}
