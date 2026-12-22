// The 3D set: ISELUXE's mark, with a sign, bag, mug, cards and a vinyl roll that print the visitor's name.
import {
  BackSide, BoxGeometry, CanvasTexture, CatmullRomCurve3, Color, CylinderGeometry, DirectionalLight, DoubleSide, ExtrudeGeometry, Float32BufferAttribute, Group, LatheGeometry, Mesh,
  MeshBasicMaterial, MeshPhysicalMaterial, MeshStandardMaterial, NeutralToneMapping, PCFShadowMap, PerspectiveCamera, PlaneGeometry, PMREMGenerator, Scene, ShadowMaterial, Shape, SRGBColorSpace, TubeGeometry, Vector2, Vector3, WebGLRenderer, type Object3D,
} from 'three';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
import { mark } from '../data/mark';
import type { Brand } from './brand';

const FACE: Record<string, string> = { archivo: '700 100px "Funnel Display",Arial', abril: '400 100px Abril,serif', kaushan: '400 100px Kaushan,cursive' };

/** A printed surface: the name set as large as it will go, on one to three lines. */
class Print {
  c = document.createElement('canvas'); t: CanvasTexture;
  constructor(public w: number, public h: number, public look: (b: Brand) => { bg: string | null; fg: string }, public pad = 0.1, public turn = 0) {
    this.c.width = w; this.c.height = h; this.t = new CanvasTexture(this.c); this.t.colorSpace = SRGBColorSpace; this.t.anisotropy = 8;
  }
  draw(b: Brand) {
    const g = this.c.getContext('2d')!, { bg, fg } = this.look(b); let { w, h } = this;
    g.setTransform(1, 0, 0, 1, 0, 0); g.clearRect(0, 0, w, h); if (bg) { g.fillStyle = bg; g.fillRect(0, 0, w, h); }
    if (this.turn) { g.translate(w / 2, h / 2); g.rotate(this.turn); [w, h] = [h, w]; g.translate(-w / 2, -h / 2); }
    g.font = FACE[b.font] || FACE.archivo; g.letterSpacing = b.font === 'archivo' ? '-3px' : '0px'; g.fillStyle = fg; g.textAlign = 'center'; g.textBaseline = 'alphabetic';
    const words = (b.name || 'Your name').split(/\s+/), W = w * (1 - this.pad * 2), H = h * (1 - this.pad * 2); let best = { k: 0, l: [''] };
    const wrap = (n: number) => { const out: string[] = []; let i = 0; const total = words.join(' ').length; for (let r = 0; r < n; r++) { let s = words[i++] ?? ''; while (i < words.length && words.length - i > n - r - 1 && (s + ' ' + words[i]).length <= Math.ceil(total / n) + 1) s += ' ' + words[i++]; if (r === n - 1) while (i < words.length) s += ' ' + words[i++]; out.push(s); } return out; };
    for (let n = 1; n <= Math.min(3, words.length); n++) { const l = wrap(n), k = Math.min(W / Math.max(...l.map((x) => g.measureText(x).width)), H / (n * 92)); if (k > best.k) best = { k, l }; }
    const { k, l } = best; g.translate(w / 2, h / 2); g.scale(k, k); l.forEach((s, i) => g.fillText(s, 0, (i - (l.length - 1) / 2) * 92 + 31)); this.t.needsUpdate = true;
  }
}

/** A blue studio with white soft boxes, so gloss picks up clean highlights. */
function studio() {
  const s = new Scene(), box = new BoxGeometry();
  const add = (c: string, k: number, p: number[], z: number[]) => { const m = new Mesh(box, new MeshBasicMaterial({ color: new Color(c).multiplyScalar(k) })); m.position.fromArray(p); m.scale.fromArray(z); m.lookAt(0, 0, 0); s.add(m); };
  const room = new Mesh(box, new MeshBasicMaterial({ color: new Color('#2f55d8').multiplyScalar(0.55), side: BackSide })); room.scale.setScalar(30); s.add(room);
  add('#ffffff', 9, [-7, 8, 6], [6, 6, 0.1]); add('#ffffff', 5, [0, 12, 0], [9, 5, 0.1]); add('#aeeaff', 7, [10, 3, 2], [1.4, 9, 0.1]); add('#ffffff', 5, [-10, 1, -2], [1.6, 9, 0.1]); add('#dfeaff', 2.2, [0, 2, 12], [12, 4, 0.1]);
  return s;
}

export function start(host: HTMLElement, first: Brand, calm: boolean, only = false) {
  const canvas = document.createElement('canvas'); canvas.setAttribute('aria-hidden', 'true');
  const r = new WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: 'high-performance' });
  r.outputColorSpace = SRGBColorSpace; r.toneMapping = NeutralToneMapping; r.toneMappingExposure = 1.05; r.shadowMap.enabled = true; r.shadowMap.type = PCFShadowMap;
  const scene = new Scene(), cam = new PerspectiveCamera(24, 1, 0.1, 60);
  const pm = new PMREMGenerator(r); scene.environment = pm.fromScene(studio(), 0.02).texture; scene.environmentIntensity = 0.62; pm.dispose();
  const sun = new DirectionalLight('#ffffff', 3.5); sun.position.set(-3.6, 7, 7.5); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); sun.shadow.radius = 7; sun.shadow.bias = -0.002; sun.shadow.normalBias = 0.05;
  Object.assign(sun.shadow.camera, { left: -6, right: 6, top: 6, bottom: -4, near: 1, far: 22 }); scene.add(sun);
  const rim = new DirectionalLight('#7fdcff', 1.6); rim.position.set(6, 4, -5); scene.add(rim);
  const floor = new Mesh(new PlaneGeometry(40, 40), new ShadowMaterial({ color: new Color('#000a5c'), opacity: 0.42 })); floor.rotation.x = -Math.PI / 2; floor.receiveShadow = true; scene.add(floor);

  const white = new MeshPhysicalMaterial({ color: '#ffffff', roughness: 0.34, clearcoat: 0.6, clearcoatRoughness: 0.25 });
  const gloss = new MeshPhysicalMaterial({ vertexColors: true, roughness: 0.2, metalness: 0.15, clearcoat: 1, clearcoatRoughness: 0.05 });
  const side = new MeshPhysicalMaterial({ color: '#0726c9', roughness: 0.18, metalness: 0.3, clearcoat: 1, clearcoatRoughness: 0.06 });
  const steel = new MeshStandardMaterial({ color: '#dfe5f2', roughness: 0.28, metalness: 1 });
  const cast = (o: Object3D) => { o.traverse((m) => { if ((m as Mesh).isMesh) { m.castShadow = true; m.receiveShadow = true; } }); return o; };
  const prints: Print[] = []; const print = (...a: ConstructorParameters<typeof Print>) => { const p = new Print(...a); prints.push(p); return p; };
  const onColour = (b: Brand) => ({ bg: b.bg, fg: b.fg }), lum = (c: string) => { const n = parseInt(c.slice(1), 16); return (0.3 * (n >> 16) + 0.59 * ((n >> 8) & 255) + 0.11 * (n & 255)) / 255; }, onWhite = (b: Brand) => ({ bg: '#ffffff', fg: lum(b.bg) < 0.6 ? b.bg : b.fg });
  const things: { g: Group; y: number; at: number; ry: number }[] = [];
  const put = (x: number, z: number, ry = 0) => { const g = new Group(); g.position.set(x, 0, z); g.rotation.y = ry; scene.add(g); things.push({ g, y: 1, at: things.length, ry }); return g; };

  // The mark
  const M = put(0.1, -0.7, -0.28), k = 3.5 / 200, top = new Color('#22d8ff'), mid = new Color('#0a7bff'), low = new Color('#1226e6');
  mark.forEach((p) => {
    const s = new Shape(p.map(([x, y]) => new Vector2((x - 108) * k, (200 - y) * k)));
    const g = new ExtrudeGeometry(s, { depth: 0.46, bevelEnabled: true, bevelThickness: 0.1, bevelSize: 0.085, bevelOffset: -0.085, bevelSegments: 4 }), at = g.attributes.position, col: number[] = [];
    for (let i = 0; i < at.count; i++) { const v = Math.min(1, Math.max(0, at.getY(i) / 3.4 + at.getX(i) * -0.05)), c = v > 0.5 ? mid.clone().lerp(top, (v - 0.5) * 2) : low.clone().lerp(mid, v * 2); col.push(c.r, c.g, c.b); }
    g.setAttribute('color', new Float32BufferAttribute(col, 3)); M.add(new Mesh(g, [gloss, side]));
  });
  // Round sign on a stand
  const S = put(2.35, -0.75, -0.42), sp = print(768, 768, onColour, 0.15, -Math.PI / 2);
  const drum = new Group(); drum.position.y = 2.15; S.add(drum);
  const faceM = new MeshPhysicalMaterial({ map: sp.t, roughness: 0.25, clearcoat: 0.8, emissive: '#ffffff', emissiveMap: sp.t, emissiveIntensity: 0.18 });
  const disc = new Mesh(new CylinderGeometry(0.88, 0.88, 0.27, 96), [white, faceM, white]); disc.rotation.set(Math.PI / 2, 0, 0); drum.add(disc);
  const ring = new Mesh(new CylinderGeometry(0.92, 0.92, 0.29, 96, 1, true), white); ring.rotation.x = Math.PI / 2; drum.add(ring);
  const pole = new Mesh(new CylinderGeometry(0.045, 0.045, 1.3, 24), steel); pole.position.y = 0.65; S.add(pole);
  const base = new Mesh(new CylinderGeometry(0.46, 0.46, 0.06, 64), steel); base.position.y = 0.03; S.add(base);
  // Carrier bag
  const B = put(1.72, 0.95, -0.2), bp = print(720, 900, onWhite, 0.13);
  const paper = new MeshStandardMaterial({ color: '#ffffff', roughness: 0.72 });
  const bag = new Mesh(new RoundedBoxGeometry(1.08, 1.34, 0.46, 3, 0.018), paper); bag.position.y = 0.67; B.add(bag);
  const bf = new Mesh(new PlaneGeometry(1.05, 1.31), new MeshStandardMaterial({ map: bp.t, roughness: 0.7 })); bf.position.set(0, 0.67, 0.2325); B.add(bf);
  const rope = new MeshStandardMaterial({ color: '#0a2bdc', roughness: 0.8 });
  [0.18, -0.18].forEach((z) => B.add(new Mesh(new TubeGeometry(new CatmullRomCurve3([[-0.24, 1.3], [-0.23, 1.52], [-0.12, 1.72], [0, 1.77], [0.12, 1.72], [0.23, 1.52], [0.24, 1.3]].map(([x, y]) => new Vector3(x, y, z))), 40, 0.02, 10), rope)));
  // Mug
  const C = put(-1.62, 0.95, 0.5), mp = print(1536, 512, (b) => ({ bg: b.bg, fg: b.fg }), 0.2);
  const prof = [[0, 0], [0.4, 0], [0.44, 0.03], [0.44, 0.96], [0.425, 0.985], [0.4, 0.97], [0.39, 0.93], [0.39, 0.1], [0, 0.08]].map(([x, y]) => new Vector2(x, y));
  C.add(new Mesh(new LatheGeometry(prof, 72), white));
  const wrap = new Mesh(new CylinderGeometry(0.4445, 0.4445, 0.84, 72, 1, true, -Math.PI * 0.5, Math.PI), new MeshPhysicalMaterial({ map: mp.t, roughness: 0.22, clearcoat: 1, clearcoatRoughness: 0.1 })); wrap.position.y = 0.5; C.add(wrap);
  const back = new Mesh(new CylinderGeometry(0.4445, 0.4445, 0.84, 72, 1, true, Math.PI * 0.5, Math.PI), new MeshPhysicalMaterial({ color: '#0a2bdc', roughness: 0.22, clearcoat: 1 })); back.position.y = 0.5; C.add(back);
  const grip = new Mesh(new TubeGeometry(new CatmullRomCurve3([[-0.42, 0.78], [-0.62, 0.79], [-0.74, 0.64], [-0.73, 0.4], [-0.6, 0.24], [-0.42, 0.23]].map(([x, y]) => new Vector3(x, y, 0))), 48, 0.06, 16), white); C.add(grip);
  // Vinyl on the roll, running towards the viewer
  const V = put(-2.35, -0.95, 0.34), vp = print(1200, 1500, onColour, 0.09);
  const roll = new Mesh(new CylinderGeometry(0.34, 0.34, 1.9, 64), new MeshPhysicalMaterial({ color: '#0a2bdc', roughness: 0.3, clearcoat: 0.7 })); roll.rotation.z = Math.PI / 2; roll.position.set(0, 2.5, 0); V.add(roll);
  const core = new Mesh(new CylinderGeometry(0.1, 0.1, 2.25, 32), steel); core.rotation.z = Math.PI / 2; core.position.y = 2.5; V.add(core);
  [-1.08, 1.08].forEach((x) => { const p = new Mesh(new CylinderGeometry(0.035, 0.035, 2.55, 20), steel); p.position.set(x, 1.27, 0); V.add(p); const f = new Mesh(new CylinderGeometry(0.03, 0.03, 0.9, 16), steel); f.rotation.x = Math.PI / 2; f.position.set(x, 0.03, 0); V.add(f); });
  const sheet = new PlaneGeometry(1.86, 2.55, 1, 60), pos = sheet.attributes.position;
  for (let i = 0; i < pos.count; i++) { const t = 1 - (pos.getY(i) + 1.275) / 2.55, d = t * 2.55; const turn = 2.12; if (d < turn) pos.setXYZ(i, pos.getX(i), 2.5 - d, 0.345); else { const e = d - turn; const q = Math.min(1, e / 0.5), a = q * Math.PI / 2; pos.setXYZ(i, pos.getX(i), 0.38 - Math.sin(a) * 0.36, 0.345 + (1 - Math.cos(a)) * 0.4); } }
  sheet.computeVertexNormals(); const vm = new MeshPhysicalMaterial({ map: vp.t, roughness: 0.32, clearcoat: 0.5, side: DoubleSide }); V.add(new Mesh(sheet, vm));
  // Business cards
  const K = put(0.1, 1.55, 0.18), kp = print(900, 540, onColour, 0.15), kw = print(900, 540, onWhite, 0.15);
  const card = (m: Print | null, x: number, y: number, z: number, ry: number) => { const g = new Group(); g.add(new Mesh(new RoundedBoxGeometry(0.95, 0.02, 0.57, 2, 0.008), white)); if (m) { const f = new Mesh(new PlaneGeometry(0.94, 0.56), new MeshStandardMaterial({ map: m.t, roughness: 0.5 })); f.rotation.x = -Math.PI / 2; f.position.y = 0.0106; g.add(f); } g.position.set(x, y, z); g.rotation.y = ry; K.add(g); return g; };
  for (let i = 0; i < 9; i++) card(null, 0, 0.011 + i * 0.021, 0, Math.sin(i * 5) * 0.03);
  card(kp, 0, 0.2, 0, 0.02); const lean = card(kw, 0.62, 0.17, 0.34, -0.3); lean.rotation.set(0.16, -0.32, 0.22); lean.position.set(0.66, 0.13, 0.26);

  things.forEach((t) => cast(t.g)); if (only) { things.slice(1).forEach((t) => t.g.removeFromParent()); things.length = 1; }
  // mark, sign, bag, mug, vinyl, cards: [x, z, turn] for wide and for tall frames
  const wide = [[0.1, -0.5, -0.28, 1], [2.85, -0.9, -0.36, 1], [2.1, 0.9, -0.24, 1], [-1.5, 1.2, 0.42, 1], [-2.8, -0.9, 0.36, 1], [0.2, 1.35, 0.16, 1]];
  const tall = [[0.02, -0.2, -0.28, 0.72], [1.25, -1.5, -0.3, 1.12], [1.02, 1.1, -0.3, 1], [-0.95, 1.2, 0.45, 1], [-1.25, -1.7, 0.25, 1.05], [0.05, 2.05, 0.14, 0.95]];
  const paint = (b: Brand) => { prints.forEach((p) => p.draw(b)); };
  paint(first);

  // Framing: beside the headline on wide screens, under it on tall ones.
  let W = 0, H = 0, tx = 0, ty = 0, px = 0, py = 0, sc = 0, dpr = Math.min(devicePixelRatio || 1, innerWidth < 800 ? 1.75 : 2);
  const aim = new Vector3();
  const size = () => {
    W = host.clientWidth; H = host.clientHeight; if (!W || !H) return;
    r.setPixelRatio(dpr); r.setSize(W, H, false); cam.aspect = W / H;
    const cs = getComputedStyle(host), n = (v: string, d: number) => parseFloat(cs.getPropertyValue(v)) || d;
    const x = n('--x', 0), y = n('--y', 0); (W / H < 0.95 ? tall : wide).forEach(([a, b, c, z], i) => { const o = things[i]; if (!o) return; if (only) { o.g.position.set(0, 0, 0); return; } o.g.position.x = a; o.g.position.z = b; o.ry = c; o.y = z; }); cam.setViewOffset(W, H, -x * W, -y * H, W, H);
    cam.userData.d = n('--d', only ? 11.5 : 13); cam.updateProjectionMatrix(); kick();
  };
  const view = () => {
    const d = cam.userData.d || 13, a = 0.08 + px * 0.16, e = 0.2 - py * 0.05 + sc * 0.1; aim.set(0, only ? 1.6 : 1.35, 0);
    cam.position.set(Math.sin(a) * Math.cos(e) * d, 1.35 + Math.sin(e) * d, Math.cos(a) * Math.cos(e) * d); cam.lookAt(aim);
  };
  const back2 = (t: number) => { const c = 1.35; return 1 + (c + 1) * (t - 1) ** 3 + c * (t - 1) ** 2; };
  let t0 = performance.now(), hop = -9e9, vis = true, raf = 0, last = 0, slow = 0, still = calm, seen = 0;
  const frame = (now: number) => {
    raf = 0; const T = (now - t0) / 1000; px += (tx - px) * 0.06; py += (ty - py) * 0.06;
    things.forEach(({ g, at, ry, y }) => {
      const p = calm ? 1 : Math.min(1, Math.max(0, (T - at * 0.11) / 0.95)), h = Math.min(1, Math.max(0, (now - hop - at * 55) / 620));
      g.scale.setScalar(Math.max(0.0001, (p >= 1 ? 1 : back2(p)) * y)); g.position.y = (1 - Math.min(1, p * 1.3)) ** 2 * 1.6 + (h < 1 ? Math.sin(h * Math.PI) * 0.2 : 0);
      g.rotation.y = ry + (1 - p) ** 2 * 1.4 + (h < 1 ? Math.sin(h * Math.PI) * 0.16 : 0) + (at === 0 && !calm ? Math.sin(Math.max(0, T - 1) * 0.55) * (only ? 0.7 : 0.34) : 0);
    });
    view(); r.render(scene, cam);
    if (!seen++) host.classList.add('ready');
    const gap = now - last; last = now;
    if (!calm && T > 2 && gap < 400) { slow += gap > 36 ? 1 : -0.5; slow = Math.max(0, slow); if (slow > 24) { slow = 0; if (dpr > 1) { dpr = Math.max(1, dpr - 0.5); size(); } else if (r.shadowMap.autoUpdate) { r.shadowMap.autoUpdate = false; } else still = true; } }
    const busy = !calm && (T < 2.2 || now - hop < 1300 || Math.abs(tx - px) + Math.abs(ty - py) > 0.004);
    if (vis && !document.hidden && (busy || !still)) kick();
  };
  const kick = () => { if (!raf) raf = requestAnimationFrame(frame); };
  new ResizeObserver(size).observe(host);
  new IntersectionObserver(([e]) => { vis = e.isIntersecting; if (vis) kick(); }).observe(host);
  document.addEventListener('visibilitychange', kick);
  if (!calm) {
    if (matchMedia('(hover:hover)').matches) addEventListener('pointermove', (e) => { tx = (e.clientX / innerWidth) * 2 - 1; ty = (e.clientY / innerHeight) * 2 - 1; kick(); }, { passive: true });
    addEventListener('scroll', () => { sc = Math.min(1, scrollY / innerHeight); kick(); }, { passive: true });
  }
  host.append(canvas); size();
  return { paint(b: Brand) { paint(b); if (!calm) hop = performance.now(); if (r.shadowMap.autoUpdate === false) r.shadowMap.needsUpdate = true; kick(); } };
}
