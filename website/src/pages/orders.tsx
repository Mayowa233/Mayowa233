import { useState } from 'preact/hooks';
import { go } from '../router';
import { useBusy } from '../api';
import { Film } from '../film';
import { cancelOrder, chatFor, count, filmOrder, first, gotBack, handOver, isOpen, itemBy, lower, naira, now, orderSays, small, stages, toast, total, until, when, type Order } from '../store';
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
        {!list.length ? <Empty title={tab === 'open' ? 'No orders right now' : 'Nothing finished yet'} action={tab === 'open' && !now().items.length ? <a class="btn" href="/items/new">Add an item</a> : undefined}>{tab === 'open' ? 'When a buyer pays for something, it shows up here and we tell you.' : 'Orders move here once the buyer has them.'}</Empty> : (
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

/** Where the money for a finished order is. */
function Money({ o }: { o: Order }) {
  if (o.test) return null;
  if (o.settledAt) return <p class="aside"><Ic name="chk" size={20} />We sent you {naira(total(o))}, {lower(when(o.settledAt))}.</p>;
  if (o.report) return <div class="fix"><Ic name="ask" /><div><b>The buyer reported a problem</b><p>{o.report} We’re keeping the money while we sort it out, and we’ll call you.</p></div></div>;
  return <p class="aside"><Ic name="bank" size={20} /><span>{o.dueAt > Date.now() ? `We keep the ${naira(total(o))} until ${until(o.dueAt)}, in case the buyer reports a problem. Then we send it to you.` : `We’re sending you ${naira(total(o))}.`}{!now().bank && <> <a href="/settings">Add your bank account</a></>}</span></p>;
}

export function OrderPage({ id }: { id: string }) {
  const o = now().orders.find((x) => x.id === id);
  const [stopping, setStopping] = useState(false), [code, setCode] = useState(''), [wrong, setWrong] = useState('');
  const [busy, run] = useBusy((b) => setWrong(b.code ?? ''));
  if (!o) return <><Head title="Order" back="/orders" /><div class="page"><Empty title="We can’t find that order" action={<a class="btn" href="/orders">See all orders</a>}>It may belong to another shop.</Empty></div></>;
  const names = stages(o), rider = o.way === 'delivery', pickup = !rider, who = o.driver && first(o.driver.name), open = isOpen(o);
  const film = async (video: string) => { await filmOrder(o.id, video); toast(rider ? 'Sent. We’re telling drivers now.' : `Sent. ${o.buyer} can come and collect it.`); };
  const hand = (e: Event) => { e.preventDefault(); run(async () => { await handOver(o.id, code); setCode(''); toast('Collected. This order is done.'); }); };
  const title = o.cancelled ? 'This order was cancelled' : o.back ? 'It’s coming back to you' : [`${o.buyer} has paid. Film it now.`, who ? `${who} is coming to collect it` : 'We’re finding a driver', rider ? `${who ?? 'The driver'} is taking it to ${o.buyer}` : `Waiting for ${o.buyer}`, rider ? `${o.buyer} has it` : `${o.buyer} collected it`][o.stage];
  return (
    <>
      <Head title={o.id} back="/orders"><button class="btn soft small" disabled={busy} onClick={() => run(async () => go(`/messages/${await chatFor(o)}`))}><Ic name="msg" size={20} />Message<span class="wideword"> {o.buyer}</span></button></Head>
      <div class={`scene ${tone(o)}`} aria-hidden="true">
        <div class="mini ink">{o.stage < 2 && !o.cancelled && <img src={small(o.lines[0].photo)} alt="" />}{o.stage === 2 && pickup && !o.cancelled && <Draw what="bag" />}</div>
        {((o.stage === 1 && who) || (o.stage === 2 && rider)) && !o.cancelled && <Draw what="rider" />}
        <div class="mini violet">{o.stage === 3 ? <img src={small(o.lines[0].photo)} alt="" /> : <i>{first(o.buyer)}</i>}</div>
        <div class="road" />
      </div>
      <div class="page two order">
        <div>
          <h2 class="big">{title}</h2>
          {o.cancelled ? <p class="lead">{o.cancelled} {o.paid && !o.test && 'Their money goes back to them.'}</p> : !o.back && (
            <ol class="stages" aria-label="Progress">{names.map((n, i) => <li key={n} class={i <= o.stage ? 'on' : ''} aria-current={i === o.stage ? 'step' : undefined}>{n}</li>)}</ol>
          )}
          {o.problem && o.stage === 0 && !o.cancelled && <div class="fix"><Ic name="ask" /><div><b>The driver couldn’t take it</b><p>{o.problem} Film the right item, and we’ll send a driver again.</p></div></div>}
        </div>
        <aside class="action">
          {open && o.stage === 0 && (
            <>
              <p>{o.lines.length > 1 ? `${10 * Math.min(3, o.lines.length)} seconds for everything they bought.` : '10 seconds is enough.'} {rider ? 'The driver checks the item against your video before taking it.' : 'It protects you if the buyer says it was different.'}</p>
              <Film things={o.lines.map((l) => ({ name: l.name, sealed: !!itemBy(l.item)?.sealed }))} label="Film it" onSend={film} />
              <p class="by"><Ic name="clock" size={18} />Film it before {until(o.filmBy)}, or we’ll cancel it and return the money.</p>
            </>
          )}
          {open && o.driver && (
            <div class="who">{o.driver.face && <img src={small(o.driver.face)} alt={o.driver.name} />}<div><b>{o.driver.name}</b><span>{o.driver.vehicle}{o.driver.plate && `, ${o.driver.plate}`}</span><a href={`tel:${o.driver.phone.replace(/ /g, '')}`}><Ic name="call" size={18} />{o.driver.phone}</a></div></div>
          )}
          {open && o.stage === 1 && !o.driver && <p>We’ve told the drivers who are working now. We’ll let you know who is coming.</p>}
          {open && o.stage === 1 && o.driver && <p>Check that it’s the person in this photo. Leave the bag open so they can compare the item with your video.</p>}
          {open && o.stage === 2 && pickup && (
            <form onSubmit={hand} noValidate>
              <p>Let {o.buyer} check it first. Then ask for their code.</p>
              <Field label={`${o.buyer}’s 4-digit code`} error={wrong} hint="It’s on the order in their app.">{(p) => <input class="input codebox" inputMode="numeric" maxLength={4} autocomplete="off" value={code} onInput={(e) => { setCode(e.currentTarget.value); setWrong(''); }} {...p} />}</Field>
              <button class="btn" disabled={busy}>Hand it over</button>
            </form>
          )}
          {open && o.stage === 2 && rider && (o.back
            ? <><p>{{ 'It’s the wrong item': `${o.buyer} said it’s the wrong item.`, 'It’s damaged': `${o.buyer} said it’s damaged.` }[o.back] ?? `${o.buyer} changed their mind.`} {who} is bringing it to you.</p><button class="btn" disabled={busy} onClick={() => run(async () => { await gotBack(o.id); toast('Thank you. This order is closed.'); })}>I have it back</button></>
            : <p>{o.buyer} checks it, then gives {who ?? 'the driver'} a code. There’s nothing left for you to do.</p>)}
          {o.stage === 3 && !o.cancelled && <Money o={o} />}
        </aside>
        <div>
          {o.test && <p class="aside"><Ic name="ask" size={20} />This is a test order from the Malete team. Nobody is waiting for it, and it doesn’t change your sales or stock.</p>}
          {o.note && open && <p class="aside"><Ic name="msg" size={20} />“{o.note}”</p>}
          <h3>What they bought</h3>
          <ul class="lines">{o.lines.map((l, i) => <li key={i}><Thumb src={l.photo} size={76} tone={tone(o)} /><span><b>{l.name}</b><small>{l.option}</small></span><span class="qty">{l.qty > 1 && <b>{l.qty} of them</b>}{naira(l.price * l.qty)}</span></li>)}</ul>
          <dl class="facts">
            <div><dt>{rider ? 'Going to' : 'How'}</dt><dd>{o.place}</dd></div>
            <div><dt>Ordered</dt><dd>{when(o.at)}</dd></div>
            <div class="sum"><dt>{count(o.lines.reduce((n, l) => n + l.qty, 0), 'item')}</dt><dd>{naira(total(o))}</dd></div>
          </dl>
          {o.video && <details class="more"><summary>Your video</summary><video class="inline" src={o.video} controls playsInline preload="none" /></details>}
          {o.stage < 2 && !o.cancelled && <button class="link red" onClick={() => setStopping(true)}>I don’t have it any more</button>}
        </div>
      </div>
      {stopping && <Stop o={o} onClose={() => setStopping(false)} />}
    </>
  );
}

function Stop({ o, onClose }: { o: Order; onClose: () => void }) {
  const why = ['It’s sold out', 'It’s damaged', 'The shop is closed'];
  const [pick, setPick] = useState(''), [busy, run] = useBusy();
  return (
    <Sheet title="Why can’t you send it?" onClose={onClose}>
      <p>We’ll cancel the order, tell {o.buyer} why{o.paid ? ' and send their money back' : ''}.</p>
      <div class="choices">{why.map((w) => <label key={w}><input type="radio" name="why" checked={pick === w} onChange={() => setPick(w)} />{w}{w === why[0] && <small>We’ll also set it to 0 in your stock</small>}</label>)}</div>
      <div class="both"><button class="btn soft" onClick={onClose}>Keep the order</button><button class="btn red" disabled={!pick || busy} onClick={() => run(async () => { await cancelOrder(o.id, pick); onClose(); toast('Order cancelled'); })}>Cancel the order</button></div>
    </Sheet>
  );
}
