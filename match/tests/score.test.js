/** The real thing on small pictures. It needs the two models: put finder.onnx and reader.onnx in a folder and name it in MODELS. */
'use strict';
const test = require('node:test'), assert = require('node:assert/strict'), fs = require('node:fs'), path = require('node:path'), jpeg = require('jpeg-js');
const { at } = require('../reader'), { look, match, named } = require('../score');
const pic = (n) => fs.readFileSync(path.join(__dirname, 'pictures', `${n}.jpg`)).toString('base64');
const flat = (v) => jpeg.encode({ width: 320, height: 480, data: Buffer.alloc(320 * 480 * 4, v) }, 80).data.toString('base64');
const NAMES = ['runner', 'backpack', 'brown-purse', 'pink-purse', 'headphones', 'game-controller', 'sunglasses', 'hood-k'];
const skip = !fs.existsSync(at('reader.onnx')) && 'no models here';
const one = (photo, frame) => match({ items: [{ photos: [photo].flat().map(pic) }], frames: [frame].flat().map(pic) });

test('the item in the listing scores high', { skip }, async () => {
  for (const n of NAMES) { const { score, notes } = await one(n, `${n}-video`); assert.ok(score >= 75, `${n}: ${score}`); assert.deepEqual(notes, []); }
});
test('a photo that fits tightly around the item isn’t cut off', { skip }, async () => {
  for (const n of ['runner', 'backpack']) { const { score } = await one(`${n}-tight`, `${n}-video`); assert.ok(score >= 65, `${n}: ${score}`); }
});
test('another kind of item scores low', { skip }, async () => {
  for (const [i, n] of NAMES.entries()) for (const k of [1, 4]) { const o = NAMES[(i + k) % NAMES.length], { score } = await one(n, `${o}-video`); assert.ok(score < 50, `${n} against ${o}: ${score}`); }
});
test('the best photo and the best moment count', { skip }, async () => {
  const { score } = await one(['headphones', 'runner'], ['sunglasses-video', 'hood-k-video', 'runner-video']);
  assert.ok(score >= 75, `${score}`);
});
test('with two items, each has its own score and the lowest one counts', { skip }, async () => {
  const r = await match({ items: [{ photos: [pic('runner')] }, { photos: [pic('backpack')] }], frames: [pic('runner-video'), pic('sunglasses-video')] });
  assert.ok(r.items[0].score >= 75 && r.items[1].score < 50, JSON.stringify(r)); assert.equal(r.score, r.items[1].score);
});
test('it says when a video is too dark, and copes with pictures that won’t open', { skip }, async () => {
  const r = await match({ items: [{ photos: [pic('runner')] }], frames: [flat(8), flat(9)] });
  assert.ok(r.score < 50); assert.deepEqual(r.notes, ['dark']);
  assert.equal(await match({ items: [{ photos: ['bm90IGEgcGljdHVyZQ=='] }], frames: [pic('runner-video')] }), null);
  assert.equal(await match({ items: [{ photos: [pic('runner')] }], frames: ['bm90IGEgcGljdHVyZQ=='] }), null);
});
test('names lead to the right kind of thing', { skip: !fs.existsSync(at('words.json')) && 'no words here' }, () => {
  for (const [n, f] of [['Nike running shoes', 'shoes'], ['iPhone 12 phone case', 'phone'], ['Leather handbag', 'bags'], ['Samsung phone', 'phone'], ['Ankara fabric', 'clothes']]) assert.ok(named(n).has(f), `${n}: ${[...named(n)]}`);
  assert.equal(named('Something nice').size, 0);
});
test('a photo of something else than the name is noticed, and a right one is left alone', { skip: skip || (!fs.existsSync(at('words.json')) && 'no words here') }, async () => {
  for (const [name, p] of [['Running shoes', 'runner'], ['Backpack', 'backpack'], ['Leather clutch purse', 'brown-purse'], ['Wireless headphones', 'headphones'], ['Black hoodie', 'hood-k'], ['Something nice', 'runner']]) assert.deepEqual(await look({ name, photos: [pic(p)] }), {}, name);
  assert.match((await look({ name: 'Samsung phone', photos: [pic('runner')] })).looks ?? '', /shoes/);
  assert.match((await look({ name: 'Rice cooker', photos: [pic('backpack')] })).looks ?? '', /backpack|bag/);
});
