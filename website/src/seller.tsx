import './old';
import { Fragment, render } from 'preact';
import { useEffect, useLayoutEffect } from 'preact/hooks';
import { wear } from './art';
import type { IconName } from './icons';
import { ItemPage, Items } from './pages/items';
import { MenuPage } from './pages/menu';
import { LogIn, SignUp, Terms } from './pages/enter';
import { Messages } from './pages/messages';
import { OrderPage, Orders } from './pages/orders';
import { MyShop, Sales, Settings, Verify } from './pages/shop';
import { Today } from './pages/today';
import { HelpChat } from './help';
import { Tour } from './tour';
import { Leaving } from './account';
import { AppFrame, startApp } from './frame';
import { go, setFits, setInside, usePath } from './router';
import { isFood, isSide, live, now, toStart, toast, turnTo, unread, useShared, type State } from './store';
import { Badge, Empty, Head, Ic, Waiting } from './ui';

const tabs: [string, string, IconName][] = [['/today', 'Today', 'home'], ['/orders', 'Orders', 'bag'], ['/items', 'Items', 'tag'], ['/messages', 'Messages', 'msg'], ['/sales', 'Sales', 'sales'], ['/shop', 'My shop', 'shop']];
setInside((p) => p !== '/' && !/^\/(vis-ghf1|drive|privacy|terms|biker-terms|delete-account|media|private|api)(\/|$)/.test(p));
/** A seller with one shop can open another on the side they aren't on yet. */
const more = () => { const side = new URLSearchParams(location.search).get('side'); return !!live.who && isSide(side) && !live.who.shops.includes(side); };
setFits((p) => (live.value ? !/^\/(signup|login)$/.test(p) : live.who ? p === '/signup' : /^\/(signup|login)$/.test(p)));

function page(path: string) {
  const [, first, id] = path.split('/').map(decodeURIComponent);
  switch (first) {
    case '': case 'today': return <Today />;
    case 'orders': return id ? <OrderPage key={id} id={id} /> : <Orders />;
    case 'items': return id === 'new' ? (isFood() ? <MenuPage /> : <ItemPage key="new" />) : id ? <ItemPage key={id} id={id} /> : <Items />;
    case 'messages': return <Messages id={id} />;
    case 'sales': return <Sales />;
    case 'shop': return <MyShop />;
    case 'verify': return <Verify />;
    case 'settings': return <Settings />;
    case 'help': return <HelpChat back="/settings" onRead={() => live.pull()} />;
    default: return <><Head title="Page not found" /><div class="page"><Empty title="There’s nothing here" icon="se" action={<a class="btn" href="/today">Go to Today</a>}>The address may be wrong, or the page has moved.</Empty></div></>;
  }
}

/** Orders and messages that wait for an answer. */
const waitingIn = (s: State) => s.orders.filter((o) => !o.cancelled && !o.stage && (!o.waitDay || o.accepted)).length + s.chats.reduce((n, c) => n + c.unread, 0);
/** The Marketplace and Food, side by side. It stays on the same page of the other shop. */
function Sides({ path }: { path: string }) {
  const at = now().shop.side, page = tabs.find(([p]) => path.startsWith(p))?.[0] ?? '/today';
  return (
    <nav class="counters" aria-label="Your shops">
      {([['market', 'Marketplace', 'shop'], ['food', 'Food', 'pot']] as const).map(([side, name, icon]) => {
        const has = side === at || live.also?.shop.side === side, paused = live.who!.paused.includes(side), n = !has || side === at ? 0 : waitingIn(live.also!);
        const inside = <><Ic name={icon} size={20} />{name}{n > 0 && <b class="dot">{n}<span class="sr"> new</span></b>}{!has && !paused && <Ic name="plus" size={17} />}</>;
        if (paused) return <button key={side} type="button" onClick={() => toast(`Your ${side === 'food' ? 'kitchen' : 'shop'} is paused. Reply to our last email so we can sort it out.`)}>{inside}</button>;
        return <a key={side} href={has ? `${page}?side=${side}` : `/signup?side=${side}`} aria-current={side === at ? 'true' : undefined} aria-label={has ? undefined : side === 'food' ? 'Open a kitchen in Food' : 'Open a shop in the Marketplace'}>{inside}</a>;
      })}
    </nav>
  );
}
/** Where an address is about the other shop: it says so, or it's one of its orders, items or chats. */
function other(path: string): boolean {
  const said = new URLSearchParams(location.search).get('side'), [, what, id] = path.split('/'), a = live.also, v = live.value;
  if (!a || !v) return false;
  if (isSide(said)) return said === a.shop.side;
  const has = (s: State) => (what === 'orders' ? s.orders : what === 'items' ? s.items : what === 'messages' ? s.chats : []).some((x) => x.id === decodeURIComponent(id));
  return !!id && !has(v) && has(a);
}

function App() {
  useShared();
  const path = usePath(), adding = path === '/signup' && !!live.value && more(), out = !adding && (path === '/signup' || path === '/login'), { phase, who, value } = live;
  useEffect(() => {
    if (phase !== 'ready') return;
    if (value && out) go('/today', { replace: true, force: true });
    else if (!who && !out) go(`/login`, { replace: true, force: true });
    else if (who && !value) go(`/signup${path === '/signup' ? location.search : ''}`, { replace: true, force: true });
  }, [phase, path, !!who, !!value, out]);
  // An address can be about their other shop.
  const turn = phase === 'ready' && !out && !adding && other(path), said = phase === 'ready' && !!value && !out && !adding && /[?&]side=/.test(location.search);
  useLayoutEffect(() => { if (turn) turnTo(live.also!.shop.side); if (said) go(path, { replace: true, force: true }); }, [turn, said]);
  // Someone who is still signing up picks their side, so that page does this for itself.
  useLayoutEffect(() => {
    if (phase !== 'ready') return;
    const side = value ? value.shop.side : 'market';
    if (path !== '/signup' || out) wear(side);
  }, [phase, value?.shop.side, path === '/signup', out]);
  if (who?.closing) return <AppFrame><Leaving who={who} /></AppFrame>;
  if (phase !== 'ready') return <Waiting phase={phase} why={live.why} retry={() => live.start()} />;
  if (who && !who.agreed) return <AppFrame><Terms /></AppFrame>;
  if (!value || adding) return <AppFrame>{path === '/signup' ? <SignUp /> : path === '/login' ? <LogIn /> : null}</AppFrame>;
  if (out || turn) return null;
  const waiting = (p: string) => (p === '/orders' ? toStart().filter((o) => !o.waitDay || o.accepted).length : p === '/messages' ? unread() : p === '/items' ? now().items.filter((i) => i.status === 'fix').length : 0);
  const on = (p: string) => path === p || path.startsWith(`${p}/`) || (p === '/shop' && (path === '/verify' || path === '/settings' || path === '/help')) || (p === '/today' && path === '/');
  return (
    <AppFrame name={isFood() ? 'Your kitchen' : 'Your shop'} home="/today" brand={<>{now().shop.name}{now().check.stage === 3 && <Badge size={18} />}</>} title={now().shop.name} path={path}
      deep={/^\/(items|messages)\/.|^\/(verify|settings|help)$/.test(path)} cut={live.cut} sides={<Sides path={path} />} tabs={tabs.map(([href, label, icon]) => ({ href, label: !isFood() ? label : href === '/items' ? 'Menu' : href === '/shop' ? 'My kitchen' : label, icon, dot: waiting(href), on: on(href), wide: href === '/sales' }))}><Fragment key={now().shop.side}>{page(path)}</Fragment><Tour name="shop" food={isFood()} some={now().items.length > 0} /></AppFrame>
  );
}

startApp(live);
render(<App />, document.getElementById('app')!);
