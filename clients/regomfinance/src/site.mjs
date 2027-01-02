// Shared facts and building blocks for every page.
export const site = {
  name: 'Regom Finance', url: 'https://regomfinance.com.ng',
  tagline: 'Your financial partner for a better tomorrow',
  phones: [{ show: '0916 468 5169', tel: '+2349164685169' }, { show: '0901 998 8801', tel: '+2349019988801' }],
  wa: '2349019988801', // the number known to be on WhatsApp
  hours: 'Monday to Saturday, 8am to 6pm',
  address: ['Plot 12, Ademakun Street', 'Fadugba-Akanni Close, Dalemo Estate', 'Lagos'],
};
export const map = 'https://www.google.com/maps/search/?api=1&query=' + encodeURIComponent('Ademakun Street, Dalemo Estate, Lagos');
export const waLink = (t) => `https://wa.me/${site.wa}?text=${encodeURIComponent(t)}`;

export const team = [
  { img: 'regina-ominyi', name: 'Ms. Regina Inyangbe Ominyi', role: 'CEO / Director', pos: '50% 0%', w: 800, h: 1000 },
  { img: 'babafemi-fadugba-akanni', name: 'Mr. Fadugba-Akanni Babafemi', role: 'Deputy Director', pos: '55% 0%', w: 1000, h: 1250 },
  { img: 'ruth-ominyi', name: 'Ms. Ominyi Ruth Onayi', role: 'Board Member', pos: '49% 0%', w: 810, h: 713 },
  { img: 'timothy-nwakama', name: 'Mr. Timothy Nwakama', role: 'Consultant / Accountant', pos: '50% 0%', w: 702, h: 779 },
];

export const nav = [
  ['/loans/', 'Loans'], ['/business-support/', 'Business support'], ['/how-it-works/', 'How it works'],
  ['/calculator/', 'Calculator'], ['/about/', 'About'], ['/contact/', 'Contact'],
];

export const pic = (n, alt, { sizes = '100vw', cls = '', lazy = true, pos = '', w = [760, 1600], dim = [1600, 1067] } = {}) =>
  `<img class="${cls}" src="/assets/img/${n}-s.webp" srcset="/assets/img/${n}-s.webp ${w[0]}w, /assets/img/${n}.webp ${w[1]}w" sizes="${sizes}" width="${dim[0]}" height="${dim[1]}" alt="${alt}"${lazy ? ' loading="lazy"' : ' fetchpriority="high"'} decoding="async"${pos ? ` style="object-position:${pos}"` : ''}>`;
export const tall = { w: [620, 1000], dim: [1000, 1400] };

// A picture that arrives the way the logo's bars stand: gold first, then the photo, with a climbing top edge.
export const rise = (inner, cls = '') => `<div class="rise ${cls}"><div class="rise-in">${inner}</div></div>`;

const portrait = (p) => rise(`<img src="/assets/img/${p.img}.webp" alt="${p.name}, ${p.role} of Regom Finance" width="${p.w}" height="${p.h}" loading="lazy" decoding="async" style="object-position:${p.pos}">`, 'portrait');
export const teamRow = () => `<ul class="people">${team.map((p) => `<li>${portrait(p)}<h3>${p.name}</h3><p>${p.role}</p></li>`).join('')}</ul>`;

/* ---------- the ribbon from the logo, as a real variable-width shape ---------- */
const bez = (p, t) => { const u = 1 - t; return [0, 1].map((i) => u ** 3 * p[0][i] + 3 * u * u * t * p[1][i] + 3 * u * t * t * p[2][i] + t ** 3 * p[3][i]); };
export function ribbon(segs, width) {
  const pts = []; const n = 40;
  segs.forEach((s, k) => { for (let i = k ? 1 : 0; i <= n; i++) pts.push(bez(s, i / n)); });
  const L = []; const R = []; const last = pts.length - 1;
  pts.forEach((p, i) => {
    const a = pts[Math.max(0, i - 1)]; const b = pts[Math.min(last, i + 1)];
    const d = Math.hypot(b[0] - a[0], b[1] - a[1]); const w = width(i / last) / 2;
    const nx = -(b[1] - a[1]) / d; const ny = (b[0] - a[0]) / d;
    L.push([p[0] + nx * w, p[1] + ny * w]); R.unshift([p[0] - nx * w, p[1] - ny * w]);
  });
  const f = (q) => q.map((v) => v.toFixed(1)).join(' ');
  return {
    shape: 'M' + [...L, ...R].map(f).join('L') + 'Z',
    line: `M${f(segs[0][0])}` + segs.map((s) => `C${s.slice(1).map(f).join(' ')}`).join(''),
  };
}
const lerp = (stops) => (t) => { for (let i = 1; i < stops.length; i++) if (t <= stops[i][0]) { const [a, x] = stops[i - 1]; const [b, y] = stops[i]; const k = (t - a) / (b - a); const e = k * k * (3 - 2 * k); return x + (y - x) * e; } return stops.at(-1)[1]; };

export function heroArt() {
  const r = ribbon([
    [[250, 232], [90, 300], [-30, 430], [-6, 560]],
    [[-6, 560], [20, 710], [250, 760], [460, 668]],
    [[460, 668], [650, 585], [775, 440], [838, 214]],
  ], lerp([[0, 2], [0.36, 84], [0.62, 66], [1, 46]]));
  const bars = [
    ['tailor', 108, 452, 'xMidYMid', 'A tailor smiling at his sewing machine', 620],
    ['shopkeeper', 318, 300, 'xMidYMid', 'A shopkeeper leaning on the counter of his grocery store', 620],
    ['market-woman', 528, 148, 'xMidYMid', 'A market trader standing in front of her fruit stall', 760],
  ];
  const W = 192; const S = 62;
  const box = { tailor: [-48, 421, 525, 700], shopkeeper: [102, 88, 567, 850], 'market-woman': [210, -128, 727, 1090] };
  return `<svg class="art" viewBox="-70 20 1010 840" preserveAspectRatio="xMidYMax meet" role="img" aria-label="Three rising bars, each a window onto a Nigerian small business, with a gold arrow climbing around them">
<defs>
<linearGradient id="g" gradientUnits="userSpaceOnUse" x1="-20" y1="500" x2="860" y2="180"><stop offset="0" stop-color="#d97601"/><stop offset=".3" stop-color="#ffd21f"/><stop offset=".52" stop-color="#e99a06"/><stop offset=".78" stop-color="#ffc90f"/><stop offset="1" stop-color="#ffb800"/></linearGradient>
<linearGradient id="gb" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffcf14"/><stop offset="1" stop-color="#d97601"/></linearGradient>
<mask id="draw" maskUnits="userSpaceOnUse" x="-100" y="0" width="1100" height="900"><path id="draw-line" d="${r.line}" fill="none" stroke="#fff" stroke-width="130"/></mask>
${bars.map(([, x, y], i) => `<clipPath id="b${i}"><path d="M${x} ${y + S}L${x + W} ${y}V1400H${x}Z"/></clipPath>`).join('')}
</defs>
${bars.map(([n, x, y], i) => { const b = box[n]; return `<g class="bar"><path class="edge" d="M${x + 12} ${y + S - 4}L${x + W + 12} ${y - 4}V1400H${x + 12}Z" fill="#b96300"/><g clip-path="url(#b${i})"><rect x="${x}" y="860" width="${W}" height="540" fill="#04188a"/><image href="/assets/img/${n}-s.webp" x="${b[0]}" y="${b[1]}" width="${b[2]}" height="${b[3]}" preserveAspectRatio="xMidYMid slice"/><path class="gold" d="M${x - 2} ${y + S - 2}L${x + W + 2} ${y - 2}V1400H${x - 2}Z" fill="url(#gb)"/></g></g>`; }).join('')}
<g mask="url(#draw)"><path d="${r.shape}" fill="url(#g)"/></g>
<g id="tip" transform="translate(838 214) rotate(-74.5)"><path d="M-26 -80L126 0L-26 80L-8 0Z" fill="#ffbe0a"/><path d="M-26 80L126 0L-8 0Z" fill="#e79302"/></g>
</svg>`;
}

// Short gold stroke used once per inner page, beside the title.
export const arc = () => { const r = ribbon([[[6, 150], [180, 190], [400, 140], [548, 40]]], lerp([[0, 2], [0.6, 20], [1, 16]])); return `<svg class="arc" viewBox="0 0 620 200" aria-hidden="true"><path class="arc-body" d="${r.shape}"/><path class="arc-tip" d="M526 20L606 0L570 74L556 42Z"/></svg>`; };

const icon = {
  phone: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6.6 3.5 9 3l2 4.6-2 1.6c1 2.3 2.5 3.8 4.8 4.8l1.6-2L20 14l-.5 2.4c-.3 1.6-1.6 2.7-3.2 2.5C9.900 18.200 5.800 14.100 5 7.700 4.800 5.900 5.300 3.800 6.600 3.500Z" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"/></svg>',
};

const header = (path) => `<a class="skip" href="#main">Skip to content</a>
<header class="top"><div class="wrap top-in">
<a class="brand" href="/" aria-label="Regom Finance, home"><img class="brand-mark" src="/assets/img/logo-mark.webp" width="420" height="195" alt=""><img class="brand-words" src="/assets/img/logo-words.webp" width="640" height="143" alt=""></a>
<nav class="links" aria-label="Main">${nav.map(([h, t]) => `<a href="${h}"${h === path ? ' aria-current="page"' : ''}>${t}</a>`).join('')}</nav>
<a class="btn btn-sm" href="/apply/">Apply</a>
<button class="burger" aria-expanded="false" aria-controls="menu"><span class="sr">Menu</span><i></i><i></i><i></i></button>
</div></header>
<div class="menu" id="menu" hidden><nav aria-label="Menu">${[['/', 'Home'], ...nav, ['/team/', 'Our people'], ['/faqs/', 'Questions']].map(([h, t]) => `<a href="${h}"${h === path ? ' aria-current="page"' : ''}>${t}</a>`).join('')}</nav>
<p>${site.phones.map((p) => `<a href="tel:${p.tel}">${p.show}</a>`).join('<br>')}</p></div>`;

const closing = () => `<section class="close">
${pic('lagos-bridge', '', { cls: 'close-bg', dim: [1600, 1200] })}
<div class="wrap close-in"><h2>Tell us what you need the money to do.</h2>
<p>It takes about two minutes to send the details. A person reads them and calls you back.</p>
<div class="acts"><a class="btn" href="/apply/">Start an application</a><a class="btn btn-line" href="tel:${site.phones[0].tel}">${icon.phone}${site.phones[0].show}</a></div></div></section>`;

const footer = () => `<footer class="foot"><div class="wrap foot-in">
<div class="foot-logo"><img src="/assets/img/logo-full.webp" width="900" height="647" alt="Regom Finance. Your financial partner for a better tomorrow. Trust, support, growth, prosperity." loading="lazy"></div>
<div><h2>Talk to us</h2><p>${site.phones.map((p) => `<a class="num" href="tel:${p.tel}">${p.show}</a>`).join('')}</p><address>${site.address.join('<br>')}</address><p class="hrs">${site.hours}</p></div>
<nav aria-label="Services"><h2>Services</h2><a href="/loans/">Loans</a><a href="/business-support/">Business support</a><a href="/calculator/">Repayment calculator</a><a href="/apply/">Apply</a></nav>
<nav aria-label="Company"><h2>Company</h2><a href="/about/">About</a><a href="/team/">Our people</a><a href="/how-it-works/">How it works</a><a href="/faqs/">Questions</a><a href="/contact/">Contact</a></nav>
</div><div class="wrap legal"><p>&copy; ${new Date().getFullYear()} Regom Finance</p><nav aria-label="Legal"><a href="/responsible-borrowing/">Responsible borrowing</a><a href="/privacy/">Privacy</a><a href="/terms/">Terms</a></nav></div></footer>`;

export function layout({ path, title, desc, body, close = true, home = false, noindex = false, v }) {
  const ld = { '@context': 'https://schema.org', '@type': 'FinancialService', name: site.name, url: site.url, slogan: site.tagline, image: site.url + '/og.jpg', logo: site.url + '/assets/img/logo-full.webp', telephone: site.phones.map((p) => p.tel), openingHours: 'Mo-Sa 08:00-18:00', address: { '@type': 'PostalAddress', streetAddress: 'Plot 12, Ademakun Street, Fadugba-Akanni Close, Dalemo Estate', addressLocality: 'Lagos', addressCountry: 'NG' } };
  const full = home ? title : `${title} | Regom Finance`;
  return `<!doctype html>
<html lang="en-NG"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${full}</title><meta name="description" content="${desc}">
${noindex ? '<meta name="robots" content="noindex">' : `<link rel="canonical" href="${site.url}${path}">`}
<meta name="theme-color" content="#ffffff"><meta property="og:type" content="website"><meta property="og:site_name" content="Regom Finance"><meta property="og:title" content="${full}"><meta property="og:description" content="${desc}"><meta property="og:url" content="${site.url}${path}"><meta property="og:image" content="${site.url}/og.jpg"><meta name="twitter:card" content="summary_large_image">
<link rel="icon" href="/favicon.png" type="image/png"><link rel="apple-touch-icon" href="/apple-touch-icon.png">
<link rel="preload" href="/assets/fonts/archivo.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="/assets/css/site.css?v=${v}">
<script>document.documentElement.classList.add('js')</script>
${home ? `<script type="application/ld+json">${JSON.stringify(ld)}</script><script defer src="/assets/js/gsap.min.js"></script><script defer src="/assets/js/ScrollTrigger.min.js"></script>` : ''}
<script defer src="/assets/js/site.js?v=${v}"></script></head>
<body${home ? ' class="home"' : ''}>${header(path)}<main id="main">${body}</main>${close ? closing() : ''}${footer()}</body></html>`;
}
export const phead = (h1, lead, side, cls = '') => `<section class="phead ${cls}"><div class="wrap phead-in"><div class="phead-t"><h1>${h1}</h1><p class="lead">${lead}</p></div><div class="phead-s">${side}</div></div></section>`;
export { icon };
