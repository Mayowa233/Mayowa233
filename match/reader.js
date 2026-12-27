/** Turns pictures into numbers that can be compared. Two open models do the seeing; both run right here. */
'use strict';
const fs = require('node:fs'), path = require('node:path');
const pic = require('./picture');

/** What it learnt is small and comes with the program. The two big models are kept beside it, in the folder MODELS names. */
const at = (f) => [path.join(__dirname, 'models', f), path.join(process.env.MODELS || __dirname, f)].find((p) => fs.existsSync(p)) ?? path.join(__dirname, 'models', f);
const floats = (f) => { const b = fs.readFileSync(at(f)); return new Float32Array(b.buffer.slice(b.byteOffset, b.byteOffset + b.length)); };
/** The full version runs a lot faster. The other one works anywhere. */
function runner() {
  if (process.env.RUNNER !== 'web') try { return [require('onnxruntime-node'), 'node']; } catch (e) { console.error('onnxruntime-node:', e.message); }
  const web = require('onnxruntime-web'); web.env.wasm.numThreads = Number(process.env.THREADS) || 2;
  return [web, 'web'];
}

let ready;
function start() {
  ready ??= (async () => {
    const [ort, kind] = runner(), set = kind === 'node' ? { intraOpNumThreads: Number(process.env.THREADS) || 2, interOpNumThreads: 1 } : {};
    const load = (f) => ort.InferenceSession.create(kind === 'node' ? at(f) : fs.readFileSync(at(f)), set);
    const [finder, reader] = [await load('finder.onnx'), await load('reader.onnx')];
    const head = JSON.parse(fs.readFileSync(at('head.json'), 'utf8'));
    return { ort, kind, finder, reader, head, turn: floats('head.bin') };
  })();
  ready.catch(() => { ready = null; });
  return ready;
}

const unit = (v) => { let s = 0; for (const x of v) s += x * x; s = Math.sqrt(s) || 1; return v.map((x) => x / s); };
const dot = (a, b) => { let s = 0; for (let i = 0; i < a.length; i += 1) s += a[i] * b[i]; return s; };
/** Keeps what tells one item from another, and drops what changes from photo to photo of the same one. */
function learnt(m, v) {
  const { from, to } = m.head, u = unit(v), out = new Float32Array(to), mean = from * to;
  for (let j = 0; j < from; j += 1) { const x = u[j] - m.turn[mean + j]; for (let i = 0; i < to; i += 1) out[i] += x * m.turn[j * to + i]; }
  return unit(out);
}

/** How much of a side the item may touch before the picture counts as cut too small. */
const PAST = Number(process.env.PAST) || 0.05;
/** What there is to know about one picture. */
async function read(bytes) {
  const m = await start(), p = pic.open(bytes);
  const find = async (part) => {
    const seen = await m.finder.run({ [m.finder.inputNames[0]]: new m.ort.Tensor('float32', pic.forFinder(p, part), [1, 3, pic.SEE, pic.SEE]) });
    return pic.item(seen[m.finder.outputNames[0]].data, part);
  };
  let part = pic.middle(p), it = await find(part);
  // The item goes on past the middle, or isn't there at all: look at the whole picture.
  if (part.cut && (!it || it.past > PAST)) { const all = pic.whole(p), found = await find(all); if (found) { part = all; it = found; } }
  const c = pic.cut(p, part, it);
  const said = (await m.reader.run({ x: new m.ort.Tensor('float32', pic.forReader([c.crop, c.alone]), [2, 3, pic.READ, pic.READ]) })).v.data, n = m.head.from;
  const crop = Array.from(said.slice(0, n)), alone = Array.from(said.slice(n, 2 * n));
  return { raw: unit(crop), crop: learnt(m, crop), alone: learnt(m, alone), colours: pic.colours(c.crop, c.on), area: it ? it.area : 0, sure: it ? it.hi : 0, ...pic.light(p) };
}

/** Reads a made-up picture and gives back how long it took. The first one is always slow, so it's better done before anyone waits for it. */
async function warm() {
  const w = 720, h = 1280, data = Buffer.alloc(w * h * 4);
  for (let i = 0; i < w * h; i += 1) { const x = i % w, y = (i - x) / w, on = Math.hypot(x - 360, y - 640) < 200; data.set(on ? [160, 40, 50, 255] : [(x >> 3) & 255, 180, (y >> 3) & 255, 255], 4 * i); }
  const j = require('jpeg-js').encode({ data, width: w, height: h }, 70).data;
  await read(j); const from = Date.now(); await read(j); return Date.now() - from;
}

module.exports = { warm, start, read, dot, unit, at, floats };
