/** The line of work, the secret and the answers, with a stand-in for the part that looks at pictures. */
'use strict';
const test = require('node:test'), assert = require('node:assert/strict'), path = require('node:path');
Object.assign(process.env, { MATCH_QUIET: '1', MATCH_KEY: 'secret', ANSWER_MS: '150' });
const put = (f, exports) => { const p = require.resolve(path.join('..', f)); require.cache[p] = { id: p, filename: p, loaded: true, exports }; };
let now = 0, most = 0, done = [], takes = 20, fails = false;
const work = async (what) => { now += 1; most = Math.max(most, now); await new Promise((y) => setTimeout(y, takes)); now -= 1; if (fails) throw new Error('broken'); done.push(what); };
put('reader.js', { start: async () => ({ kind: 'test' }), warm: async () => 1 });
put('score.js', { match: async (a) => { await work(a.id); return a.frames[0] === 'nothing' ? null : { score: 80, items: a.items.map(() => ({ score: 80 })), notes: [] }; }, look: async () => { await work('look'); return { looks: 'a phone' }; } });
const server = require('../server');
let at;
test.before(() => new Promise((y) => server.listen(0, '127.0.0.1', () => { at = `http://127.0.0.1:${server.address().port}`; y(); })));
test.after(() => { server.close(); server.closeAllConnections(); });
const post = async (p, b, key = 'secret') => { const r = await fetch(at + p, { method: 'POST', headers: { 'X-Key': key }, body: typeof b === 'string' ? b : JSON.stringify(b) }); return [r.status, await r.json()]; };
const ask = (id, more = {}) => ({ id, frames: ['f'], items: [{ photos: ['p'] }], ...more });

test('only the website may ask', async () => {
  assert.equal((await post('/match', ask('a'), 'wrong'))[0], 403);
  assert.equal((await post('/match', ask('a'), ''))[0], 403);
  assert.equal((await fetch(at + '/ready')).status, 403);
  assert.deepEqual(await (await fetch(at + '/')).json(), { ok: true });
  assert.deepEqual(done, []);
});
test('it gives a score', async () => assert.deepEqual(await post('/match', ask('b')), [200, { score: 80, items: [{ score: 80 }], notes: [] }]));
test('asking twice about one video works it out once', async () => {
  const [x, y] = await Promise.all([post('/match', ask('c')), post('/match', ask('c'))]);
  assert.deepEqual(x, y); await post('/match', ask('c'));
  assert.equal(done.filter((d) => d === 'c').length, 1);
});
test('a slow one says to wait, and has the score later', async () => {
  takes = 260;
  assert.deepEqual(await post('/match', ask('d')), [200, { wait: true }]);
  assert.equal((await post('/match', ask('d')))[1].score, 80); takes = 20;
});
test('50 at the same time are done one by one, in order, and all get a score', async () => {
  most = 0; done = []; takes = 8;
  const ids = Array.from({ length: 50 }, (_, n) => `m${n}`);
  const finish = async (id) => { for (;;) { const [code, r] = await post('/match', ask(id)); assert.equal(code, 200); if (!r.wait) return r.score; } };
  assert.deepEqual(await Promise.all(ids.map(finish)), ids.map(() => 80));
  assert.equal(most, 1); assert.deepEqual(done.slice().sort(), ids.slice().sort()); takes = 20;
});
test('nothing to compare is said plainly', async () => assert.deepEqual(await post('/match', ask('e', { frames: ['nothing'] })), [200, { none: true }]));
test('one that breaks can be asked again', async () => {
  fails = true; assert.equal((await post('/match', ask('f')))[0], 500);
  fails = false; assert.equal((await post('/match', ask('f')))[1].score, 80);
});
test('bad questions are refused', async () => {
  assert.equal((await post('/match', 'not json'))[0], 400);
  assert.equal((await post('/match', ask('', {})))[0], 400);
  assert.equal((await post('/match', ask('g', { frames: [] })))[0], 400);
  assert.equal((await post('/match', ask('g', { items: 'x' })))[0], 400);
  assert.equal((await post('/other', {}))[0], 404);
});
test('look answers too', async () => assert.deepEqual(await post('/look', { name: 'Shoes', photos: ['p'] }), [200, { looks: 'a phone' }]));
