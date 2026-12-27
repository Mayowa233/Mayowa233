/** How well a video matches a listing, and what a photo seems to show. */
'use strict';
const fs = require('node:fs'), crypto = require('node:crypto');
const { at, dot, floats, read, start, unit } = require('./reader');

const known = new Map(), MOST = 600;
/** Listing photos stay the same, so each is only read once. */
async function photo(bytes) {
  const k = crypto.createHash('sha1').update(bytes).digest('hex');
  let r = known.get(k);
  if (r) known.delete(k); else r = await read(bytes);
  known.set(k, r);
  if (known.size > MOST) known.delete(known.keys().next().value);
  return r;
}
/** Reads what it can. A picture that won't open is left out. */
async function all(list, how) {
  const out = [];
  for (const b of list) { try { out.push(await how(Buffer.from(b, 'base64'))); } catch (e) { console.error('A picture wouldn’t open:', e.message); } }
  return out;
}

/** Two pictures of the same thing are close in shape and in colour. The numbers come from thousands of pairs (tools/weigh.py). */
function alike(head, a, b) {
  const [alone, crop, colour, less] = head.weights;
  return alone * dot(a.alone, b.alone) + crop * dot(a.crop, b.crop) + colour * (a.colours && b.colours ? dot(a.colours, b.colours) : 0.8) - less;
}
/** From how sure it is to a score people can read: 50 is where the wrong items start. */
function percent(head, x) {
  const [middle, wide] = head.scale;
  return Math.max(1, Math.min(99, Math.round(100 / (1 + Math.exp(-(x - middle) / wide)))));
}

const DARK = 38, BLURRY = 9, half = (l) => l.slice().sort((a, b) => a - b)[l.length >> 1];
/** The middle of a video shows the most, so its pictures are read from there outwards. */
const outwards = (l) => l.map((x, i) => [Math.abs(i - (l.length - 1) / 2), x]).sort((a, b) => a[0] - b[0]).map(([, x]) => x);
/** Enough to stop looking: more pictures could only make it a little higher. */
const SURE = 88;
async function match({ items, frames }) {
  const { head } = await start(), listed = [], seen = [];
  for (const i of items) listed.push(await all(i.photos ?? [], photo));
  const best = listed.map(() => -Infinity), score = (n) => (listed[n].length && seen.length ? percent(head, best[n]) : null);
  for (const f of outwards(frames)) {
    const [r] = await all([f], read);
    if (!r) continue;
    seen.push(r);
    listed.forEach((photos, n) => { for (const p of photos) best[n] = Math.max(best[n], alike(head, p, r)); });
    if (listed.every((_, n) => (score(n) ?? 100) >= SURE)) break;
  }
  const scores = listed.map((_, n) => score(n)), got = scores.filter((s) => s !== null);
  if (!got.length) return null;
  const notes = [], low = Math.min(...got);
  if (low < SURE) {
    if (half(seen.map((f) => f.light)) < DARK) notes.push('dark');
    else if (half(seen.map((f) => f.sharp)) < BLURRY) notes.push('blurry');
    else if (Math.max(...seen.map((f) => f.area)) < 0.02) notes.push('unseen');
  }
  return { score: low, items: scores.map((s) => ({ score: s ?? 100 })), notes };
}

let words;
/** The things it knows by name, longest names first, so “phone case” isn't a phone. */
function dictionary() {
  if (words) return words;
  const w = JSON.parse(fs.readFileSync(at('words.json'), 'utf8')), v = floats('words.bin'), terms = [];
  w.things.forEach((t, n) => t.words.forEach((s) => terms.push([new RegExp(`(?<![\\p{L}\\d])${s.replace(/[-\s]+/g, '[-\\s]*')}(?![\\p{L}\\d])`, 'giu'), n, s.length])));
  terms.sort((a, b) => b[2] - a[2]);
  return (words = { ...w, terms, rows: Array.from({ length: v.length / w.size }, (_, n) => v.subarray(n * w.size, (n + 1) * w.size)) });
}
/** The families of things that a name mentions. */
function named(name) {
  const { things, terms } = dictionary(), out = new Set();
  let left = name;
  for (const [r, n] of terms) if (r.test(left)) { out.add(things[n].family); left = left.replace(r, ' | '); }
  return out;
}
/** How likely each thing is to be what a picture shows. */
function shows(raw) {
  const { rows, scale } = dictionary(), l = rows.map((r) => dot(r, raw) * scale), most = Math.max(...l), e = l.map((x) => Math.exp(x - most)), sum = e.reduce((a, b) => a + b, 0);
  return e.map((x) => x / sum);
}
/** Says something only when every photo clearly shows another kind of thing than the name does. */
async function look({ name, photos }) {
  await start();
  const families = named(name ?? ''), { things } = dictionary();
  if (!families.size) return {};
  let best = null;
  for (const p of await all(photos ?? [], photo)) {
    const s = shows(unit(p.raw)); let fits = 0, top = 0;
    s.forEach((x, n) => { if (things[n] && families.has(things[n].family)) fits += x; if (x > s[top]) top = n; });
    if (fits > 0.04) return {};
    const kin = things[top] ? s.reduce((sum, x, n) => sum + (things[n]?.family === things[top].family ? x : 0), 0) : 0;
    if (things[top] && kin > 0.7 && (!best || kin > best[1])) best = [things[top].say, kin];
  }
  return best ? { looks: best[0] } : {};
}

module.exports = { match, look, named, shows, alike, percent };
