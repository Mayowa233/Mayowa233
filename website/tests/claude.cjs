/** Stands in for Claude, so the tests cost nothing. Say what it should answer, and read what it was asked. */
const http = require('node:http');

const fine = { size: 'fits', why: 'It fits in a delivery box.', seen: 'A pair of headphones on a table.', problems: [] };
exports.claude = async () => {
  const me = { asked: [], says: null, url: '' };
  const server = http.createServer((q, r) => {
    let body = '';
    q.on('data', (d) => { body += d; });
    q.on('end', () => {
      const sent = JSON.parse(body);
      me.asked.push({ at: q.url, headers: q.headers, ...sent });
      const a = typeof me.says === 'function' ? me.says(sent) : me.says ?? {};
      if (a.status) { r.writeHead(a.status, { 'Content-Type': 'application/json' }); return r.end(JSON.stringify({ type: 'error', error: { type: 'api_error', message: a.message ?? 'No' } })); }
      const keys = Object.keys(sent.output_config.format.schema.properties), text = a.text ?? JSON.stringify(Object.fromEntries(keys.map((k) => [k, a[k] ?? fine[k]])));
      r.writeHead(200, { 'Content-Type': 'application/json' });
      r.end(JSON.stringify({ id: 'msg_1', type: 'message', role: 'assistant', model: sent.model, content: [{ type: 'thinking', thinking: '', signature: 'x' }, { type: 'text', text }], stop_reason: a.stop ?? 'end_turn', stop_sequence: null, usage: { input_tokens: 1, output_tokens: 1 } }));
    });
  });
  await new Promise((y) => server.listen(0, '127.0.0.1', y));
  me.url = `http://127.0.0.1:${server.address().port}`;
  me.stop = () => server.close();
  return me;
};
/** Looks like a real key, and isn't one. */
exports.fakeKey = 'sk-ant-only-for-tests-000000000000';
