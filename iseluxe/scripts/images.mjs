// Downloads the photos from Pexels (free licence) and writes WebP copies to public/img.
// Usage: npm run images            (only fetches what is missing)
import sharp from 'sharp';
import { existsSync, mkdirSync, writeFileSync } from 'node:fs';

export const photos = {
  gantry: 41396654, van: 10874956, poster: 4913828, toteman: 6786907,
  press: 40241484, roll: 280104, ink: 6620997, plotter: 20042067, letterpress: 6621000,
  wrap: 10126665, wrapedge: 10126663, film: 20051464,
  embroidery: 16430929, embroiderer: 32641546, hoop: 37194318, threads: 19644395,
  screen: 27893067, heatpress: 33650427,
  computervillage: 16155217, market: 37405042, lagos: 38784179, sunset: 30583818,
  swatches: 9421350, samples: 37663439, stationery: 7718658, notebook: 6568927,
  tote: 6787035, toteshoulder: 6786904,
  phone: 41075746, store: 11297769, cases: 34444234,
  kitchen: 7027762, fridge: 35618205,
  office: 38139708, openoffice: 7534175, blueoffice: 6794934,
  technician: 32588555, acrepair: 5463583,
  candles: 30156896, table: 33598240, drapes: 2099021, speaker: 29708266, conference: 33411205,
  delivery: 6407446, caller: 5685959, lagoswoman: 30677594, yellowboard: 36519146,
};
const blank = { gantry: [[523, 183], [1000, 114], [1000, 340], [523, 376]] };
const widths = [480, 960, 1600];
mkdirSync('public/img', { recursive: true });
const sizes = {};
for (const [name, id] of Object.entries(photos)) {
  const src = `https://images.pexels.com/photos/${id}/pexels-photo-${id}.jpeg?auto=compress&cs=tinysrgb&w=2000`;
  const res = await fetch(src);
  if (!res.ok) throw new Error(`${name} ${id}: ${res.status}`);
  let buf = Buffer.from(await res.arrayBuffer());
  const { width, height } = await sharp(buf).metadata();
  if (blank[name]) { // Take the colour cast out of the blank surface, so printed colours stay true in its shadows.
    const pts = blank[name].map(([x, y]) => `${(x * width) / 1000},${(y * width) / 1000}`).join(' ');
    const mask = Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}"><polygon points="${pts}" fill="#fff"/></svg>`);
    const grey = await sharp(buf).greyscale().toColourspace('srgb').linear(1.12, 0).ensureAlpha().composite([{ input: mask, blend: 'dest-in' }]).png().toBuffer();
    buf = await sharp(buf).composite([{ input: grey }]).png().toBuffer();
  }
  sizes[name] = [width, height];
  for (const w of widths) {
    const out = `public/img/${name}-${w}.webp`;
    if (!existsSync(out)) await sharp(buf).resize({ width: w, withoutEnlargement: true }).webp({ quality: w === 1600 ? 70 : 72 }).toFile(out);
  }
  console.log(name, width, height);
}
writeFileSync('src/data/photo-sizes.json', JSON.stringify(sizes));
