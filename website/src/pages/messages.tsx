import { useEffect, useRef, useState } from 'preact/hooks';
import { useBusy } from '../api';
import { itemBy, naira, now, orderSays, read, send, toast, when, type Chat } from '../store';
import { Empty, Head, Ic, Thumb, toneOf } from '../ui';

const about = (c: Chat) => {
  const item = itemBy(c.item), order = now().orders.find((o) => o.id === c.order || (!item && o.buyer === c.buyer));
  return item ? { photo: item.photos[0], name: item.name, more: naira(item.price), href: `/items/${item.id}`, tone: toneOf(item.kind) }
    : order ? { photo: order.lines[0].photo, name: order.id, more: orderSays(order), href: `/orders/${order.id}`, tone: 'peach' } : null;
};
const ago = (at: number) => when(at).replace(/^(Today|Yesterday), /, (_, d) => (d === 'Today' ? '' : 'Yesterday, '));

export function Messages({ id }: { id?: string }) {
  const chats = [...now().chats].sort((a, b) => (b.messages.at(-1)?.at ?? Date.now()) - (a.messages.at(-1)?.at ?? Date.now()));
  const open = now().chats.find((c) => c.id === id);
  if (!chats.length) return <><Head title="Messages" /><div class="page"><Empty title="No messages yet">When a buyer asks about an item or an order, you can answer them here.</Empty></div></>;
  return (
    <div class={`talk${open ? ' in' : ''}`}>
      <div class="people"><Head title="Messages" as={open ? 'h2' : 'h1'} />
        <ul>{chats.map((c) => {
          const last = c.messages.at(-1), a = about(c);
          return <li key={c.id}><a href={`/messages/${c.id}`} class={c.unread ? 'new' : ''} aria-current={c.id === id ? 'page' : undefined}><Thumb src={a?.photo} size={54} tone={a?.tone} /><span><b>{c.buyer}</b><small>{last ? `${last.me ? 'You: ' : ''}${last.text}` : 'Say hello'}</small></span><span class="when">{last && <small>{ago(last.at)}</small>}{c.unread > 0 && <i>{c.unread}<span class="sr"> new</span></i>}</span></a></li>;
        })}</ul>
      </div>
      {open ? <Thread key={open.id} chat={open} /> : <div class="none"><Empty title="Pick a conversation">Choose a buyer on the left to read what they asked and answer them.</Empty></div>}
    </div>
  );
}

const ready = ['Yes, we have it.', 'It’s sold out, sorry.', 'You can come and try it in the shop.'];
const large = ['Yes, I can deliver it.', 'I can’t deliver it. Can you come and pick it up?'], fee = 'Delivery will cost ₦';

function Thread({ chat }: { chat: Chat }) {
  const [busy, run] = useBusy(), [text, setText] = useState(''), end = useRef<HTMLDivElement>(null), box = useRef<HTMLInputElement>(null), a = about(chat);
  const own = now().orders.find((o) => o.id === chat.order && o.way === 'seller');
  useEffect(() => { read(chat.id); }, [chat.unread]);
  useEffect(() => { const b = end.current!.parentElement!; b.scrollTop = b.scrollHeight; }, [chat.messages.length]);
  const say = (t: string) => {
    if (t.trim()) run(async () => { if (await send(chat.id, t.trim())) toast('We hid the account number. Buyers pay in the app.'); if (t === text) setText(''); });
  };
  const h = now().shop.hours;
  return (
    <section class="thread" aria-label={`Messages with ${chat.buyer}`}>
      <Head title={chat.buyer} back="/messages" />
      {a && <a class="topic" href={a.href}><Thumb src={a.photo} size={44} tone={a.tone} /><span><b>{a.name}</b><small>{a.more}</small></span><Ic name="right" size={20} /></a>}
      <div class="bubbles" role="log" tabIndex={0} aria-label="Messages">
        <p class="safe"><Ic name="shield" size={20} />Keep payment in the app. We hide account numbers in messages.</p>
        {own && !own.cancelled && own.stage < 3 && <p class="safe deal"><Ic name="truck" size={20} />Agree here on who brings it and what delivery costs. {chat.buyer} pays you for delivery when it arrives, not in the app.</p>}
        {chat.messages.map((m, i) => <div key={i} class={m.me ? 'me' : ''}><p>{m.text}</p>{(i === chat.messages.length - 1 || chat.messages[i + 1].me !== m.me || m.auto) && <small>{m.auto && 'Sent automatically, '}{m.auto ? ago(m.at).replace(/^Just now$/, 'just now') : ago(m.at)}</small>}</div>)}
        <div ref={end} />
      </div>
      <div class="pills scroll quick">{[...(own ? large : ready), `We close at ${h.closes}.`].map((q) => <button key={q} class="pill" disabled={busy} onClick={() => say(q)}>{q}</button>)}{own && <button class="pill" onClick={() => { setText(fee); box.current?.focus(); }}>{fee}…</button>}</div>
      <form class="write" onSubmit={(e) => { e.preventDefault(); say(text); }}><input ref={box} class="input" aria-label={`Message ${chat.buyer}`} placeholder="Message" value={text} onInput={(e) => setText(e.currentTarget.value)} /><button class="btn" aria-label="Send" disabled={busy || !text.trim()}><Ic name="send" /></button></form>
    </section>
  );
}
