// Opens the built site in a real browser and uses it like a customer would.
// npm run build && npm test          (BASE=https://… npm test checks the live site)
import { createServer } from 'node:http'; import { readFileSync, existsSync, statSync } from 'node:fs'; import { createRequire } from 'node:module'; import { execSync } from 'node:child_process';
const require = createRequire(import.meta.url);
let pw; try { pw = require('playwright'); } catch { pw = require(execSync('npm root -g').toString().trim() + '/playwright'); }
const axe = readFileSync(require.resolve('axe-core/axe.min.js'), 'utf8');
const type = { html: 'text/html', css: 'text/css', js: 'text/javascript', webp: 'image/webp', woff2: 'font/woff2', png: 'image/png', jpg: 'image/jpeg', xml: 'application/xml', txt: 'text/plain' };
let server, BASE = process.env.BASE;
if (!BASE) {
  server = createServer((q, r) => { let p = 'dist' + decodeURIComponent(q.url.split('?')[0]); if (existsSync(p) && statSync(p).isDirectory()) p += '/index.html'; const ok = existsSync(p); if (!ok) p = 'dist/404.html'; r.writeHead(ok ? 200 : 404, { 'content-type': type[p.split('.').pop()] || 'text/plain' }); r.end(readFileSync(p)); }).listen(0);
  BASE = `http://localhost:${server.address().port}`;
}
let pass = 0; const fails = [];
const ok = (c, m) => { c ? pass++ : (fails.push(m), console.log('FAIL', m)); };
const paths = [...readFileSync('dist/sitemap.xml', 'utf8').matchAll(/<loc>https?:\/\/[^/]+([^<]*)/g)].map((m) => m[1]);
const b = await pw.chromium.launch(process.env.BASE && process.env.HTTPS_PROXY ? { proxy: { server: process.env.HTTPS_PROXY } } : {});
const quiet = await b.newContext({ reducedMotion: 'reduce', ignoreHTTPSErrors: !!process.env.BASE });
const links = new Set();

// 1. Every page, five widths: loads, no errors, no sideways scroll, accessible, one h1, own title.
const titles = new Set();
await Promise.all([0, 1, 2, 3].map(async (n) => { for (const p of [...paths, '/404.html'].filter((_, i) => i % 4 === n)) {
  const pg = await quiet.newPage(); const errs = []; pg.on('pageerror', (e) => errs.push(e.message)); pg.on('console', (m) => m.type() === 'error' && errs.push(m.text())); pg.on('response', (r) => r.status() >= 400 && errs.push(r.status() + ' ' + r.url()));
  await pg.goto(BASE + p);
  const t = await pg.title(); ok(t && !titles.has(t), `${p}: unique title`); titles.add(t);
  ok(await pg.locator('h1').count() === 1, `${p}: one h1`);
  (await pg.$$eval('a[href^="/"]', (a) => a.map((x) => x.getAttribute('href')))).forEach((h) => links.add(h.split(/[?#]/)[0]));
  for (const w of [320, 390, 768, 1024, 1440]) { await pg.setViewportSize({ width: w, height: 844 }); const o = await pg.evaluate(() => { const d = document.documentElement; const wide = [...document.querySelectorAll('main *,footer *')].filter((e) => e.getBoundingClientRect().right > d.clientWidth + 1 && !e.closest('.scene,.strips,.w,.tbl,[role=tablist],.sr,svg') && getComputedStyle(e).position !== 'fixed').slice(0, 2).map((e) => e.tagName + '.' + e.className); return { s: d.scrollWidth - d.clientWidth, wide }; }); ok(o.s <= 0 && !o.wide.length, `${p} @${w}: overflow ${o.s} ${o.wide}`); }
  for (const w of [390, 1440]) { await pg.setViewportSize({ width: w, height: 844 }); await pg.evaluate(axe); const v = await pg.evaluate(() => axe.run(document, { runOnly: ['wcag2a', 'wcag2aa', 'wcag21aa', 'wcag22aa'] }).then((r) => r.violations.map((x) => `${x.id}: ${x.nodes.slice(0, 2).map((n) => n.target + ' ' + (n.any[0]?.message || '')).join(' | ')}`))); ok(!v.length, `${p} @${w} accessibility: ${v.join('; ')}`); }
  await pg.evaluate(() => document.querySelectorAll('img').forEach((i) => (i.loading = 'eager'))); await pg.waitForFunction(() => [...document.images].every((i) => i.complete), null, { timeout: 20000 });
  ok(await pg.$$eval('img', (i) => i.every((x) => x.naturalWidth || !x.getAttribute('src'))), `${p}: images load`);
  ok(!errs.filter((e) => !(p === '/404.html' && /404/.test(e))).length, `${p}: ${errs}`); await pg.close();
} }));
for (const h of links) ok((await quiet.request.get(BASE + h)).status() === 200, `link ${h}`);
ok((await quiet.request.get(BASE + '/no-such-page/')).status() === 404, 'missing page gives 404');

// 2. Forms: capture the WhatsApp link instead of opening it.
const ctx = await b.newContext({ viewport: { width: 390, height: 844 }, reducedMotion: 'reduce', ignoreHTTPSErrors: !!process.env.BASE });
await ctx.addInitScript(() => { window.sentTo = []; window.open = (u) => { window.sentTo.push(u); return null; }; });
const open = async (p) => { const pg = await ctx.newPage(); await pg.goto(BASE + p); return pg; };
const sent = async (pg) => { const u = (await pg.evaluate(() => window.sentTo)).at(-1); if (!u) return ''; const x = new URL(u); ok(x.origin + x.pathname === 'https://wa.me/2348075080104', 'right WhatsApp number'); return x.searchParams.get('text'); };
const has = (t, words, m) => words.forEach((w) => ok(t.includes(w), `${m}: message has "${w}" in ${JSON.stringify(t)}`));
const d = new Date(Date.now() + 9 * 864e5), iso = [d.getFullYear(), String(d.getMonth() + 1).padStart(2, '0'), String(d.getDate()).padStart(2, '0')].join('-');

let pg = await open('/');
await pg.click('#home button[type=submit]'); ok(await pg.locator('#home .err').count() === 4, 'home: four errors when empty'); ok(await pg.evaluate(() => document.activeElement.id) === 'hm-service', 'home: focus goes to first error'); ok(!(await pg.evaluate(() => sentTo.length)), 'home: nothing sent when empty');
await pg.selectOption('#hm-service', 'Signage'); await pg.fill('#hm-what', 'Lit sign & 2 banners #1 100%'); await pg.fill('#hm-name', 'Ada Obi'); await pg.fill('#hm-phone', '12'); await pg.click('#home button[type=submit]'); ok(/phone/i.test(await pg.locator('#home .err').innerText()), 'home: bad phone caught');
await pg.fill('#hm-phone', '+234 803 123 4567'); ok(await pg.locator('#home .err').count() === 0, 'home: error clears'); await pg.click('#home button[type=submit]');
has(await sent(pg), ['*Service:* Signage', 'Lit sign & 2 banners #1 100%', 'Ada Obi', '+234 803 123 4567'], 'home'); ok(await pg.locator('#home .sent').isVisible(), 'home: confirmation shown');
ok((await pg.getAttribute('#home [data-again]', 'href')).startsWith('https://wa.me/2348075080104?text='), 'home: open again link');
await pg.click('.mini button'); ok(await pg.locator('.mini .err').count() === 1, 'footer: empty caught'); await pg.fill('#ft-q', '50 caps'); await pg.click('.mini button'); has(await sent(pg), ['50 caps'], 'footer');
await pg.fill('#h-name', 'Mama Bisi Foods'); await pg.click('.tryform button[type=submit]'); ok((await pg.locator('.scene-billboard .nm').innerText()).replace(/\s+/g, ' ') === 'Mama Bisi Foods', 'home: name on billboard'); ok(await pg.inputValue('#m-name') === 'Mama Bisi Foods', 'home: second name box follows'); ok((await pg.locator('.bubble').innerText()).includes('Ada Obi'), 'home: phone shows the message');
await pg.goto(BASE + '/services/vehicle-branding/'); ok((await pg.locator('.art .nm').innerText()).replace(/\s+/g, ' ') === 'Mama Bisi Foods', 'name follows to the van'); await pg.close();

pg = await open('/quote/?type=print&service=Monogramming'); ok(await pg.inputValue('#q-service') === 'Monogramming', 'quote: service from link');
await pg.fill('#q-qty', '30'); await pg.fill('#q-what', 'Logo on polo'); await pg.click('#quote button[type=submit]'); ok(await pg.locator('#quote .err').count() === 3, 'quote print: artwork, name, phone needed');
await pg.check('#q-art-1', { force: true }); await pg.fill('#q-when', '2020-01-01'); await pg.fill('#q-name', 'Tunde'); await pg.fill('#q-phone', '08031234567'); await pg.fill('#q-mail', 'nope'); await pg.click('#quote button[type=submit]'); ok(await pg.locator('#quote .err').count() === 2, 'quote: past date and bad email caught');
await pg.fill('#q-when', iso); await pg.fill('#q-mail', 't@x.ng'); await pg.click('#quote button[type=submit]'); let t = await sent(pg); has(t, ['*Print and branding quote*', '*Service:* Monogramming', '*Quantity:* 30', '*Artwork:* I have a logo only', String(d.getDate()), 'Tunde'], 'quote print'); ok(!/Venue|Items/.test(t), 'quote print: other sections left out');
ok((await pg.locator('.bubble').innerText()) === t.replace(/\*([^*\n]+)\*/g, '$1'), 'quote: preview matches message');
await pg.check('input[value=supply]', { force: true }); await pg.fill('#it-a1', 'Office chair'); await pg.fill('#it-b1', '6'); await pg.click('[data-add]'); await pg.fill('#it-a2', 'Printer'); await pg.click('[data-add]'); await pg.fill('#it-a3', 'Wrong'); await pg.locator('[data-del]').nth(2).click(); await pg.fill('#q-deliver', 'Ikeja'); await pg.click('#quote button[type=submit]'); t = await sent(pg); has(t, ['*Supply request*', '• 6 × Office chair', '• 1 × Printer', 'Ikeja'], 'quote supply'); ok(!/Wrong|Monogramming/.test(t), 'supply: removed row and print fields left out');
await pg.check('input[value=visit]', { force: true }); await pg.check('#q-job-1', { force: true }); await pg.fill('#q-item', 'Split AC'); await pg.fill('#q-addr', '12 Test Close, Ojodu'); await pg.click('#quote button[type=submit]'); has(await sent(pg), ['*Installation and maintenance visit*', '*Job:* Repair', 'Split AC', '12 Test Close'], 'quote visit');
await pg.check('input[value=event]', { force: true }); await pg.check('#q-etype-1', { force: true }); await pg.fill('#q-occ', 'Wedding'); await pg.fill('#q-edate', iso); await pg.fill('#q-guests', '200'); await pg.check('#q-help-1', { force: true }); await pg.check('#q-help-3', { force: true }); await pg.click('#quote button[type=submit]'); has(await sent(pg), ['*Event brief*', 'Social', 'Wedding', '200', 'Backdrop and branding, Souvenirs'], 'quote event'); await pg.close();

const fillAll = async (pg, sel) => { for (const e of await pg.locator(`${sel} :is(input,textarea,select)`).all()) { if (!(await e.isVisible())) continue; const [tag, ty] = await e.evaluate((x) => [x.tagName, x.type]); if (tag === 'SELECT') await e.selectOption({ index: 1 }); else if (ty === 'radio') await e.check({ force: true }); else if (ty === 'date') await e.fill(iso); else if (ty === 'number') await e.fill('5'); else if (ty === 'tel') await e.fill('08031234567'); else if (ty !== 'file') await e.fill('Test words'); } };
await Promise.all([...paths.filter((p) => /services\/./.test(p)).map((p) => [p, '#svc']), ['/contact/', '#msg'], ['/contact/', '#call'], ['/faq/', '#ask']].map(async ([p, f]) => { const pg = await open(p); await pg.click(`${f} button[type=submit]`); ok(await pg.locator(`${f} .err`).count() > 0 && !(await pg.evaluate(() => sentTo.length)), `${p}${f}: empty form stopped`); await fillAll(pg, f); await pg.click(`${f} button[type=submit]`); const t = await sent(pg); ok(t.includes('Test words'), `${p}${f}: sends`); await pg.close(); }));

// 3. Try your name.
pg = await open('/try-your-name/?on=van'); ok(await pg.locator('#pan-van').isVisible(), 'studio: opens on van'); await pg.fill('#st-name', 'Kola & Sons <Motors>'); await pg.fill('#st-sub', '0803 000 0000'); await pg.waitForTimeout(500);
for (const k of ['billboard', 'van', 'sign', 'poster', 'tote']) { await pg.click(`#tab-${k}`); await pg.waitForTimeout(80); const r = await pg.evaluate((k) => { const q = document.querySelector(`#pan-${k} .art`), n = q.querySelector('.nm'), f = q.querySelector('.fitbox'); return { t: n.textContent, w: n.offsetWidth <= f.clientWidth + 1, h: n.offsetHeight + q.querySelector('.sb').offsetHeight <= f.clientHeight + 2, s: parseFloat(n.style.fontSize) }; }, k); ok(r.w && r.h && r.s > 8 && r.t.includes('<Motors>'), `studio ${k}: fits ${JSON.stringify(r)}`); }
await pg.focus('#tab-tote'); await pg.keyboard.press('ArrowRight'); ok(await pg.locator('#pan-billboard').isVisible(), 'studio: arrow keys'); await pg.click('.pal button:nth-child(2)'); await pg.click('[data-font=abril]'); await pg.fill('#studio [name=name]', 'Kola'); await pg.fill('#studio [name=phone]', '08031234567'); await pg.click('#studio button[type=submit]'); has(await sent(pg), ['*Shown on:* Billboard', 'Kola & Sons <Motors>', '#ffffff lettering on #1038ff', '0803 000 0000'], 'studio');
await pg.setInputFiles('#st-logo', 'public/brand/mark.webp'); await pg.waitForSelector('#pan-billboard .art .up'); ok(await pg.locator('#st-logo-off').isVisible(), 'studio: own logo'); await pg.click('#studio button[type=submit]'); has(await sent(pg), ['my own logo'], 'studio logo'); await pg.click('#st-logo-off'); ok(await pg.locator('#pan-billboard .nm').isVisible(), 'studio: back to name');
await pg.fill('#st-name', ''); await pg.waitForTimeout(500); ok((await pg.locator('#pan-billboard .nm').innerText()).replace(/\s+/g, ' ') === 'Your name', 'studio: cleared name'); await pg.close();

// 4. Artwork checker, gallery, menu.
pg = await open('/artwork-guide/'); await pg.setInputFiles('#pic', 'public/img/press-1600.webp'); await pg.fill('#pr-w', '10'); await pg.fill('#pr-h', '6'); await pg.waitForFunction(() => document.querySelector('#verdict').dataset.v === 'good'); await pg.fill('#pr-w', '300'); await pg.fill('#pr-h', '200'); ok(await pg.getAttribute('#verdict', 'data-v') === 'bad', 'checker: too small'); await pg.selectOption('#dist', 'road'); ok(await pg.getAttribute('#verdict', 'data-v') !== 'bad', 'checker: distance matters'); ok((await pg.getAttribute('#verdict-wa', 'href')).includes('1600'), 'checker: WhatsApp link'); await pg.close();
pg = await open('/gallery/'); await pg.click('.filters [data-cat=Events]'); ok(await pg.locator('.wallg button:visible').count() === 3, 'gallery: filter'); await pg.locator('.wallg button:visible').first().click(); ok(await pg.locator('dialog').isVisible(), 'gallery: opens'); const c1 = await pg.locator('dialog p').innerText(); await pg.keyboard.press('ArrowRight'); ok(c1 !== await pg.locator('dialog p').innerText(), 'gallery: next'); await pg.keyboard.press('Escape'); ok(!(await pg.locator('dialog').isVisible()), 'gallery: closes'); await pg.close();
pg = await open('/'); await pg.click('.burger'); ok(await pg.locator('nav >> text=Contact').first().isVisible(), 'menu opens'); await pg.click('.subbtn'); await pg.click('#sub >> text=Monogramming'); await pg.waitForURL('**/monogramming/'); ok(true, 'menu goes to service'); await pg.close();

// 5. With motion on: 3D set runs and prints the name, menu hides and returns, everything ends up visible.
const live = await b.newContext({ viewport: { width: 1440, height: 900 }, ignoreHTTPSErrors: !!process.env.BASE }); pg = await live.newPage(); const errs5 = []; pg.on('pageerror', (e) => errs5.push(e.message)); await pg.goto(BASE + '/');
await pg.waitForSelector('.kit.ready canvas', { timeout: 30000 }); ok(true, 'hero: 3D set runs');
await pg.locator('.subbtn').hover(); await pg.waitForTimeout(500); ok(await pg.locator('#sub').isVisible(), 'desktop services menu'); await pg.mouse.move(10, 700);
await pg.fill('#h-name', 'Zee'); await pg.fill('#h-name', 'Zee Prints'); await pg.waitForTimeout(2500); ok(await pg.locator('.scene-van .quad .art').count() === 1, 'scenes: one layer left after pasting'); ok((await pg.locator('.scene-van .nm').innerText()).replace(/\s+/g, ' ') === 'Zee Prints', 'scenes: new name');
const H = await pg.evaluate(() => document.documentElement.scrollHeight); for (let s = 0; s < H; s += 420) { await pg.evaluate((v) => scrollTo(0, v), s); await pg.waitForTimeout(90); }
await pg.waitForTimeout(1500); ok(await pg.locator('.wait,.waith').count() === 0, 'everything revealed after scrolling'); ok(await pg.locator('.say .f:not(.lit)').count() === 0, 'statement filled in');
ok(await pg.evaluate(() => document.querySelector('.top').classList.contains('away')), 'menu hides on the way down'); await pg.evaluate((v) => scrollTo(0, v), H - 2600); await pg.waitForTimeout(700); ok(!(await pg.evaluate(() => document.querySelector('.top').classList.contains('away'))), 'menu returns on the way up');
await pg.evaluate(() => document.querySelector('.strips').scrollIntoView({ block: 'center' })); await pg.waitForTimeout(700); await pg.locator('.strips li').nth(3).hover(); ok(await pg.locator('.strips li').nth(3).evaluate((e) => e.classList.contains('on')), 'service strip opens'); ok(!errs5.length, 'no errors with motion: ' + errs5); await pg.close();
// Without WebGL the hero falls back to a picture.
const flat = await b.newContext({ ignoreHTTPSErrors: !!process.env.BASE }); await flat.addInitScript(() => { const g = HTMLCanvasElement.prototype.getContext; HTMLCanvasElement.prototype.getContext = function (t, ...a) { return /webgl/.test(t) ? null : g.call(this, t, ...a); }; }); pg = await flat.newPage(); await pg.goto(BASE + '/'); await pg.waitForFunction(() => document.querySelector('.kit .poster')?.naturalWidth > 0, null, { timeout: 15000 }); ok(true, 'hero: picture when 3D is not available'); await pg.close();
await b.close(); server?.close();
console.log(`${pass} passed, ${fails.length} failed`); process.exit(fails.length ? 1 : 0);
