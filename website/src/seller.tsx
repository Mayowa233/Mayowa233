import './old';
import { render } from 'preact';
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
import { isFood, live, now, toStart, unread, useShared } from './store';
import { Badge, Empty, Head, Waiting } from './ui';

const tabs: [string, string, IconName][] = [['/today', 'Today', 'home'], ['/orders', 'Orders', 'bag'], ['/items', 'Items', 'tag'], ['/messages', 'Messages', 'msg'], ['/sales', 'Sales', 'sales'], ['/shop', 'My shop', 'shop']];
setInside((p) => p !== '/' && !/^\/(vis-ghf1|drive|privacy|terms|delete-account|media|private|api)(\/|$)/.test(p));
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

function App() {
  useShared();
  const path = usePath(), out = path === '/signup' || path === '/login', { phase, who, value } = live;
  useEffect(() => {
    if (phase !== 'ready') return;
    if (value && out) go('/today', { replace: true, force: true });
    else if (!who && !out) go(`/login`, { replace: true, force: true });
    else if (who && !value) go(`/signup${path === '/signup' ? location.search : ''}`, { replace: true, force: true });
  }, [phase, path, !!who, !!value]);
  // Someone who is still signing up picks their side, so that page does this for itself.
  useLayoutEffect(() => {
    if (phase !== 'ready') return;
    const side = value ? value.shop.side : 'market';
    if (path !== '/signup' || value) wear(side);
    try { if (side === 'food') localStorage.setItem('malete-side', side); else localStorage.removeItem('malete-side'); } catch { /* Private browsing. */ }
  }, [phase, value?.shop.side, path === '/signup']);
  if (who?.closing) return <AppFrame><Leaving who={who} /></AppFrame>;
  if (phase !== 'ready') return <Waiting phase={phase} why={live.why} retry={() => live.start()} />;
  if (who && !who.agreed) return <AppFrame><Terms /></AppFrame>;
  if (!value) return <AppFrame>{path === '/signup' ? <SignUp /> : path === '/login' ? <LogIn /> : null}</AppFrame>;
  if (out) return null;
  const waiting = (p: string) => (p === '/orders' ? toStart().filter((o) => !o.waitDay || o.accepted).length : p === '/messages' ? unread() : p === '/items' ? now().items.filter((i) => i.status === 'fix').length : 0);
  const on = (p: string) => path === p || path.startsWith(`${p}/`) || (p === '/shop' && (path === '/verify' || path === '/settings' || path === '/help')) || (p === '/today' && path === '/');
  return (
    <AppFrame name={isFood() ? 'Your kitchen' : 'Your shop'} home="/today" brand={<>{now().shop.name}{now().check.stage === 3 && <Badge size={18} />}</>} title={now().shop.name} path={path}
      deep={/^\/(items|messages)\/.|^\/(verify|settings|help)$/.test(path)} cut={live.cut} tabs={tabs.map(([href, label, icon]) => ({ href, label: !isFood() ? label : href === '/items' ? 'Menu' : href === '/shop' ? 'My kitchen' : label, icon, dot: waiting(href), on: on(href), wide: href === '/sales' }))}>{page(path)}<Tour name="shop" who={now().user.name} food={isFood()} some={now().items.length > 0} /></AppFrame>
  );
}

startApp(live);
render(<App />, document.getElementById('app')!);
