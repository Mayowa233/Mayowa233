import { render } from 'preact';
import { useEffect, useRef, useState } from 'preact/hooks';
import type { IconName } from './icons';
import { ItemPage, Items } from './pages/items';
import { LogIn, SignUp } from './pages/enter';
import { Messages } from './pages/messages';
import { OrderPage, Orders } from './pages/orders';
import { MyShop, Sales, Settings, Verify } from './pages/shop';
import { Today } from './pages/today';
import { go, onLink, setAsk, usePath } from './router';
import { hideToast, isOpen, left, openSample, pretend, state, toast, toastNow, toPack, unread, useStore } from './store';
import { Badge, Empty, Head, Ic, Sheet } from './ui';

const tabs: [string, string, IconName][] = [['/today', 'Today', 'home'], ['/orders', 'Orders', 'bag'], ['/items', 'Items', 'tag'], ['/messages', 'Messages', 'msg'], ['/sales', 'Sales', 'sales'], ['/shop', 'My shop', 'shop']];

function page(path: string) {
  const [, first, id] = path.split('/').map(decodeURIComponent);
  switch (first) {
    case '': case 'today': return <Today />;
    case 'orders': return id ? <OrderPage key={id} id={id} /> : <Orders />;
    case 'items': return id === 'new' ? <ItemPage key="new" /> : id ? <ItemPage key={id} id={id} /> : <Items />;
    case 'messages': return <Messages id={id} />;
    case 'sales': return <Sales />;
    case 'shop': return <MyShop />;
    case 'verify': return <Verify />;
    case 'settings': return <Settings />;
    default: return <><Head title="Page not found" /><div class="page"><Empty title="There’s nothing behind this door" action={<a class="btn" href="/today">Go to Today</a>}>The address may be wrong, or the page has moved.</Empty></div></>;
  }
}

function App() {
  useStore();
  const path = usePath(), [leave, setLeave] = useState<(() => void) | null>(null), [trying, setTrying] = useState(false);
  useEffect(() => { setAsk((then) => setLeave(() => then)); }, []);
  const out = path === '/signup' || path === '/login';
  useEffect(() => {
    if (!state.user && !out) go('/login', { replace: true, force: true });
    if (state.user && out) go('/today', { replace: true, force: true });
  }, [path, !!state.user]);
  // Tells screen readers the page changed, and names the browser tab.
  const main = useRef<HTMLElement>(null), last = useRef(path);
  useEffect(() => {
    const t = main.current?.querySelector('h1')?.textContent;
    document.title = t ? `${t} · ${state.shop.name || 'Malete Marketplace'}` : 'Malete Marketplace';
    if (last.current !== path) main.current?.focus({ preventScroll: true });
    last.current = path;
  });
  const dot = (p: string) => (p === '/orders' ? toPack().length : p === '/messages' ? unread() : p === '/items' ? state.items.filter((i) => i.status === 'fix').length : 0);
  const on = (p: string) => path === p || path.startsWith(`${p}/`) || (p === '/shop' && (path === '/verify' || path === '/settings')) || (p === '/today' && path === '/');

  return (
    <div onClick={onLink} class={out || !state.user ? '' : `frame${/^\/(items|messages)\/.|^\/(verify|settings)$/.test(path) ? ' deep' : ''}`}>
      <p class="preview"><span>This is a preview.<i> Nothing you type is sent to us.</i></span>{!out && state.user && <button onClick={() => setTrying(true)}>Try things out</button>}</p>
      {out || !state.user ? (path === '/signup' ? <SignUp /> : <LogIn />) : (
        <>
          <nav class="menu" aria-label="Your shop">
            <a class="brand" href="/today"><img src="/logo.svg" alt="Malete Marketplace" width="38" height="38" /><span>{state.shop.name}{state.check.stage === 3 && <Badge size={18} />}</span></a>
            {tabs.map(([p, t, i]) => <a key={p} href={p} class={`tab${p === '/sales' ? ' wideonly' : ''}`} aria-current={on(p) ? 'page' : undefined}><span class="i"><Ic name={i} />{dot(p) > 0 && <b>{dot(p)}</b>}</span>{t}{dot(p) > 0 && <span class="sr">, {dot(p)} waiting</span>}</a>)}
          </nav>
          <main ref={main} tabIndex={-1}>{page(path)}</main>
        </>
      )}
      {toastNow && <div class="toast" role="status"><span>{toastNow.text}</span>{toastNow.undo && <button onClick={() => { toastNow?.undo?.(); hideToast(); }}>Undo</button>}</div>}
      {leave && <Sheet title="Leave without saving?" onClose={() => setLeave(null)}><p>What you changed on this page will be lost.</p><div class="both"><button class="btn soft" onClick={() => setLeave(null)}>Stay here</button><button class="btn" onClick={() => { const then = leave; setLeave(null); then(); }}>Leave</button></div></Sheet>}
      {trying && <Try onClose={() => setTrying(false)} />}
    </div>
  );
}

/** Stands in for buyers and the Malete team until there is a server. */
function Try({ onClose }: { onClose: () => void }) {
  const checking = state.items.some((i) => i.status === 'checking'), sells = state.items.some((i) => i.status === 'live' && left(i) > 0), c = state.check.stage;
  const act = (f: () => void, say: string, to?: string) => () => { f(); onClose(); if (to) go(to); toast(say); };
  return (
    <Sheet title="Try things out" onClose={onClose}>
      <p>There’s no server yet, so nobody else is here. These buttons do what a buyer or our team would.</p>
      <div class="tries">
        <button disabled={!sells} onClick={act(pretend.order, 'A new order came in', '/orders')}><b>A buyer orders something</b><small>{sells ? 'Adds a new order to pack' : 'You need a live item first'}</small></button>
        <button disabled={!checking} onClick={act(pretend.approve, 'Your items are live', '/items')}><b>We approve your items</b><small>{checking ? 'Everything being checked goes live' : 'Nothing is being checked'}</small></button>
        <button disabled={!checking} onClick={act(pretend.sendBack, 'We sent an item back to you', '/items')}><b>We ask for a fix</b><small>{checking ? 'Items being checked come back with a note' : 'Nothing is being checked'}</small></button>
        <button disabled={!c || c === 3} onClick={act(pretend.badge, c === 1 ? 'Your visit is booked' : 'Your shop is verified', '/verify')}><b>{c === 2 ? 'We visit your shop' : 'We read your badge request'}</b><small>{!c ? 'Ask for the badge first' : c === 3 ? 'You’re already verified' : 'Moves your request on a step'}</small></button>
        <button onClick={act(openSample, 'The sample shop is open', '/today')}><b>{state.orders.some(isOpen) ? 'Start the sample shop again' : 'Open the sample shop'}</b><small>Replaces what’s here with Fola Wears</small></button>
      </div>
    </Sheet>
  );
}

render(<App />, document.getElementById('app')!);
