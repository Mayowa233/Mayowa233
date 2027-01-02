// node build.mjs  ->  writes the finished website to dist/
import { cpSync, mkdirSync, rmSync, writeFileSync, readFileSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { layout, site } from './src/site.mjs';
import { pages } from './src/pages.mjs';
const root = dirname(fileURLToPath(import.meta.url)); const out = join(root, 'dist');
rmSync(out, { recursive: true, force: true });
cpSync(join(root, 'src/static'), out, { recursive: true });
cpSync(join(root, 'src/assets'), join(out, 'assets'), { recursive: true });
const v = createHash('sha1').update(readFileSync(join(out, 'assets/css/site.css'))).update(readFileSync(join(out, 'assets/js/site.js'))).update(readFileSync(join(out, 'assets/js/ribbon.js'))).digest('hex').slice(0, 8);
for (const p of pages) {
  const f = join(out, p.path.endsWith('/') ? p.path + 'index.html' : p.path);
  mkdirSync(dirname(f), { recursive: true }); writeFileSync(f, layout({ ...p, v }));
}
const list = pages.filter((p) => !p.noindex).map((p) => `<url><loc>${site.url}${p.path}</loc></url>`).join('');
writeFileSync(join(out, 'sitemap.xml'), `<?xml version="1.0" encoding="UTF-8"?><urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">${list}</urlset>`);
writeFileSync(join(out, 'robots.txt'), `User-agent: *\nAllow: /\nSitemap: ${site.url}/sitemap.xml\n`);
console.log(pages.length, 'pages', v);
