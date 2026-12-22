// Downloads the photos from Pexels (free licence) and writes WebP copies to public/img.
// Usage: npm run images
import sharp from 'sharp';
import { existsSync, mkdirSync, writeFileSync } from 'node:fs';

const photos = {
  wrap: 10126665, wrapedge: 10126663, film: 20051464, plotter: 20042067, samples: 37663439, poster: 4913828, gantry: 41396654,
  embroiderer: 32641546, heatpress: 33650427, toteman: 6786907, notebook: 6568927,
  store: 11297769, kitchen: 7027762, openoffice: 7534175, technician: 32588555, drapes: 2099021, delivery: 6407446,
};
mkdirSync('public/img', { recursive: true });
const sizes = {};
for (const [name, id] of Object.entries(photos)) {
  const res = await fetch(`https://images.pexels.com/photos/${id}/pexels-photo-${id}.jpeg?auto=compress&cs=tinysrgb&w=2000`);
  if (!res.ok) throw new Error(`${name} ${id}: ${res.status}`);
  const buf = Buffer.from(await res.arrayBuffer());
  const { width, height } = await sharp(buf).metadata();
  sizes[name] = [width, height];
  for (const w of [480, 960, 1600]) {
    const out = `public/img/${name}-${w}.webp`;
    if (!existsSync(out)) await sharp(buf).resize({ width: w, withoutEnlargement: true }).webp({ quality: 72 }).toFile(out);
  }
}
writeFileSync('src/data/photo-sizes.json', JSON.stringify(sizes));
