// A line to a server that breaks the way phone networks do: node test/rough_line.cjs <server> <port> [seed] [how many in 100]
const http = require('http');
const [, , to, port, seed = '1', bad = '35'] = process.argv, server = new URL(to);
let x = +seed * 7919 + 13; const dice = (n) => { x = (x * 1103515245 + 12345) % 2147483648; return Math.floor((x / 2147483648) * n); };
const seen = {};
http.createServer((q, a) => {
  const luck = dice(100) < +bad ? ['dropped', 'lost', 'cut', 'page', 'sick', 'late', 'slow'][dice(7)] : 'fine';
  seen[luck] = (seen[luck] || 0) + 1;
  if (luck === 'dropped') return q.socket.destroy();
  if (luck === 'page' || luck === 'sick') { q.resume(); a.writeHead(luck === 'page' ? 200 : 503, { 'Content-Type': 'text/html' }); return a.end('<!doctype html><title>Welcome</title>'); }
  const body = []; q.on('data', (d) => body.push(d)); q.on('error', () => {}); q.on('end', () => {
    const r = http.request({ host: server.hostname, port: server.port, path: q.url, method: q.method, headers: { ...q.headers, host: server.host } }, (s) => {
      const all = []; s.on('data', (d) => all.push(d)); s.on('end', () => {
        const out = Buffer.concat(all);
        if (luck === 'lost') return q.socket.destroy();
        const say = () => { if (q.socket.destroyed) return; a.writeHead(s.statusCode, { ...s.headers, 'content-length': out.length, connection: 'close' }); if (luck === 'cut' && out.length > 1) { a.write(out.subarray(0, out.length >> 1), () => q.socket.destroy()); } else a.end(out); };
        luck === 'late' ? setTimeout(say, 2600) : luck === 'slow' ? setTimeout(say, 200 + dice(500)) : say();
      });
    });
    r.on('error', () => q.socket.destroy()); r.end(Buffer.concat(body));
  });
}).on('clientError', (_, s) => s.destroy()).listen(+port, '127.0.0.1', () => console.log('ready'));
process.on('SIGTERM', () => { console.log(JSON.stringify(seen)); process.exit(0); });
