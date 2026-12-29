/** Every order, and one of them up close. */
import { useEffect, useState } from 'preact/hooks';
import { useBusy } from '../api';
import { Empty, Field, Head, Ic, Pick, Sheet, Thumb } from '../ui';
import { buyerPaid, dayOf, earns, first, lower, naira, toast, total, until, when } from '../words';
import { act, boss, Call, cash, Chip, Facts, Filter, Find, HOME, Loading, Noticed, now, Shots, sideName, Table, useLoad, Why, type TeamOrder } from './parts';
import { Stars } from './points';

const says = (o: TeamOrder) => (o.cancelled ? 'Cancelled' : o.back ? `${first(o.driver?.name ?? 'The biker')} is taking it back` : [!o.accepted ? (o.waitDay ? `The seller will have it ${dayOf(o.waitDay)}` : 'Waiting for the seller to answer') : o.side === 'food' ? 'The kitchen is cooking' : 'Waiting for a new video', o.self ? 'The shop will take it to the buyer' : o.driver ? `${first(o.driver.name)} is collecting it` : 'No biker yet', o.way === 'pickup' ? 'Ready at the shop' : o.way === 'seller' ? 'The seller and buyer are agreeing on delivery' : o.self ? 'The shop is taking it to the buyer' : `With ${first(o.driver?.name ?? 'the biker')}`, o.report ? 'The buyer reported a problem' : o.way === 'pickup' ? 'Collected' : 'Delivered'][o.stage]);
/** Our check noticed something in the video, and nobody on the team has looked at it yet. */
export const doubt = (o: TeamOrder) => !o.cancelled && o.noticed.length > 0 && o.stage > 0 && o.stage < 3;
const look = (o: TeamOrder) => !o.cancelled && !!(o.problem || o.report || doubt(o));
const going = (o: TeamOrder) => !o.cancelled && (o.stage < 3 || !!o.report);
const what = (o: TeamOrder) => o.lines.map((l) => `${l.qty > 1 ? `${l.qty} × ` : ''}${l.name}`).join(', ');
const State = ({ o }: { o: TeamOrder }) => <Chip tone={o.cancelled ? 'bad' : look(o) ? 'look' : o.stage === 3 ? 'good' : 'calm'}>{o.cancelled ? 'Cancelled' : o.report ? 'Buyer reported it' : o.problem ? 'Biker has a problem' : doubt(o) ? 'Check the video' : o.back ? 'Coming back' : [!o.accepted ? (o.waitDay ? 'Waiting for the day' : 'Not answered yet') : o.side === 'food' ? 'Being cooked' : 'To be recorded again', o.self ? 'Shop will deliver' : o.driver ? 'Biker coming' : o.way === 'delivery' ? 'Needs a biker' : 'Ready', o.way === 'pickup' ? 'To be collected' : 'On its way', 'Finished'][o.stage]}</Chip>;

type Show = 'all' | 'going' | 'look' | 'done' | 'cancelled';
const match: Record<Show, (o: TeamOrder) => boolean> = { all: () => true, going, look, done: (o) => !o.cancelled && o.stage === 3, cancelled: (o) => !!o.cancelled };
export function Orders() {
  const { orders, live: items } = now(), asked = new URLSearchParams(location.search).get('show') as Show | null;
  const [testing, setTesting] = useState(false), [show, setShow] = useState<Show>(asked && match[asked] ? asked : 'all'), [q, setQ] = useState(''), [sent, setSent] = useState(''), [side, setSide] = useState<'both' | 'market' | 'food'>('both');
  // Older orders than the ones we have are only on the server, so it does the searching once someone stops typing.
  useEffect(() => { const t = setTimeout(() => setSent(q.trim().length > 1 ? q.trim() : ''), 300); return () => clearTimeout(t); }, [q]);
  const found = useLoad<{ orders: TeamOrder[] }>(sent && `orders?q=${encodeURIComponent(sent)}`);
  const from = sent ? found.value?.orders ?? [] : orders, list = from.filter(match[show]).filter((o) => side === 'both' || o.side === side), n = (k: Show) => orders.filter(match[k]).length;
  return (
    <><Head title="Orders">{items.length > 0 && <button class="btn soft small" onClick={() => setTesting(true)}>Make a test order</button>}</Head><div class="page board">
      {!orders.length ? <Empty title="No orders yet" action={items.length ? <button class="btn" onClick={() => setTesting(true)}>Make a test order</button> : undefined}>{items.length ? 'Make a test order to try every step.' : 'Approve an item first, then make a test order.'}</Empty> : <>
        <div class="tools-row"><Find value={q} onValue={setQ} label="Search a number, name, phone or item" />
          <Filter label="Marketplace or Food" options={[['both', 'Both'], ['market', 'Marketplace'], ['food', 'Food']]} value={side} onPick={setSide} /></div>
        <Filter label="Which orders" options={[['all', 'All'], ['going', 'Happening now', n('going')], ['look', 'Look at these', n('look')], ['done', 'Finished'], ['cancelled', 'Cancelled']]} value={show} onPick={setShow} />
        {sent && !found.value ? <Loading bad={found.bad} again={found.again} /> : !list.length ? <Empty title={sent ? `Nothing for “${sent}”` : 'None right now'} icon="se">{sent ? 'Try the order number, or part of a name.' : 'Orders like this show up here.'}</Empty>
          : <Table name="Orders" first="Order" rows={list} id={(o) => o.id} href={(o) => `${HOME}/orders/${o.id}`}
            main={(o) => ({ pic: <Thumb src={o.lines[0]?.photo} size={48} />, title: what(o), sub: <>{o.id}{o.test && ', a test'}<span class="onphone">, {lower(when(o.at))}</span>{look(o) && <em>{o.report ? `Reported: ${o.report}` : o.problem ? `Problem: ${o.problem}` : 'The video may not match'}</em>}</>, phone: `${o.shop} to ${o.buyer}` })}
            cols={[{ head: 'Shop', cell: (o) => o.shop }, { head: 'Buyer', cell: (o) => o.buyer }, { head: 'Where it is', cell: (o) => <State o={o} />, end: true }, { head: 'When', tight: true, cell: (o) => when(o.at) }, { head: 'Paid', num: true, cell: (o) => naira(buyerPaid(o) + o.fee) }]} />}
        {!sent && orders.length >= 200 && <p class="how">These are the last 200. Search to find older ones.</p>}</>}
      {testing && <Test onClose={() => setTesting(false)} />}
    </div></>
  );
}
function Test({ onClose }: { onClose: () => void }) {
  const { live: items } = now(), [item, setItem] = useState(String(items[0].id)), large = items.find((i) => String(i.id) === item)?.large, [way, setWay] = useState('A biker delivers it'), [busy, run] = useBusy();
  return (
    <Sheet title="Make a test order" onClose={onClose}><p>The seller, and bikers if you choose delivery, see it as a test. It doesn’t change sales or stock.</p>
      <Field label="Item">{(p) => <select class="input" value={item} onChange={(e) => setItem(e.currentTarget.value)} {...p}>{items.map((i) => <option key={i.id} value={i.id}>{i.name}, {i.shop}</option>)}</select>}</Field>
      {large ? <p>It’s too big for a bike, so the chat will ask the seller to deliver it.</p> : <Pick label="How does it get to the buyer?" name="way" options={['A biker delivers it', 'They collect it']} value={way} onPick={setWay} />}
      <button class="btn" disabled={busy} onClick={() => run(async () => { await act('test-order', { item: Number(item), way: way.startsWith('A') ? 'delivery' : 'pickup' }); onClose(); toast('Test order made'); })}>Make the order</button></Sheet>
  );
}
export function OrderPage({ id }: { id: string }) {
  const recent = now().orders.find((x) => x.id === id), old = useLoad<{ orders: TeamOrder[] }>(recent ? '' : `orders?q=${encodeURIComponent(id)}`), o = recent ?? old.value?.orders[0], [ask, setAsk] = useState<'' | 'cancel' | 'report' | 'refund' | 'refilm'>(''), [busy, run] = useBusy();
  if (!o) return <><Head title="Order" back={`${HOME}/orders`} /><div class="page">{!old.value ? <Loading bad={old.bad} again={old.again} /> : <Empty title="We can’t find that order">Check the number, or search for it in Orders.</Empty>}</div></>;
  const send = (what: string, say: string, note = '') => act('order', { id: o.id, do: what, note }).then(() => { old.again(); toast(say); }), done = !o.cancelled && o.stage === 3 && !o.settledAt, atShop = !o.cancelled && o.stage === (o.way === 'delivery' ? 1 : 2), driver = o.driver ?? o.by, fee = buyerPaid(o) - total(o), kept = fee + (o.way === 'delivery' && !o.self ? o.fee - (driver ? o.pay : 0) : 0);
  return (
    <><Head title={o.id} back={`${HOME}/orders`} /><div class="page review">
      <div>
        <h2 class="big">{says(o)}</h2>{o.cancelled && <p class="lead">{o.cancelled}</p>}
        {o.problem && !o.cancelled && <div class="fix"><Ic name="ask" /><div><b>{o.driver ? `${first(o.driver.name)} has a problem` : 'There’s a problem'}</b><p>{o.problem}</p>{o.stage > 0 && <button class="link" disabled={busy} onClick={() => run(() => send('solved', 'Marked as solved'))}>It’s solved</button>}{o.stage === 2 && o.driver && !o.back && <> <button class="link red" disabled={busy} onClick={() => run(() => send('back', 'We’ve told the biker and the seller'))}>Send it back to the shop</button></>}</div></div>}
        {doubt(o) && <Noticed title="The video may not match" list={o.noticed}><p>The seller accepted it anyway. Compare it with the listing below.</p><button class="link" disabled={busy} onClick={() => run(() => send('looked', 'Thank you'))}>It’s fine</button></Noticed>}
        {o.report && done && <div class="fix"><Ic name="ask" /><div><b>What the buyer said</b><p>{o.report}</p><p>Compare it with the seller’s video below, and call them both.</p></div></div>}
        {o.video && <video src={o.video} controls playsInline preload="metadata" aria-label="The seller’s video of this order" />}
        {o.score !== null && <p class="aside"><Ic name="film" size={20} /><span>{o.score}% match with the listing</span></p>}
        <Shots files={o.lines.map((l) => [`Listed: ${l.name}`, l.photo] as [string, string])} />
      </div>
      <aside class="action">
        {o.code && !o.cancelled && o.stage < 3 && <div class="show"><span>The test buyer’s code</span><b>{o.code}</b></div>}
        {o.report && done && <><button class="btn" disabled={busy} onClick={() => run(() => send('keep', 'The seller will be paid'))}>Pay the seller</button><button class="btn soft redder" onClick={() => setAsk('refund')}>Return the buyer’s money</button></>}
        {o.back && !o.cancelled && <button class="btn" disabled={busy} onClick={() => run(() => send('returned', 'Marked as back at the shop'))}>It’s back at the shop</button>}
        <Facts rows={[['What', o.lines.map((l) => `${l.qty > 1 ? `${l.qty} × ` : ''}${l.name}${l.option && `, ${lower(l.option)}`}`).join('; ')], ['Shop', <a href={`${HOME}/shops/${o.shopId}`}>{o.shop}</a>], ['Side', sideName(o.side)], ['Buyer', <>{o.buyer}, <Call phone={o.phone} /></>], ['Going to', o.way === 'pickup' ? 'They collect it' : o.fullPlace], ['Delivery', o.self && 'The shop brings it'], ['Too big for a bike', o.way === 'seller' && 'They agree on delivery in their chat'], ['Biker', driver && <>{driver.name}, <Call phone={driver.phone} /></>], ['Why it’s coming back', o.back], ['Paid', when(o.at)], ['Answer before', !o.cancelled && !o.stage && !o.accepted && (o.waitDay ? `The end of the day ${dayOf(o.waitDay)}` : until(o.answerBy))], ['The buyer', !o.cancelled && !o.stage && !o.accepted && !!o.waitDay && (o.waitOk ? 'Said they’ll wait' : 'Hasn’t said if they’ll wait')], ['Seller accepted', o.accepted > 0 && when(o.accepted)], ['Record again before', !o.cancelled && !o.stage && o.accepted > 0 && o.side !== 'food' && until(o.filmBy)], [o.side === 'food' ? 'Ready' : 'Recorded', o.packedAt > 0 && when(o.packedAt)], ['Biker accepted', o.takenAt > 0 && when(o.takenAt)], ['Collected', o.collectedAt > 0 && when(o.collectedAt)], ['Finished', o.doneAt > 0 && when(o.doneAt)], ['Their review', o.stars > 0 && <><Stars n={o.stars} />{o.said && <small class="sub">{o.said}</small>}</>]]} />
        <Facts rows={[['Buyer paid', <>{naira(buyerPaid(o) + o.fee)}{o.fee > 0 && <small> with {naira(o.fee)} delivery</small>}</>], ...(o.cancelled ? [['Buyer’s money', !o.test && (o.refundedAt ? `${o.inWallet ? 'In their wallet' : 'Sent back'}, ${lower(when(o.refundedAt))}` : 'To be sent back')] as [string, string | false]] : [['The seller gets', <>{naira(earns(o))}{o.self && <small> with {naira(o.trip)} for delivering it</small>}</>], ['The biker gets', o.way === 'delivery' && !!driver && o.pay > 0 && naira(o.pay)], ['We keep', boss() && cash(kept)], ['Seller’s money', !o.test && (o.settledAt ? `Sent ${lower(when(o.settledAt))}` : done && (o.report ? 'Held' : o.dueAt > Date.now() ? `Kept until ${until(o.dueAt)}` : 'Ready to send'))]] as [string, preact.ComponentChildren][])]} />
        {atShop && o.side !== 'food' && <button class="btn soft" onClick={() => setAsk('refilm')}>Ask for a new video</button>}
        {!o.cancelled && o.stage < 3 && <button class="link red" onClick={() => setAsk('cancel')}>Cancel this order</button>}
        {done && !o.report && o.dueAt > Date.now() && <button class="link red" onClick={() => setAsk('report')}>The buyer says something is wrong</button>}
      </aside>
      {ask && <Why key={ask} title={{ refilm: 'What’s wrong with the video?', cancel: 'Cancel this order?', report: 'What did the buyer say?', refund: 'Return the buyer’s money?' }[ask]} lead={{ refilm: 'The seller records it again, and gets another 24 hours to do it.', cancel: 'The seller sees what you write, and the buyer’s money goes to their wallet.', report: 'The seller sees it, and their money stays with us until you decide.', refund: 'It goes to their wallet. The seller won’t be paid, and sees what you write.' }[ask]} ready={{ refilm: ['It isn’t the item they bought.', 'We can’t see it clearly.', 'It looks damaged.'], cancel: ['The buyer changed their mind.', 'No biker could collect it.', 'The seller couldn’t send it.'], report: ['It stopped working.', 'It’s not what they ordered.', 'It was damaged.'], refund: ['The item isn’t the one in the video.', 'The item didn’t work.'] }[ask]} button={{ refilm: 'Ask for a new video', cancel: 'Cancel it', report: 'Hold the money', refund: 'Return the money' }[ask]} onClose={() => setAsk('')} onSend={(note) => send(ask, { refilm: 'We’ve asked the seller', cancel: 'Order cancelled', report: 'The money is on hold', refund: 'The buyer has their money back' }[ask], note)} />}
    </div></>
  );
}
