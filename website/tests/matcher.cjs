/** Stands in for the matching program. Say what it should answer, and read what it was asked. */
const http = require('node:http');

exports.matcher = async () => {
  const me = { asked: [], says: null, url: '' };
  const server = http.createServer((q, r) => {
    let body = '';
    q.on('data', (d) => { body += d; });
    q.on('end', () => {
      const sent = JSON.parse(body), at = q.url.split('/').at(-1);
      me.asked.push({ at, key: q.headers['x-key'], ...sent });
      const a = (typeof me.says === 'function' ? me.says({ at, ...sent }) : me.says) ?? {};
      if (a.status) { r.writeHead(a.status); return r.end('No'); }
      r.writeHead(200, { 'Content-Type': 'application/json' });
      return r.end(JSON.stringify(at === 'look' ? { looks: a.looks ?? '' } : a.wait ? { wait: true } : { score: a.score ?? 88, items: a.items ?? (sent.items ?? []).map(() => ({ score: a.score ?? 88 })), notes: a.notes ?? [] }));
    });
  });
  await new Promise((y) => server.listen(0, '127.0.0.1', y));
  me.url = `http://127.0.0.1:${server.address().port}`;
  me.stop = () => server.close();
  return me;
};
/** A picture a phone would take from a video. */
exports.jpeg = (w = 300) => require('node:child_process').execFileSync('php', ['-r', `$i=imagecreatetruecolor(${w},200);imagejpeg($i);`]).toString('base64');
