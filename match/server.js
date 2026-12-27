/**
 * The matching program. The website asks it two things:
 *   POST /match {id, items: [{name, photos}], frames}  gives {score, items: [{score}], notes}, or {wait: true} while it's still working
 *   POST /look  {name, photos}                         gives {looks} when the photos clearly show something else than the name
 * Pictures are JPEGs in base64. One is worked on at a time, so the website next to it stays fast.
 */
'use strict';
const http = require('node:http'), crypto = require('node:crypto'), fs = require('node:fs'), os = require('node:os'), path = require('node:path');
const { start, warm } = require('./reader'), { look, match } = require('./score');

const ANSWER = Number(process.env.ANSWER_MS) || 10000, SOON = Math.min(ANSWER, 1500), LONG = 6, KEEP = 15 * 60000, BIGGEST = 24 * 1048576, LINE = 300;
/** Only the website may ask. They share a secret that this program makes the first time it starts, in the folder of the big models, which isn't public. */
function secret() {
  if (process.env.MATCH_KEY) return process.env.MATCH_KEY;
  const f = path.join(process.env.MODELS || __dirname, 'key');
  try { fs.writeFileSync(f, crypto.randomBytes(32).toString('hex'), { flag: 'wx', mode: 0o600 }); } catch (e) { if (e.code !== 'EEXIST') throw e; }
  return fs.readFileSync(f, 'utf8').trim();
}
const KEY = secret();
const same = (a, b) => crypto.timingSafeEqual(crypto.createHash('sha256').update(a).digest(), crypto.createHash('sha256').update(b).digest());

let last = Promise.resolve(), waiting = 0, took = 0;
/** Work waits in line. */
function queue(job) {
  waiting += 1;
  const done = last.then(job).finally(() => { waiting -= 1; });
  last = done.catch(() => {});
  return done;
}
const jobs = new Map();
/** The same video asked about twice is worked out once. */
function scoreOf(ask) {
  const now = Date.now();
  for (const [id, j] of jobs) if (now - j.at > KEEP) jobs.delete(id);
  let j = jobs.get(ask.id);
  if (!j) {
    j = { at: now };
    j.done = queue(() => match(ask)).then((r) => r ?? { none: true });
    j.done.catch((e) => { console.error(e); jobs.delete(ask.id); });
    jobs.set(ask.id, j);
  }
  return j.done;
}
const within = (work, ms) => { let t; return Promise.race([work, new Promise((y) => { t = setTimeout(y, ms, { wait: true }); })]).finally(() => clearTimeout(t)); };

const body = (q) => new Promise((y, n) => {
  const parts = []; let size = 0;
  q.on('data', (d) => { size += d.length; if (size > BIGGEST) { n(Object.assign(new Error('Too big'), { code: 413 })); q.destroy(); } else parts.push(d); });
  q.on('end', () => { try { y(JSON.parse(Buffer.concat(parts))); } catch { n(Object.assign(new Error('Not JSON'), { code: 400 })); } });
  q.on('error', n);
});
const strings = (l, most) => (Array.isArray(l) ? l.filter((s) => typeof s === 'string' && s).slice(0, most) : []);

const server = http.createServer(async (q, r) => {
  const say = (code, what) => { r.writeHead(code, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' }); r.end(JSON.stringify(what)); };
  try {
    const at = q.url.split('?')[0].replace(/\/+$/, '');
    if (q.method === 'GET' && at === '') return say(200, { ok: true });
    if (!same(String(q.headers['x-key'] ?? ''), KEY)) return say(403, { error: 'No' });
    if (q.method === 'GET' && at === '/ready') { const m = await start(); return say(200, { ready: true, runner: m.kind, picture: took, waiting, node: process.version, memory: Math.round(process.memoryUsage().rss / 1048576) }); }
    if (q.method !== 'POST' || !['/match', '/look'].includes(at)) return say(404, { error: 'Nothing here' });
    const b = await body(q);
    if (waiting >= LINE) return say(503, { error: 'Busy' });
    if (at === '/look') return say(200, await within(queue(() => look({ name: String(b.name ?? ''), photos: strings(b.photos, 3) })), ANSWER));
    const ask = { id: String(b.id ?? ''), frames: strings(b.frames, 15), items: (Array.isArray(b.items) ? b.items : []).slice(0, 20).map((i) => ({ photos: strings(i?.photos, 4) })) };
    if (!ask.id || !ask.frames.length || !ask.items.length) return say(400, { error: 'It needs an id, frames and items' });
    // In a long line it answers "wait" soon, so the website isn't kept busy by sellers whose turn is far away.
    return say(200, await within(scoreOf(ask), waiting > LONG ? SOON : ANSWER));
  } catch (e) {
    if (!e.code || e.code >= 500 || typeof e.code !== 'number') console.error(e);
    if (!r.headersSent) say(typeof e.code === 'number' ? e.code : 500, { error: 'It didn’t work' });
  }
});
if (!process.env.MATCH_QUIET) {
  try { os.setPriority(10); } catch { /* The website goes first where that's allowed. */ }
  server.listen(process.env.PORT || 3000, () => console.log('Listening'));
  queue(warm).then(async (ms) => { took = ms; console.log(`Ready with ${(await start()).kind}. A picture takes ${ms} ms.`); }, (e) => console.error(e));
}
module.exports = server;
