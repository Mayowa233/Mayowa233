import { useState } from 'preact/hooks';
import { go } from '../router';
import { cancelOrder, chatFor, count, isOpen, moveOrder, naira, orderSays, stages, state, toast, total, when, type Order } from '../store';
import { Draw, Empty, Field, Head, Ic, Sheet, Thumb } from '../ui';

const tone = (o: Order) => (o.cancelled ? 'field' : o.stage === 3 ? 'sage' : o.stage === 0 ? 'sand' : o.way === 'pickup' ? 'sky' : 'lilac');

export function Orders() {
  const [tab, setTab] = useState<'open' | 'done'>('open');
  const open = state.orders.filter(isOpen).sort((a, b) => a.stage - b.stage || a.at - b.at), done = state.orders.filter((o) => !isOpen(o));
  const list = tab === 'open' ? open : done;
  return (
    <>
      <Head title="Orders" />
      <div class="page">
        <div class="tabs" role="tablist" aria-label="Orders">
          <button role="tab" aria-selected={tab === 'open'} onClick={() => setTab('open')}>To do{open.length > 0 && ` (${open.length})`}</button>
          <button role="tab" aria-selected={tab === 'done'} onClick={() => setTab('done')}>Finished</button>
        </div>
        {!list.length ? <Empty title={tab === 'open' ? 'No orders right now' : 'Nothing finished yet'} action={tab === 'open' && !state.items.length ? <a class="btn" href="/items/new">Add an item</a> : undefined}>{tab === 'open' ? 'When a buyer orders something, it shows up here and we text you.' : 'Orders move here once the buyer has them.'}</Empty> : (
          <ul class="orders">
            {list.map((o) => (
              <li key={o.id}><a href={`/orders/${o.id}`}>
                <span class="stack">{o.lines.slice(0, 2).map((l, i) => <Thumb key={i} src={l.photo} size={76} tone={tone(o)} />)}</span>
                <span class="what"><b>{o.buyer}</b><span>{o.lines.map((l) => `${l.qty > 1 ? `${l.qty} × ` : ''}${l.name}${l.option ? `, ${l.option[0].toLowerCase()}${l.option.slice(1)}` : ''}`).join('; ')}</span><small>{o.id}, {when(o.at).replace(/^[TJY]/, (c) => c.toLowerCase())}</small></span>
                <span class="state"><strong class={o.stage === 0 && !o.cancelled ? 'now' : ''}>{orderSays(o)}</strong>{o.due !== orderSays(o) && <small>{o.due}</small>}</span>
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
  const o = state.orders.find((x) => x.id === id);
  const [stopping, setStopping] = useState(false), [code, setCode] = useState(''), [wrong, setWrong] = useState('');
  if (!o) return <><Head title="Order" back="/orders" /><div class="page"><Empty title="We can’t find that order" action={<a class="btn" href="/orders">See all orders</a>}>It may belong to another shop.</Empty></div></>;
  const names = stages(o), rider = o.way === 'delivery';
  const move = (say: string) => { moveOrder(o.id); toast(say); };
  const hand = (e: Event) => {
    e.preventDefault();
    if (code.replace(/\D/g, '') !== o.code) return setWrong(code ? 'That’s not the code for this order. Ask the buyer to open it in the app.' : 'Ask the buyer for their 4-digit code');
    move('Collected. This order is done.');
  };
  const title = o.cancelled ? 'This order was cancelled' : ['Pack this order', 'Packed. A rider is coming.', rider ? 'The rider has it' : `Waiting for ${o.buyer}`, rider ? `${o.buyer} has it` : `${o.buyer} collected it`][o.stage];
  return (
    <>
      <Head title={o.id} back="/orders"><button class="btn soft small" onClick={() => go(`/messages/${chatFor(o)}`)}><Ic name="msg" size={20} />Message {o.buyer}</button></Head>
      <div class={`scene ${tone(o)}`} aria-hidden="true">
        <div class="mini ink">{o.stage === 0 && !o.cancelled && <img src={o.lines[0].photo} alt="" />}{(o.stage === 1 || (o.stage === 2 && !rider)) && !o.cancelled && <Draw what="bag" />}</div>
        {o.stage === 2 && rider && !o.cancelled && <Draw what="rider" />}
        <div class="mini violet">{o.stage === 3 ? <img src={o.lines[0].photo} alt="" /> : <i>{o.buyer}</i>}</div>
        <div class="road" />
      </div>
      <div class="page two">
        <div>
          <h2 class="big">{title}</h2>
          {o.cancelled ? <p class="lead">{o.cancelled} {o.paid && 'Their money goes back to them.'}</p> : (
            <ol class="stages" aria-label="Progress">{names.map((n, i) => <li key={n} class={i <= o.stage ? 'on' : ''} aria-current={i === o.stage ? 'step' : undefined}>{n}</li>)}</ol>
          )}
          {o.note && isOpen(o) && <p class="aside"><Ic name="msg" size={20} />“{o.note}”</p>}
          <h3>{o.stage === 0 && !o.cancelled ? 'What to put in' : 'What they ordered'}</h3>
          <ul class="lines">{o.lines.map((l, i) => <li key={i}><Thumb src={l.photo} size={76} tone={tone(o)} /><span><b>{l.name}</b><small>{l.option}</small></span><span class="qty">{l.qty > 1 && <b>{l.qty} of them</b>}{naira(l.price * l.qty)}</span></li>)}</ul>
          {o.stage < 2 && !o.cancelled && <button class="link red" onClick={() => setStopping(true)}>I can’t fill this order</button>}
        </div>
        <aside class="action">
          {isOpen(o) && o.stage === 0 && <><p>{rider ? 'When everything is in the bag, tell us and we’ll send a rider to your shop.' : `When everything is in the bag, tell us and we’ll let ${o.buyer} know.`}</p><button class="btn" onClick={() => move(rider ? 'Marked as packed. We’re sending a rider.' : `Marked as packed. We’ve told ${o.buyer}.`)}>{rider ? 'It’s packed' : 'It’s packed and ready'}</button></>}
          {isOpen(o) && o.stage === 1 && <><p>Hand the bag over when the rider arrives.</p><button class="btn" onClick={() => move('Given to the rider')}>The rider has it</button></>}
          {isOpen(o) && o.stage === 2 && !rider && (
            <form onSubmit={hand} noValidate>
              {!o.paid && <p class="take">Take <b>{naira(total(o))}</b> before you hand it over.</p>}
              <Field label={`${o.buyer}’s 4-digit code`} error={wrong} hint="They’ll find it on the order in their app.">
                {(p) => <input class="input codebox" inputMode="numeric" maxLength={4} autocomplete="off" value={code} onInput={(e) => { setCode(e.currentTarget.value); setWrong(''); }} {...p} />}
              </Field>
              <button class="btn">Hand it over</button>
            </form>
          )}
          {isOpen(o) && o.stage === 2 && rider && <><p>The rider marks it as delivered when {o.buyer} gets it. You’re done with this one.</p></>}
          <dl>
            <div><dt>{rider ? 'Going to' : 'How'}</dt><dd>{o.place}</dd></div>
            <div><dt>Ordered</dt><dd>{when(o.at)}</dd></div>
            <div><dt>Payment</dt><dd>{o.cancelled ? 'Cancelled' : o.paid ? 'Paid' : rider ? 'Paying the rider' : 'Paying you when they collect'}</dd></div>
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
  const [pick, setPick] = useState('');
  return (
    <Sheet title="Why can’t you fill it?" onClose={onClose}>
      <p>We’ll cancel the order, tell {o.buyer} why{o.paid ? ' and send their money back' : ''}.</p>
      <div class="choices">{why.map((w) => <label key={w}><input type="radio" name="why" checked={pick === w} onChange={() => setPick(w)} />{w}{w === why[0] && <small>We’ll also set it to 0 in your stock</small>}</label>)}</div>
      <div class="both"><button class="btn soft" onClick={onClose}>Keep the order</button><button class="btn red" disabled={!pick} onClick={() => { cancelOrder(o.id, `You cancelled this order: ${pick[0].toLowerCase()}${pick.slice(1)}.`, pick === why[0]); onClose(); toast('Order cancelled'); }}>Cancel the order</button></div>
    </Sheet>
  );
}
