/** The admin dashboard: sales and sums, orders, items, shops, customers, bikers, money and emails. */
import './old';
import { render } from 'preact';
import { useEffect, useState } from 'preact/hooks';
import { Enter, Join, LogIn } from './account';
import { AskPage, Asks } from './admin/help';
import { Early } from './admin/early';
import { MoneyPage } from './admin/money';
import { Emails } from './admin/emails';
import { doubt, OrderPage, Orders } from './admin/orders';
import { Overview } from './admin/overview';
import { boss, HOME, live, now } from './admin/parts';
import { Points, Reviews } from './admin/points';
import { People, PersonPage } from './admin/people';
import { More, Settings, Team } from './admin/settings';
import { DriverPage, Drivers, Items, OnSale, Review, ShopPage, Shops } from './admin/shops';
import { post, useBusy, type Who } from './api';
import { AppFrame, startApp, type Tab } from './frame';
import type { IconName } from './icons';
import { go, setFits, setInside, usePath } from './router';
import { ShopFront, Waiting } from './ui';
import { toast, useShared } from './words';

setInside((p) => p === HOME || p.startsWith(`${HOME}/`));
setFits((p) => !!live.value || p === HOME || p === `${HOME}/join`);

// ——— Getting in

async function welcome(w: Who) {
  live.who = w;
  if (w.team) { await live.pull(); go(HOME, { replace: true, force: true }); } else { toast('That account isn’t on the Malete team. Ask someone on the team to invite you.'); }
}
function Invited() {
  const [key] = useState(() => new URLSearchParams(location.search).get('key') ?? ''), { who } = live, [busy, run] = useBusy();
  if (who) return <div class="form"><h1>Join the team</h1><p class="lead">You’re logged in as {who.user.name}. Use this account for the Malete team?</p><button class="btn" disabled={busy} onClick={() => run(async () => welcome((await post('team/join', { key })).who))}>Join with this account</button><button class="btn soft" onClick={() => live.logOut()}>Use another account</button></div>;
  return <Join title="Join the Malete team" lead="Make your account. You’ll use it to check items, shops and bikers." at="team/join" extra={{ key }} onWho={welcome} />;
}

// ——— The menu

interface Page { at: string; label: string; icon: IconName; dot?: () => number; /** Only managers see it. */ money?: boolean; /** One of the few at the bottom of a phone. */ main?: boolean; also?: string[] }
const pages: Page[] = [
  { at: '', label: 'Overview', icon: 'chart', money: true, main: true },
  { at: 'early', label: 'Early access', icon: 'send', money: true },
  { at: 'orders', label: 'Orders', icon: 'bag', main: true, dot: () => now().orders.filter((o) => (o.problem || o.report || doubt(o)) && !o.cancelled).length },
  { at: 'items', label: 'Items', icon: 'tag', main: true, dot: () => now().items.length, also: ['live'] },
  { at: 'shops', label: 'Shops', icon: 'shop', main: true, dot: () => now().shops.filter((s) => s.badge === 1).length },
  { at: 'people', label: 'Customers', icon: 'people', money: true },
  { at: 'help', label: 'Help', icon: 'msg', dot: () => now().help },
  { at: 'reviews', label: 'Reviews', icon: 'heart' },
  { at: 'points', label: 'Points', icon: 'star' },
  { at: 'drivers', label: 'Bikers', icon: 'truck', dot: () => now().drivers.filter((d) => d.status === 'waiting').length },
  { at: 'money', label: 'Money', icon: 'bank', money: true, dot: () => { const m = now().money; return m.pays.filter((p) => p.status === 'said').length + m.cashouts.length + m.pay.length + m.refund.length + m.drivers.length; } },
  { at: 'emails', label: 'Emails', icon: 'mail', money: true },
  { at: 'team', label: 'Team', icon: 'shield', money: true },
  { at: 'settings', label: 'Settings', icon: 'gear', },
];

function App() {
  useShared();
  const path = usePath(), { phase, value } = live, join = path === `${HOME}/join`;
  useEffect(() => { if (phase === 'ready' && !value && !join && path !== HOME) go(HOME, { replace: true, force: true }); }, [phase, path, !!value]);
  if (phase !== 'ready') return <Waiting phase={phase} why={live.why} retry={() => live.start()} />;
  if (!value) return <AppFrame><Enter scene={<ShopFront name="Malete" />}>{join ? <Invited /> : <LogIn title="Malete admin" google={false} onWho={welcome} />}</Enter></AppFrame>;
  const mine = pages.filter((p) => boss() || !p.money), [, , asked = '', id] = path.split('/').map(decodeURIComponent), sub = asked || (boss() ? '' : 'items');
  const shut = !mine.some((p) => p.at === sub || p.also?.includes(sub)) && sub !== 'more', at = shut ? mine[0].at : sub;
  const one = id && !shut ? id : '';
  const page = {
    '': () => <Overview />, orders: () => (one ? <OrderPage key={one} id={one} /> : <Orders />), items: () => (one ? <Review key={one} id={one} /> : <Items />), live: () => <OnSale />,
    shops: () => (one ? <ShopPage key={one} id={one} /> : <Shops />), people: () => (one ? <PersonPage key={one} id={one} /> : <People />), drivers: () => (one ? <DriverPage key={one} id={one} /> : <Drivers />),
    help: () => (one ? <AskPage key={one} id={one} /> : <Asks />), reviews: () => <Reviews />, points: () => <Points />, money: () => <MoneyPage />, early: () => <Early />, emails: () => <Emails key={location.search} />, team: () => <Team />, settings: () => <Settings />,
    more: () => <More pages={tabs.filter((t) => t.wide)} />,
  }[at]!;
  const tabs: Tab[] = mine.map((p) => ({ href: p.at ? `${HOME}/${p.at}` : HOME, label: p.label, icon: p.icon, dot: p.dot?.() ?? 0, on: p.at === at || !!p.also?.includes(at), wide: !p.main }));
  const rest = tabs.filter((t) => t.wide);
  return <AppFrame name="Malete admin" home={HOME} brand="Malete admin" title="Malete admin" path={path} cut={live.cut} deep={!!one} tabs={[...tabs, { href: `${HOME}/more`, label: 'More', icon: 'list', dot: rest.reduce((a, t) => a + t.dot, 0), on: at === 'more' || rest.some((t) => t.on), phone: true }]}>{page()}</AppFrame>;
}

startApp(live);
render(<App />, document.getElementById('app')!);
