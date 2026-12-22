/**
 * Everything the seller app knows and can change. There is no server yet: it is kept in this
 * browser, and the shop called "Fola Wears" is a sample. A server would replace the functions here.
 */
import { useEffect, useState } from 'preact/hooks';

export type ItemStatus = 'checking' | 'live' | 'fix' | 'hidden';
export interface Stock { label: string; left: number }
export interface Item {
  id: string; name: string; kind: string; price: number; was?: number; about: string;
  used: boolean; photos: string[]; stock: Stock[]; status: ItemStatus; note?: string;
  /** Passed a check at least once, so hiding and showing it needs no new one. */
  passed: boolean;
}
export interface Line { item: string; name: string; photo: string; option: string; price: number; qty: number }
export interface Order {
  id: string; buyer: string; way: 'delivery' | 'pickup'; place: string; lines: Line[];
  paid: boolean; stage: 0 | 1 | 2 | 3; cancelled?: string; at: number; due: string; code: string; note?: string;
}
export interface Message { me: boolean; text: string; at: number; hid?: boolean }
export interface Chat { id: string; buyer: string; item?: string; order?: string; unread: number; messages: Message[] }
export interface Hours { days: string; opens: string; closes: string }
export interface Shop { name: string; kind: string; area: string; about: string; hours: Hours; open: boolean; pickup: boolean }
export interface User { name: string; phone: string }
export interface Bank { bank: string; number: string; name: string }
/** 0 not asked, 1 sent, 2 details fine and visit booked, 3 verified. */
export interface Check { stage: 0 | 1 | 2 | 3; address: string; landmark: string; id: string; day: string; time: string; files: string[] }
export interface State {
  user: User | null; shop: Shop; items: Item[]; orders: Order[]; chats: Chat[]; days: number[];
  check: Check; bank: Bank | null; next: number;
}

const KEY = 'malete.sellers.v1';
const HOUR = 36e5, DAY = 24 * HOUR;

export const emptyShop = (): Shop => ({
  name: '', kind: 'Clothes', area: '', about: '', open: true, pickup: true,
  hours: { days: 'Monday to Saturday', opens: '9 am', closes: '6 pm' },
});
const blank = (): State => ({
  user: null, shop: emptyShop(), items: [], orders: [], chats: [], days: [0, 0, 0, 0, 0, 0, 0], bank: null, next: 1,
  check: { stage: 0, address: '', landmark: '', id: '', day: '', time: '', files: [] },
});

const pic = (n: string) => `/img/${n}.webp`;
const sizes = (from: number, left: number[]): Stock[] => left.map((l, i) => ({ label: String(from + i), left: l }));

/** The sample shop: the same one buyers see in the app. */
function sample(): State {
  const now = Date.now();
  const item = (id: string, name: string, kind: string, price: number, photos: string[], stock: Stock[], about: string, more: Partial<Item> = {}): Item =>
    ({ id, name, kind, price, photos: photos.map(pic), stock, about, used: false, status: 'live', passed: true, ...more });
  const line = (item: string, name: string, photo: string, option: string, price: number, qty = 1): Line =>
    ({ item, name, photo: pic(photo), option, price, qty });
  return {
    ...blank(),
    user: { name: 'Fola Adeyemi', phone: '0803 000 0010' },
    shop: {
      name: 'Fola Wears', kind: 'Clothes', area: 'Near the school gate', open: true, pickup: true,
      about: 'We sell everyday clothes and canvas shoes for students. Come and try your size in the shop, or order and pick up the same day.',
      hours: { days: 'Monday to Saturday', opens: '9 am', closes: '7 pm' },
    },
    items: [
      item('slip', 'Splash slip-ons', 'Shoes', 9500, ['slip-y3', 'slip-y1', 'slip-y2', 'slip-y4'], sizes(39, [4, 2, 3, 5, 2, 0, 1]), 'Light canvas slip-ons with a padded heel and a rubber sole that doesn’t slip on tiles. Easy to put on, easy to wash. They fit true to size.'),
      item('stitch', 'Stitched slip-ons', 'Shoes', 10000, ['white'], sizes(37, [2, 3, 1, 4, 2, 2]), 'White canvas slip-ons with coloured stitching across the front.'),
      item('hoodo', 'Pullover hoodie', 'Clothes', 14000, ['hood-o'], [{ label: 'M', left: 3 }, { label: 'L', left: 0 }, { label: 'XL', left: 2 }], 'A warm cotton hoodie with a front pocket and a soft lining.'),
      item('teal', 'Teal T-shirt', 'Clothes', 5500, ['tealtee'], [{ label: 'M', left: 0 }, { label: 'L', left: 0 }], 'A plain cotton T-shirt that keeps its colour in the wash.'),
      item('redtee', 'Red T-shirt', 'Clothes', 5500, ['redtee'], [{ label: 'M', left: 6 }, { label: 'L', left: 4 }, { label: 'XL', left: 3 }], 'A plain cotton T-shirt that keeps its colour in the wash.', { status: 'checking', passed: false }),
      item('hat', 'Straw sun hat', 'Accessories', 6500, ['hat'], [{ label: '', left: 5 }], 'A wide straw hat.', { status: 'fix', passed: false, note: 'Please add how wide the hat is, so buyers know if it will fit them.' }),
      item('polo', 'White polo shirt', 'Clothes', 7000, ['polo-w'], [{ label: 'M', left: 2 }, { label: 'L', left: 1 }], 'A white polo shirt with a neat collar.', { status: 'hidden' }),
    ],
    orders: [
      { id: 'MM-20431', buyer: 'Aisha', way: 'delivery', place: 'Unity Hostel', lines: [line('slip', 'Splash slip-ons', 'slip-b3', 'Blue, size 41', 9500)], paid: true, stage: 0, at: now - .4 * HOUR, due: 'Pack by 3 pm', code: '', note: 'Please call when you reach the gate.' },
      { id: 'MM-20428', buyer: 'Tunde', way: 'pickup', place: 'Collecting from your shop', lines: [line('hoodo', 'Pullover hoodie', 'hood-o', 'Orange, size M', 14000), line('redtee', 'Red T-shirt', 'redtee', 'Size L', 5500, 2)], paid: true, stage: 0, at: now - 1.6 * HOUR, due: 'Pack by 2 pm', code: '7350' },
      { id: 'MM-20419', buyer: 'Blessing', way: 'pickup', place: 'Collecting from your shop', lines: [line('stitch', 'Stitched slip-ons', 'white', 'White, size 39', 10000)], paid: false, stage: 2, at: now - 5 * HOUR, due: 'Collecting today', code: '4821' },
      { id: 'MM-20415', buyer: 'Seyi', way: 'delivery', place: 'Post Office road', lines: [line('slip', 'Splash slip-ons', 'slip-g3', 'Green, size 43', 9500)], paid: true, stage: 2, at: now - 7 * HOUR, due: 'With the rider', code: '' },
      { id: 'MM-20402', buyer: 'Chioma', way: 'delivery', place: 'Unity Hostel', lines: [line('slip', 'Splash slip-ons', 'slip-y3', 'Yellow, size 40', 9500)], paid: true, stage: 3, at: now - 1.1 * DAY, due: '', code: '' },
      { id: 'MM-20397', buyer: 'Ibrahim', way: 'pickup', place: 'Collected from your shop', lines: [line('hoodo', 'Pullover hoodie', 'hood-o', 'Orange, size L', 14000)], paid: true, stage: 3, at: now - 2.2 * DAY, due: '', code: '1964' },
      { id: 'MM-20380', buyer: 'Mary', way: 'delivery', place: 'Unity Hostel', lines: [line('teal', 'Teal T-shirt', 'tealtee', 'Size M', 5500)], paid: true, stage: 0, cancelled: 'The buyer cancelled this order.', at: now - 3 * DAY, due: '', code: '' },
    ],
    chats: [
      { id: 'c1', buyer: 'Aisha', item: 'slip', unread: 2, messages: [
        { me: false, text: 'Hello, do you have the blue one in size 41?', at: now - DAY }, { me: true, text: 'Yes, we have 3 pairs left in 41.', at: now - DAY + .3 * HOUR },
        { me: false, text: 'I’ve ordered it. Will it come today?', at: now - .3 * HOUR }, { me: false, text: 'I have class until 2', at: now - .28 * HOUR } ] },
      { id: 'c2', buyer: 'Blessing', order: 'MM-20419', unread: 1, messages: [{ me: true, text: 'Your slip-ons are ready to collect.', at: now - 3 * HOUR }, { me: false, text: 'Thank you. What time do you close?', at: now - 1.2 * HOUR }] },
      { id: 'c3', buyer: 'Daniel', item: 'hoodo', unread: 0, messages: [{ me: false, text: 'When will size L be back?', at: now - 2 * DAY }, { me: true, text: 'We should have it again on Friday.', at: now - 2 * DAY + HOUR }] },
    ],
    days: [19000, 9500, 28500, 14000, 33500, 24000, 34500],
    next: 1,
  };
}

function load(): State {
  try {
    const saved = JSON.parse(localStorage.getItem(KEY) ?? 'null');
    if (saved && Array.isArray(saved.items) && Array.isArray(saved.orders) && saved.shop?.hours && saved.check) return { ...blank(), ...saved };
  } catch { /* Damaged or blocked: start again. */ }
  return blank();
}

export let state = load();
const listeners = new Set<() => void>();

/** Changes the state, remembers it, and redraws. */
export function change(edit: (s: State) => void) {
  const next = structuredClone(state);
  edit(next);
  state = next;
  try {
    localStorage.setItem(KEY, JSON.stringify(state));
  } catch {
    toast('This browser is full, so this may be forgotten when you close it.');
  }
  listeners.forEach((l) => l());
}

export function useStore() {
  const [, redraw] = useState({});
  useEffect(() => {
    const l = () => redraw({});
    listeners.add(l);
    l(); // A page inside may have changed something before this started listening.
    return () => void listeners.delete(l);
  }, []);
  return state;
}

// ——— Short messages at the bottom of the screen

export interface Toast { text: string; undo?: () => void }
export let toastNow: Toast | null = null;
let timer = 0;
export function toast(text: string, undo?: () => void) {
  toastNow = { text, undo };
  clearTimeout(timer);
  timer = setTimeout(hideToast, undo ? 6000 : 3500) as unknown as number;
  listeners.forEach((l) => l());
}
export function hideToast() {
  toastNow = null;
  listeners.forEach((l) => l());
}

// ——— Account

export const openSample = () => change((s) => Object.assign(s, sample()));
export const openShop = (user: User, shop: Shop) => change((s) => Object.assign(s, blank(), { user, shop }));
/** The shop stays on this phone, so logging in again finds it. */
const KNOWN = 'malete.sellers.known';
export function logOut() {
  try { localStorage.setItem(KNOWN, JSON.stringify(state)); } catch { /* Nothing to do. */ }
  change((s) => Object.assign(s, blank()));
}
export function logIn(phone: string): boolean {
  try {
    const known = JSON.parse(localStorage.getItem(KNOWN) ?? 'null') as State | null;
    if (known?.user && digits(known.user.phone) === digits(phone)) {
      change((s) => Object.assign(s, known));
      return true;
    }
  } catch { /* Not known. */ }
  return false;
}

// ——— Items

export const left = (i: Item) => i.stock.reduce((n, s) => n + s.left, 0);
export const itemBy = (id?: string) => state.items.find((i) => i.id === id);

/** New photos and words are checked again. A new price or stock count isn't. */
export function saveItem(draft: Item): 'checking' | 'saved' {
  const old = itemBy(draft.id);
  const same = old?.status !== 'fix' && old?.passed &&
    (['name', 'kind', 'about', 'used'] as const).every((k) => old[k] === draft[k]) && old.photos.join() === draft.photos.join();
  change((s) => {
    const item: Item = { ...draft, note: undefined };
    if (!same) Object.assign(item, { status: 'checking', passed: false });
    const at = s.items.findIndex((i) => i.id === item.id);
    if (at < 0) s.items.unshift(item);
    else s.items[at] = item;
  });
  return same ? 'saved' : 'checking';
}
export const newId = () => `n${Date.now().toString(36)}${state.next}`;
export const setStatus = (id: string, status: ItemStatus) => change((s) => { s.items.find((i) => i.id === id)!.status = status; });
export const setStock = (id: string, at: number, n: number) =>
  change((s) => { s.items.find((i) => i.id === id)!.stock[at].left = Math.max(0, Math.min(999, n)); });
export function removeItem(id: string) {
  const at = state.items.findIndex((i) => i.id === id), item = state.items[at];
  change((s) => void s.items.splice(at, 1));
  toast(`${item.name} deleted`, () => change((s) => void s.items.splice(at, 0, item)));
}

// ——— Orders

export const total = (o: Order) => o.lines.reduce((n, l) => n + l.price * l.qty, 0);
export const isOpen = (o: Order) => !o.cancelled && o.stage < 3;
export const stages = (o: Order) => ['Ordered', 'Packed', ...(o.way === 'pickup' ? ['Ready', 'Collected'] : ['With rider', 'Delivered'])];
/** What an order is waiting for, in the seller's words. */
export function orderSays(o: Order): string {
  if (o.cancelled) return 'Cancelled';
  if (o.stage === 0) return 'To pack';
  if (o.stage === 1) return 'Waiting for the rider';
  if (o.stage === 2) return o.way === 'pickup' ? 'Ready to collect' : 'With the rider';
  return o.way === 'pickup' ? 'Collected' : 'Delivered';
}
export function moveOrder(id: string) {
  change((s) => {
    const o = s.orders.find((x) => x.id === id)!;
    if (o.cancelled || o.stage === 3) return;
    // Something being collected is ready as soon as it's packed.
    o.stage = (o.stage === 0 && o.way === 'pickup' ? 2 : o.stage + 1) as Order['stage'];
    o.due = o.stage === 3 ? '' : o.way === 'pickup' ? 'Collecting today' : o.stage === 1 ? 'A rider is coming' : 'With the rider';
    if (o.stage === 3) { o.paid = true; s.days[6] += total(o); }
  });
}
export function cancelOrder(id: string, why: string, soldOut: boolean) {
  change((s) => {
    const o = s.orders.find((x) => x.id === id)!;
    if (o.cancelled || o.stage > 1) return;
    o.cancelled = why;
    o.due = '';
    if (soldOut) for (const l of o.lines) {
      const size = l.option.split('size ')[1] ?? l.option.split('Size ')[1] ?? '';
      const st = s.items.find((i) => i.id === l.item)?.stock.find((x) => x.label === size);
      if (st) st.left = 0;
    }
  });
}

// ——— Messages

/** Account numbers are hidden in both directions, as in the app. */
export const hasAccount = (t: string) => /(?:\d[\s-]?){10,}/.test(t.replace(/\b0\d{3}[\s-]?\d{3}[\s-]?\d{4}\b/g, ''));
export function send(chat: string, text: string) {
  const hid = hasAccount(text);
  change((s) => s.chats.find((c) => c.id === chat)!.messages.push({ me: true, text: hid ? text.replace(/(?:\d[\s-]?){10,}/g, '•••••••••• ') : text, at: Date.now(), hid }));
  return hid;
}
export const read = (id: string) => { if (state.chats.find((c) => c.id === id)?.unread) change((s) => { s.chats.find((c) => c.id === id)!.unread = 0; }); };
export function chatFor(o: Order): string {
  const found = state.chats.find((c) => c.order === o.id || c.buyer === o.buyer);
  if (found) return found.id;
  const id = `c${o.id}`;
  change((s) => void s.chats.unshift({ id, buyer: o.buyer, order: o.id, unread: 0, messages: [] }));
  return id;
}

// ——— Counts and to-dos

export const unread = () => state.chats.reduce((n, c) => n + c.unread, 0);
export const toPack = () => state.orders.filter((o) => !o.cancelled && o.stage === 0).sort((a, b) => a.at - b.at);

// ——— What a server and the Malete team would do, for trying things out

export const pretend = {
  approve: () => change((s) => s.items.forEach((i) => { if (i.status === 'checking') Object.assign(i, { status: 'live', passed: true, note: undefined }); })),
  sendBack: () => change((s) => s.items.forEach((i) => { if (i.status === 'checking') Object.assign(i, { status: 'fix', note: 'The first photo is too dark. Please take it again near a window.' }); })),
  order: () => change((s) => {
    const i = s.items.find((x) => x.status === 'live' && left(x) > 0)!;
    const st = i.stock.find((x) => x.left > 0)!;
    const pickup = s.next % 2 === 1;
    s.orders.unshift({
      id: `MM-${20431 + s.next}`, buyer: ['Halima', 'Emeka', 'Zainab', 'Kunle'][s.next % 4], way: pickup ? 'pickup' : 'delivery',
      place: pickup ? 'Collecting from your shop' : 'Unity Hostel', paid: true, stage: 0, at: Date.now(), due: 'Pack today', code: pickup ? '4821' : '',
      lines: [{ item: i.id, name: i.name, photo: i.photos[0], option: st.label ? `Size ${st.label}` : '', price: i.price, qty: 1 }],
    });
    st.left -= 1;
    s.next += 1;
  }),
  badge: () => change((s) => { if (s.check.stage > 0 && s.check.stage < 3) s.check.stage = (s.check.stage + 1) as Check['stage']; }),
};

// ——— Words and numbers

export const digits = (t: string) => { const d = t.replace(/\D/g, ''); return d.startsWith('234') && d.length === 13 ? `0${d.slice(3)}` : d; };
export const phoneText = (t: string) => { const d = digits(t).slice(0, 11); return [d.slice(0, 4), d.slice(4, 7), d.slice(7)].filter(Boolean).join(' '); };
export const phoneOk = (t: string) => /^0[789]\d{9}$/.test(digits(t));
export const naira = (n: number) => `₦${n.toLocaleString('en-NG')}`;
export const count = (n: number, one: string, many = `${one}s`) => `${n} ${n === 1 ? one : many}`;
export function when(at: number): string {
  const d = new Date(at), now = new Date();
  const mins = Math.round((now.getTime() - at) / 6e4);
  if (mins < 1) return 'Just now';
  if (mins < 60) return `${mins} min ago`;
  const time = d.toLocaleTimeString('en-GB', { hour: 'numeric', minute: '2-digit', hour12: true }).replace(/^0/, '12');
  if (d.toDateString() === now.toDateString()) return `Today, ${time}`;
  if (d.toDateString() === new Date(now.getTime() - DAY).toDateString()) return `Yesterday, ${time}`;
  return d.toLocaleDateString('en-GB', { day: 'numeric', month: 'long' });
}
