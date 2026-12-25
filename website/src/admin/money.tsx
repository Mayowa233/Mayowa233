/** Money that has to be sent, by hand for now: to sellers, to drivers and back to buyers. */
import { useState } from 'preact/hooks';
import { Empty, Head } from '../ui';
import { count, naira, toast } from '../words';
import { act, Call, Certain, HOME, now, type BankOf, type Sure } from './parts';

const Bank = ({ bank, phone, who }: { bank: BankOf | null; phone: string; who: string }) => (bank ? <small>{bank.bank}, <button class="copy" onClick={() => navigator.clipboard.writeText(bank.number).then(() => toast('Account number copied'), () => toast('Press and hold the number to copy it'))} aria-label={`Copy ${who}’s account number, ${bank.number}`}>{bank.number}</button>, {bank.name}</small> : <small>No bank account yet. Call <Call phone={phone} /></small>);
export function MoneyPage() {
  const { pay, drivers, refund, held, heldCount } = now().money, [sure, setSure] = useState<Sure | null>(null), sum = (l: { sum: number }[]) => l.reduce((a, x) => a + x.sum, 0);
  const ask = (n: number, text: string, send: Sure['send']) => setSure({ title: `Have you sent ${naira(n)}?`, text, yes: 'Yes, I’ve sent it', done: 'Marked as sent', send });
  return (
    <><Head title="Money" /><div class="page board">
      <ul class="tiles four"><li class="box tile"><span>To sellers</span><b>{naira(sum(pay))}</b><small>{count(pay.length, 'shop')}</small></li><li class="box tile"><span>To drivers</span><b>{naira(sum(drivers))}</b><small>{count(drivers.length, 'driver')}</small></li><li class="box tile"><span>Back to buyers</span><b>{naira(sum(refund))}</b><small>{count(refund.length, 'order')}</small></li><li class="box tile"><span>Kept for now</span><b>{naira(held)}</b><small>{heldCount ? `${count(heldCount, 'order')}, for the 2 days or a problem` : 'Nothing is being held'}</small></li></ul>
      {!pay.length && !refund.length && !drivers.length && <Empty title="Nothing to send" icon="bank">Sellers show here 2 days after their buyer gets the item. Drivers show here after each trip, and buyers when we owe them money.</Empty>}
      {refund.length > 0 && <section class="box list"><h2>Back to buyers</h2><ul class="rows">{refund.map((r) => <li key={r.id}><div class="row send"><span><b>{naira(r.sum)} to {r.buyer}</b><small><a href={`${HOME}/orders/${r.id}`}>{r.id}</a>, <Call phone={r.phone} /></small><small>{r.why}</small></span><button class="btn soft small" onClick={() => ask(r.sum, `Back to ${r.buyer}, for ${r.id}.`, () => act('refunded', { id: r.id, sum: r.sum }))}>I’ve sent it</button></div></li>)}</ul></section>}
      {pay.length > 0 && <section class="box list"><h2>To sellers</h2><ul class="rows">{pay.map((p) => <li key={p.id}><div class="row send"><span><b>{naira(p.sum)} to {p.shop}</b><Bank bank={p.bank} phone={p.phone} who={p.shop} /><small>{count(p.count, 'order')}{p.less > 0 && `, less ${naira(p.less)} for returns`}</small></span>{p.bank && <button class="btn soft small" onClick={() => ask(p.sum, `To ${p.bank!.name}, ${p.bank!.bank}, ${p.bank!.number}. We’ll tell ${p.shop} it’s on its way.`, () => act('paid', { shop: p.id, sum: p.sum }))}>I’ve sent it</button>}</div></li>)}</ul></section>}
      {drivers.length > 0 && <section class="box list"><h2>To drivers</h2><ul class="rows">{drivers.map((d) => <li key={d.id}><div class="row send"><span><b>{naira(d.sum)} to {d.name}</b><Bank bank={d.bank} phone={d.phone} who={d.name} /><small>{count(d.count, 'delivery', 'deliveries')}</small></span>{d.bank && <button class="btn soft small" onClick={() => ask(d.sum, `To ${d.bank!.name}, ${d.bank!.bank}, ${d.bank!.number}. We’ll tell ${d.name} it’s on its way.`, () => act('driver-paid', { driver: d.id, sum: d.sum }))}>I’ve sent it</button>}</div></li>)}</ul></section>}
      {sure && <Certain ask={sure} onClose={() => setSure(null)} />}
    </div></>
  );
}
