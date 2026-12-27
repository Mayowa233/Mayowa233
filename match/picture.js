/** Finding the item in a photo, and cutting it out. Plain arithmetic on pixels, so there's nothing to install for it. */
'use strict';
const jpeg = require('jpeg-js');

/** A picture is {w, h, d}: red, green and blue for each spot, from 0 to 255. */
function open(bytes) {
  const p = jpeg.decode(bytes, { useTArray: true, formatAsRGBA: false, maxResolutionInMP: 4, maxMemoryUsageInMB: 160 });
  return { w: p.width, h: p.height, d: p.data };
}

/** The middle of a tall or wide picture. People keep what they're showing there. "cut" says which sides were left out. */
function middle(p) {
  const { w, h } = p;
  if (h > w * 1.15) return { x: 0, y: (h - w) >> 1, s: w, t: w, cut: 'y' };
  if (w > h * 1.15) return { x: (w - h) >> 1, y: 0, s: h, t: h, cut: 'x' };
  return whole(p);
}
/** All of it. The finder sees it squeezed into a square, and doesn't mind. */
function whole(p) { return { x: 0, y: 0, s: p.w, t: p.h, cut: '' }; }

/** For each spot in a row of n, which spots of the old picture it covers, and how much of each. */
function covers(from, size, n, most) {
  const k = size / n, out = [];
  for (let i = 0; i < n; i += 1) {
    const list = [];
    if (k >= 1) {
      const a = from + i * k, b = a + k;
      for (let j = Math.floor(a); j < b; j += 1) list.push([j, (Math.min(b, j + 1) - Math.max(a, j)) / k]);
    } else {
      const c = from + (i + 0.5) * k - 0.5, j = Math.floor(c), f = c - j;
      list.push([j, 1 - f], [j + 1, f]);
    }
    out.push(list.map(([j, a]) => [j >= 0 && j < most ? j : -1, a]).filter(([, a]) => a > 0));
  }
  return out;
}
/** Part of a picture at another size. What's outside the picture is grey. */
function resize(p, x, y, sw, sh, n, fill = 128) {
  const C = covers(x, sw, n, p.w), R = covers(y, sh, n, p.h), out = new Float32Array(n * n * 3), row = new Float32Array(n * 3);
  const kept = new Map();
  const across = (j) => {
    let r = kept.get(j);
    if (r) return r;
    r = new Float32Array(n * 3);
    for (let i = 0; i < n; i += 1) {
      let a = 0, b = 0, c = 0;
      for (const [q, k] of C[i]) { if (q < 0) { a += fill * k; b += fill * k; c += fill * k; } else { const at = 3 * (j * p.w + q); a += p.d[at] * k; b += p.d[at + 1] * k; c += p.d[at + 2] * k; } }
      r[3 * i] = a; r[3 * i + 1] = b; r[3 * i + 2] = c;
    }
    kept.set(j, r); if (kept.size > 3) kept.delete(kept.keys().next().value);
    return r;
  };
  for (let i = 0; i < n; i += 1) {
    row.fill(0);
    for (const [j, k] of R[i]) { if (j < 0) for (let q = 0; q < row.length; q += 1) row[q] += fill * k; else { const r = across(j); for (let q = 0; q < row.length; q += 1) row[q] += r[q] * k; } }
    out.set(row, i * n * 3);
  }
  return out;
}

const SEE = Number(process.env.SEE) || 224, READ = 256;
/** What the item finder wants to see. */
function forFinder(p, m) {
  const a = resize(p, m.x, m.y, m.s, m.t, SEE), n = SEE * SEE, out = new Float32Array(3 * n), mean = [0.485, 0.456, 0.406], by = [0.229, 0.224, 0.225];
  let most = 1;
  for (let i = 0; i < a.length; i += 1) if (a[i] > most) most = a[i];
  for (let i = 0; i < n; i += 1) for (let c = 0; c < 3; c += 1) out[c * n + i] = (a[3 * i + c] / most - mean[c]) / by[c];
  return out;
}

/** The parts of the finder's answer that belong to the item, and the square around them. Null when it saw nothing. "past" says it goes on past a side that was left out. */
function item(answer, m) {
  const n = SEE, N = n * n;
  let lo = Infinity, hi = -Infinity;
  for (let i = 0; i < N; i += 1) { if (answer[i] < lo) lo = answer[i]; if (answer[i] > hi) hi = answer[i]; }
  const over = lo + (hi - lo) * 0.5, name = new Int32Array(N), size = [0], todo = new Int32Array(N);
  for (let s = 0; s < N; s += 1) {
    if (name[s] || answer[s] <= over) continue;
    const id = size.length; let top = 0, count = 0;
    todo[top++] = s; name[s] = id;
    while (top) {
      const i = todo[--top], x = i % n, y = (i - x) / n; count += 1;
      for (let dy = -1; dy < 2; dy += 1) for (let dx = -1; dx < 2; dx += 1) {
        const X = x + dx, Y = y + dy, j = Y * n + X;
        if (X >= 0 && Y >= 0 && X < n && Y < n && !name[j] && answer[j] > over) { name[j] = id; todo[top++] = j; }
      }
    }
    size.push(count);
  }
  if (size.length < 2) return null;
  const least = 0.15 * Math.max(...size), mask = new Float32Array(N);
  let x0 = n, x1 = 0, y0 = n, y1 = 0, area = 0;
  for (let i = 0; i < N; i += 1) if (name[i] && size[name[i]] > least) { const x = i % n, y = (i - x) / n; mask[i] = 1; area += 1; if (x < x0) x0 = x; if (x >= x1) x1 = x + 1; if (y < y0) y0 = y; if (y >= y1) y1 = y + 1; }
  if (area / N < 0.01) return null;
  let past = 0;
  if (m.cut) for (const e of [0, n - 1]) { let k = 0; for (let i = 0; i < n; i += 1) k += m.cut === 'x' ? mask[i * n + e] : mask[e * n + i]; past = Math.max(past, k / n); }
  // A square on the picture, which isn't one on the mask when the picture was squeezed.
  const kx = m.s / n, ky = m.t / n, side = Math.max((x1 - x0) * kx, (y1 - y0) * ky) * 1.12, sx = side / kx, sy = side / ky;
  return { mask, x: (x0 + x1 - sx) / 2, y: (y0 + y1 - sy) / 2, sx, sy, area: area / N, hi, past };
}

/** The mask at the size of the cut-out, with a soft edge. */
function edge(it) {
  const n = READ, out = new Float32Array(n * n);
  const at = (x, y) => (x >= 0 && y >= 0 && x < SEE && y < SEE ? it.mask[y * SEE + x] : 0);
  for (let i = 0; i < n; i += 1) for (let j = 0; j < n; j += 1) {
    const x = it.x + (j + 0.5) * it.sx / n - 0.5, y = it.y + (i + 0.5) * it.sy / n - 0.5, X = Math.floor(x), Y = Math.floor(y), f = x - X, g = y - Y;
    out[i * n + j] = (at(X, Y) * (1 - f) + at(X + 1, Y) * f) * (1 - g) + (at(X, Y + 1) * (1 - f) + at(X + 1, Y + 1) * f) * g;
  }
  const k = [0.0366, 0.1113, 0.2167, 0.2707, 0.2167, 0.1113, 0.0366], tmp = new Float32Array(n * n), keep = (v) => (v < 0 ? 0 : v >= n ? n - 1 : v);
  for (let i = 0; i < n; i += 1) for (let j = 0; j < n; j += 1) { let s = 0; for (let q = -3; q < 4; q += 1) s += k[q + 3] * out[i * n + keep(j + q)]; tmp[i * n + j] = s; }
  for (let i = 0; i < n; i += 1) for (let j = 0; j < n; j += 1) { let s = 0; for (let q = -3; q < 4; q += 1) s += k[q + 3] * tmp[keep(i + q) * n + j]; out[i * n + j] = Math.min(1, s * 1.6); }
  return out;
}

/** The item with what's around it, and the item alone on grey. */
function cut(p, m, it) {
  if (!it) { const all = resize(p, m.x, m.y, m.s, m.t, READ); return { crop: all, alone: all, on: null }; }
  const kx = m.s / SEE, ky = m.t / SEE, crop = resize(p, m.x + it.x * kx, m.y + it.y * ky, it.sx * kx, it.sy * ky, READ), on = edge(it), alone = new Float32Array(crop.length);
  for (let i = 0; i < on.length; i += 1) for (let c = 0; c < 3; c += 1) alone[3 * i + c] = crop[3 * i + c] * on[i] + 128 * (1 - on[i]);
  return { crop, alone, on };
}

/** Pictures in the shape the reader wants. */
function forReader(list) {
  const n = READ * READ, out = new Float32Array(list.length * 3 * n);
  list.forEach((a, k) => { for (let i = 0; i < n; i += 1) for (let c = 0; c < 3; c += 1) out[(3 * k + c) * n + i] = a[3 * i + c] / 127.5 - 1; });
  return out;
}

const line = new Float32Array(256).map((_, i) => { const v = i / 255; return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; });
const root = (t) => (t > 0.008856 ? Math.cbrt(t) : 7.787 * t + 16 / 116);
/** How much of the item is each colour. How light it is says little, because of the lamp and the camera. */
function colours(crop, on) {
  const n = 12, h = new Float32Array(n * n);
  let all = 0;
  for (let i = 0; i < READ * READ; i += 1) {
    if (on && on[i] < 0.6) continue;
    const [r, g, b] = [0, 1, 2].map((c) => line[Math.max(0, Math.min(255, Math.round(crop[3 * i + c])))]);
    const x = root((0.412453 * r + 0.35758 * g + 0.180423 * b) / 0.950456), y = root(0.212671 * r + 0.71516 * g + 0.072169 * b), z = root((0.019334 * r + 0.119193 * g + 0.950227 * b) / 1.088754);
    const A = Math.floor((500 * (x - y) + 64) / 128 * n), B = Math.floor((200 * (y - z) + 64) / 128 * n);
    if (A >= 0 && B >= 0 && A < n && B < n) { h[A * n + B] += 1; all += 1; }
  }
  if (all < 50) return null;
  // Close colours count as the same.
  const k = [0.0204, 0.2310, 0.4972, 0.2310, 0.0204], blur = (from, dx, dy) => { const to = new Float32Array(n * n); for (let a = 0; a < n; a += 1) for (let b = 0; b < n; b += 1) for (let q = -2; q < 3; q += 1) { const X = a + dx * q, Y = b + dy * q; if (X >= 0 && Y >= 0 && X < n && Y < n) to[a * n + b] += k[q + 2] * from[X * n + Y]; } return to; };
  const s = blur(blur(h, 1, 0), 0, 1), sum = s.reduce((a, b) => a + b, 0);
  return s.map((v) => Math.sqrt(v / sum));
}

/** How light a picture is, and how sharp its sharpest parts are, seen at the size of a phone's preview. */
function light(p) {
  const n = 440, k = Math.min(1, n / Math.max(p.w, p.h)), w = Math.max(8, Math.round(p.w * k)), h = Math.max(8, Math.round(p.h * k)), side = Math.max(w, h);
  const a = resize(p, 0, 0, side / k, side / k, side), g = (x, y) => { const i = 3 * (y * side + x); return (3 * a[i] + 6 * a[i + 1] + a[i + 2]) / 10; };
  let sum = 0, all = 0; const e = new Uint32Array(2048);
  for (let y = 1; y < h - 1; y += 1) for (let x = 1; x < w - 1; x += 1) { const v = g(x, y); sum += v; all += 1; e[Math.min(2047, Math.floor(Math.abs(4 * v - g(x - 1, y) - g(x + 1, y) - g(x, y - 1) - g(x, y + 1))))] += 1; }
  let left = all * 0.01, sharp = 2047; while (sharp > 0 && (left -= e[sharp]) > 0) sharp -= 1;
  return { light: sum / all, sharp };
}

module.exports = { open, middle, whole, forFinder, item, cut, forReader, colours, light, SEE, READ };
