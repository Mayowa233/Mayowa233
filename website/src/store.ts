/** What the seller app knows, and everything a seller can do. The server decides; this keeps a copy to draw. */
import { get, Live, post, standAt, type User, type Who } from './api';
import type { Side } from './art';
import { dayOf, first, toast, total } from './words';
export * from './words';

export type ItemStatus = 'checking' | 'live' | 'fix' | 'refused' | 'hidden';
export interface Stock { label: string; left: number }
export interface Item {
  id: string; name: string; kind: string; price: number; was: number | null; about: string;
  used: boolean; sealed: boolean; /** Too big for a bike, so the seller delivers it or the buyer picks it up. */ large: boolean; photos: string[]; /** The first photo, or our drawing for a dish without one. */ pic: string; stock: Stock[]; status: ItemStatus; note: string | null;
  /** Passed a check, so hiding and showing it needs no new one. */
  passed: boolean; sent: number;
}
export interface Line { item: string; name: string; photo: string; option: string; /** What the buyer paid for one, and what the seller gets for it. */ price: number; gets: number; qty: number }
export interface Driver { name: string; phone: string; vehicle: string; plate: string; face: string }
export interface Order {
  id: string; buyer: string; way: 'delivery' | 'pickup' | 'seller'; place: string; phone: string | null; lines: Line[]; paid: boolean; stage: 0 | 1 | 2 | 3;
  cancelled: string | null; at: number; note: string | null; video: string;
  /** How well the video matches the listing, out of 100, whether that's still being worked out, and what our checks noticed. */
  score: number | null; checking: boolean; look: string[];
  test: boolean; problem: string | null; driver: Driver | null;
  /** When it has to be filmed by, why it's coming back, and what the buyer said after getting it. */
  filmBy: number; back: string | null; report: string | null; pay: number;
  /** The shop brings it instead of a biker, and what the buyer paid for that. */
  self: boolean; trip: number;
  /** When the seller accepted it, or until when they can answer. And the day they said they'd have it, and whether the buyer said yes to that. */
  accepted: number; answerBy: number; waitDay: number; waitOk: boolean;
  /** When the money can be sent, and when it was. */
  dueAt: number; settledAt: number;
}
export interface Message { me: boolean; text: string; auto: boolean; at: number }
export interface Chat { id: string; buyer: string; item: string | null; order: string | null; unread: number; messages: Message[] }
/** days is how it reads, and on has them as numbers, where 1 is Monday. set is false until the seller has chosen. */
export interface Hours { days: string; on: number[]; opens: string; closes: string; set: boolean }
export interface Shop { name: string; side: Side; /** Their own picture, or nothing for our drawing. */ photo: string; kind: string; area: string; about: string; hours: Hours; /** False when the seller closed it themselves. */ open: boolean; /** Whether buyers can order right now. */ now: { open: boolean; opensAt: number; closesAt: number }; pickup: boolean }
export interface Bank { bank: string; number: string; name: string }
/** 0 not asked, 1 sent, 2 details fine and visit booked, 3 verified. */
export interface Check { stage: 0 | 1 | 2 | 3; note: string; address: string; landmark: string; id: string; day: string; time: string }
export interface State { user: User; /** Answers from the Malete team they haven't read. */ help: number; shop: Shop; items: Item[]; orders: Order[]; chats: Chat[]; days: number[]; /** Percent added to each price. */ fee: number; /** The most days a seller can ask a buyer to wait. */ most: number; ai: boolean; check: Check; bank: Bank | null }

// ——— Stock is typed quickly, so it shows at once and is sent when the tapping stops
const typing = new Map<string, { stock: Stock[]; timer: number }>();
const keepTyping = (s: State): State => (typing.size ? { ...s, items: s.items.map((i) => (typing.has(i.id) ? { ...i, stock: typing.get(i.id)!.stock } : i)) } : s);

// ——— Someone can have a shop in the Marketplace and a kitchen in Food
let side: Side = 'market';
export const isSide = (s: string | null): s is Side => s === 'market' || s === 'food';
const stand = (to: Side) => {
  side = to;
  standAt(to);
  try { if (to === 'food') localStorage.setItem('malete-side', to); else localStorage.removeItem('malete-side'); } catch { /* Private browsing. */ }
};
const remembered = () => { try { return localStorage.getItem('malete-side'); } catch { return null; } };
/** The one in the address, the one they used last, or the only one that's open. */
function choose(w: Who) {
  const open = w.shops.filter((s) => !w.paused.includes(s)).filter(isSide), said = [new URLSearchParams(location.search).get('side'), remembered(), 'market'];
  const to = said.find((s) => open.some((o) => o === s)) ?? open[0] ?? w.shops[0];
  if (isSide(to)) stand(to);
}
/** The shop they're looking at comes first, even in an answer from before they turned to it. */
function sort(s: State, also: State | null): [State, State | null] {
  if (also && s.shop.side !== side) [s, also] = [also, s];
  if (s.shop.side !== side) stand(s.shop.side);
  return [keepTyping(s), also && keepTyping(also)];
}
export const live = new Live<State>('seller/state', (w) => w.shop, 20000, sort, choose);
/** Turns to their other shop. */
export function turnTo(to: Side) {
  if (live.value?.shop.side === to || live.also?.shop.side !== to) return;
  stand(to);
  live.swap();
}
/** Only read while someone with a shop is logged in. */
export const now = () => live.value!;
const act = (at: string, body?: object) => live.post(`seller/${at}`, body);

/** Kitchens cook dishes, and shops sell items. */
export const isFood = () => now().shop.side === 'food';
export const thing = () => (isFood() ? 'dish' : 'item');
export const things = () => (isFood() ? 'dishes' : 'items');

export async function openShop(shop: { name: string; side: Side; kind: string; area: string; phone: string; on: number[]; opens: string; closes: string }) { stand(shop.side); await act('shop', { ...shop, agree: true }); live.who!.shop = true; }
export const saveShop = (s: Shop) => act('shop', { ...s, ...s.hours });
export const setPicture = (photo: string) => act('photo', { photo });
export const setOpen = (open: boolean) => { live.edit((s) => { s.shop.open = open; if (!open) s.shop.now.open = false; }); return act('open', { open }); };

// ——— Items
export const left = (i: { stock: Stock[] }) => i.stock.reduce((n, s) => n + s.left, 0);
export const itemBy = (id?: string | null) => now().items.find((i) => i.id === id);
/** Something to ask the seller before an item is saved. */
export interface Ask { about: 'large' | 'problems'; list: string[] }
export const saveItem = (d: object): Promise<{ how: 'checking' | 'saved'; ask?: Ask }> => act('item', d);
/** Our drawing for each part of a menu. */
export const drawn = (kind: string) => `/img/dish-${kind.toLowerCase()}.webp`;
export const showItem = (id: string, show: boolean) => act('item/show', { id, show });
function sendStock(id: string) {
  const t = typing.get(id);
  if (!t) return;
  clearTimeout(t.timer);
  typing.delete(id);
  act('item/stock', { id, stock: t.stock }).catch((e) => { toast(e.message); live.pull().catch(() => {}); });
}
export function setStock(id: string, at: number, n: number) {
  live.edit((s) => { s.items.find((i) => i.id === id)!.stock[at].left = Math.max(0, Math.min(999, n)); });
  clearTimeout(typing.get(id)?.timer);
  typing.set(id, { stock: itemBy(id)!.stock, timer: setTimeout(() => sendStock(id), 700) as unknown as number });
}
addEventListener('pagehide', () => [...typing.keys()].forEach(sendStock));
export async function removeItem(i: Item) {
  await act('item/remove', { id: i.id });
  toast(`${i.name} deleted`, () => { act('item/remove', { id: i.id, undo: true }).catch((e) => toast(e.message)); });
}

// ——— Orders
export const isOpen = (o: Order) => !o.cancelled && o.stage < 3;
/** The steps of an order, and how far it is. */
export const stages = (o: Order): { names: string[]; at: number } => ({
  names: ['New', isFood() ? 'Cooking' : 'Accepted', ...{ pickup: ['Ready', 'Collected'], seller: ['Arrange it', 'Received'], delivery: ['On its way', 'Delivered'] }[o.way]],
  at: o.stage > 1 ? o.stage : o.accepted ? 1 : 0,
});
/** What an order is waiting for, in the seller's words. */
export function orderSays(o: Order): string {
  if (o.cancelled) return 'Cancelled';
  if (!o.stage) return isFood() ? (o.accepted ? 'Cook it' : 'Accept it') : o.video ? 'Accept it' : o.waitDay && !o.accepted ? `You’ll have it ${dayOf(o.waitDay)}` : 'Record it';
  if (o.self && o.stage < 3) return o.stage === 1 ? (isFood() ? 'Cook it' : `Take it to ${o.buyer}`) : `On your way to ${o.buyer}`;
  if (o.stage === 1) return o.driver ? `${first(o.driver.name)} is coming` : 'Finding a biker';
  if (o.back) return 'Coming back to you';
  return { pickup: ['Ready to collect', 'Collected'], seller: ['Agree on delivery', 'With the buyer'], delivery: ['With the biker', 'Delivered'] }[o.way][o.stage - 2];
}
export const accept = (id: string, self = false) => act('order/accept', { id, self });
/** The shop takes it to the buyer, or a biker does after all. */
export const bringIt = (id: string) => act('order/bring', { id });
export const sendBiker = (id: string) => act('order/biker', { id });
export const setOff = (id: string) => act('order/leave', { id });
/** Asks the buyer to wait. They can say yes, or cancel. */
export const haveItIn = (id: string, days: number) => act('order/days', { id, days });
/** Food that the buyer comes for. */
export const foodReady = (id: string) => act('order/ready', { id });
export const gotBack = (id: string) => act('order/returned', { id });
export const handOver = (id: string, code: string) => act('order/hand', { id, code });
export const untaken = (id: string, why: string) => act('order/untaken', { id, why });
export const cancelOrder = (id: string, why: string) => act('order/cancel', { id, why });

// ——— Messages
export const send = async (id: string, text: string): Promise<boolean> => (await act('chat/send', { id, text })).hid;
export const read = (id: string) => { if (now().chats.find((c) => c.id === id)?.unread) { live.edit((s) => { s.chats.find((c) => c.id === id)!.unread = 0; }); act('chat/read', { id }).catch(() => {}); } };
export const chatFor = async (o: Order): Promise<string> => (await act('chat/start', { id: o.id })).chat;

// ——— Badge and account
export const askBadge = (d: object) => act('badge', d);
export const withdrawBadge = () => act('badge/withdraw');
export const saveAccount = async (d: object) => { await post('account', { ...d, for: 'seller' }); await live.pull(); };
export const refresh = async () => { live.who = (await get('me')).who; choose(live.who!); await live.pull(); };

// ——— Counts and to-dos
export const unread = () => now().chats.reduce((n, c) => n + c.unread, 0);
/** Orders that wait for the seller, with the most urgent first. */
export const toStart = () => now().orders.filter((o) => !o.cancelled && !o.stage).sort((a, b) => (a.accepted ? a.filmBy : a.answerBy) - (b.accepted ? b.filmBy : b.answerBy));
/** Money for delivered orders that hasn't been sent yet: still in its first day, ready, or held because of a report. */
export function owed() {
  const sold = now().orders.filter((o) => !o.test && !o.settledAt), done = sold.filter((o) => !o.cancelled && o.stage === 3), sum = (l: Order[]) => l.reduce((n, o) => n + total(o), 0);
  const trips = sold.filter((o) => o.cancelled && (o.stage === 3 || o.back === 'It’s the wrong item' || o.back === 'It’s damaged')).reduce((n, o) => n + o.pay, 0);
  return { waiting: sum(done.filter((o) => !o.report && o.dueAt > Date.now())), ready: Math.max(0, sum(done.filter((o) => !o.report && o.dueAt <= Date.now())) - trips), held: sum(done.filter((o) => o.report)), trips };
}
