/** Starts the website with an empty database. Needs PHP 8.2+ and a MySQL or MariaDB with a "malete" user (see README). */
const { spawn, execFileSync } = require('node:child_process');
const fs = require('node:fs'), os = require('node:os'), path = require('node:path');
const zlib = require('node:zlib');

/** Open means after launch day. Before it, the public only gets the coming soon page. */
exports.serve = async (root, port, match = '', { open = true, play = '' } = {}) => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'malete-')), name = `malete_test_${port}`, site = `http://localhost:${port}`;
  const env = { ...process.env, MALETE_CONFIG: path.join(__dirname, 'php/config.php'), MALETE_DIR: dir, MALETE_DB: name, MALETE_SITE: site, MALETE_MATCH: match, MALETE_PLAY: play, PHP_CLI_SERVER_WORKERS: '6' };
  execFileSync('php', ['-r', `$d=new PDO('mysql:host=127.0.0.1;port='.(getenv('MALETE_DB_PORT')?:3307),'malete','malete');$d->exec('DROP DATABASE IF EXISTS ${name}');$d->exec('CREATE DATABASE ${name}');`]);
  const php = spawn('php', ['-S', `localhost:${port}`, '-t', root, '-d', 'upload_max_filesize=64M', '-d', 'post_max_size=64M', path.join(__dirname, 'php/router.php')], { env, stdio: 'ignore', detached: true });
  for (let i = 0; i < 200; i += 1) { try { await fetch(`${site}/api/me`); break; } catch { await new Promise((r) => setTimeout(r, 100)); } }
  const mail = () => { try { return fs.readFileSync(path.join(dir, 'mail.txt'), 'utf8').trim().split('\n').map((l) => JSON.parse(l)); } catch { return []; } };
  const sql = (q) => execFileSync('php', ['-r', `$d=new PDO('mysql:host=127.0.0.1;dbname=${name};port='.(getenv('MALETE_DB_PORT')?:3307),'malete','malete');echo json_encode($d->query($argv[1])->fetchAll(PDO::FETCH_ASSOC));`, q]).toString();
  /** Moves the shops' clocks, in Nigerian time. They start on a Wednesday at noon, so shops are open whenever the tests run. */
  const clock = (at) => sql(`INSERT INTO settings (k,v) VALUES ('shift','${Math.ceil((new Date(`${at}:00+01:00`) - Date.now()) / 1000) + 1}') ON DUPLICATE KEY UPDATE v=VALUES(v)`);
  clock('2026-12-23T12:00');
  if (open) sql("INSERT INTO settings (k,v) VALUES ('launched','1')");
  /** Emails are sent just after the answer, so wait for one. */
  const mailTo = async (to, has = '', after = 0) => { for (let i = 0; i < 60; i += 1) { const m = mail().slice(after).filter((x) => x.to === to && (x.subject + x.words).includes(has)).at(-1); if (m) return m; await new Promise((r) => setTimeout(r, 50)); } throw new Error(`No email to ${to} with "${has}"`); };
  return { site, dir, mail, mailTo, clock, sql: (q) => { const t = sql(q); return t ? JSON.parse(t) : []; }, stop: () => { try { process.kill(-php.pid); } catch { /* Gone already. */ } fs.rmSync(dir, { recursive: true, force: true }); } };
};

/** Someone using the website without a browser. */
exports.person = (site, always = {}) => {
  let cookie = '';
  /** Customers and the team each have a cookie. */
  const put = (v) => { cookie = [...cookie.split('; ').filter((c) => c && c.split('=')[0] !== v.split('=')[0]), ...(/=(deleted)?$/.test(v) ? [] : [v])].join('; '); };
  const call = async (method, at, body, headers = {}) => {
    const r = await fetch(`${site}/${at}`, { method, body, headers: { ...(cookie && { cookie }), ...(method === 'POST' && { 'X-Malete': '1' }), ...(me.side && { 'X-Side': me.side }), ...always, ...headers } });
    for (const c of r.headers.getSetCookie()) { const v = c.split(';')[0]; if (/^malete(_team)?=/.test(v)) put(v); }
    return r;
  };
  const json = async (r) => ({ status: r.status, ...(await r.json()) });
  const me = {
    /** Which of their shops it's about. */
    side: '',
    call, get cookie() { return cookie; }, set cookie(c) { cookie = c; },
    get: async (at) => json(await call('GET', `api/${at}`)),
    post: async (at, body = {}) => json(await call('POST', `api/${at}`, JSON.stringify(body), { 'Content-Type': 'application/json' })),
    photo: async (kind = 'photo', bytes = exports.png()) => { const f = new FormData(); f.set('kind', kind); f.set('file', new Blob([bytes]), 'a.png'); return json(await call('POST', 'api/upload/photo', f)); },
    video: async (bytes = exports.mp4()) => {
      const u = await me.post('upload/video', { size: bytes.length });
      if (u.error) return u;
      let at = 0, r;
      while (at < bytes.length) { r = await json(await call('POST', `api/upload/piece?id=${u.id}&at=${at}`, bytes.subarray(at, at + 40000))); if (r.error) return r; at = r.has; }
      return r;
    },
  };
  return me;
};

const crc = (b) => { const o = Buffer.alloc(4); o.writeUInt32BE(zlib.crc32(b)); return o; };
const chunk = (t, d) => { const n = Buffer.alloc(4), b = Buffer.concat([Buffer.from(t), d]); n.writeUInt32BE(d.length); return Buffer.concat([n, b, crc(b)]); };
/** A picture of a few boxes, on one colour. No two are the same. */
exports.png = (w = 320, h = 320, rgb = [138, 42, 48]) => {
  const head = Buffer.alloc(13); head.writeUInt32BE(w, 0); head.writeUInt32BE(h, 4); head[8] = 8; head[9] = 2;
  const some = (n) => Math.floor(Math.random() * n), rows = Array.from({ length: h }, () => Buffer.concat([Buffer.from([0]), ...Array(w).fill(Buffer.from(rgb))]));
  for (let n = 0; n < 14; n += 1) { const x = some(w * .8), y = some(h * .8), c = [some(256), some(256), some(256)]; for (let j = y; j < Math.min(h, y + h / 5); j += 1) for (let i = x; i < Math.min(w, x + w / 5); i += 1) rows[j].set(c, 1 + 3 * i); }
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', zlib.deflateSync(Buffer.concat(rows))), chunk('IEND', Buffer.alloc(0))]);
};
/** Starts like a real MP4, which is what the server looks at. */
exports.mp4 = (size = 100000) => Buffer.concat([Buffer.from([0, 0, 0, 24]), Buffer.from('ftypmp42'), Buffer.from([0, 0, 0, 0]), Buffer.from('mp42isom'), Buffer.alloc(size - 24, 7)]);
