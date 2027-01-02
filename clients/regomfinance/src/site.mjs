// Shared facts and building blocks for every page.
export const site = {
  name: 'Regom Finance', url: 'https://regomfinance.com.ng',
  tagline: 'Your financial partner for a better tomorrow',
  phones: [{ show: '0916 468 5169', tel: '+2349164685169' }, { show: '0901 998 8801', tel: '+2349019988801' }],
  wa: '2349019988801', // the number known to be on WhatsApp
  hours: 'Monday to Saturday, 8am&nbsp;to&nbsp;6pm',
  address: ['Plot 12, Ademakun Street', 'Fadugba-Akanni Close, Dalemo Estate', 'Lagos'],
};
export const map = 'https://www.google.com/maps/search/?api=1&query=' + encodeURIComponent('Ademakun Street, Dalemo Estate, Lagos');
export const waLink = (t) => `https://wa.me/${site.wa}?text=${encodeURIComponent(t)}`;

export const team = [
  { img: 'regina-ominyi', name: 'Ms. Regina Inyangbe Ominyi', role: 'CEO / Director', tint: 'a' },
  { img: 'babafemi-fadugba-akanni', name: 'Mr. Fadugba-Akanni Babafemi', role: 'Deputy Director', tint: 'b' },
  { img: 'ruth-ominyi', name: 'Ms. Ominyi Ruth Onayi', role: 'Board Member', tint: 'c' },
  { img: 'timothy-nwakama', name: 'Mr. Timothy Nwakama', role: 'Consultant / Accountant', tint: 'd' },
];
export const nav = [
  ['/loans/', 'Loans'], ['/business-support/', 'Business support'], ['/how-it-works/', 'How it works'],
  ['/calculator/', 'Calculator'], ['/about/', 'About'], ['/contact/', 'Contact'],
];
export const pic = (n, alt, { sizes = '100vw', cls = '', lazy = true, pos = '', w = [760, 1600], dim = [1600, 1067] } = {}) =>
  `<img${cls ? ` class="${cls}"` : ''} src="/assets/img/${n}-s.webp" srcset="/assets/img/${n}-s.webp ${w[0]}w, /assets/img/${n}.webp ${w[1]}w" sizes="${sizes}" width="${dim[0]}" height="${dim[1]}" alt="${alt}"${lazy ? ' loading="lazy"' : ' fetchpriority="high"'} decoding="async"${pos ? ` style="object-position:${pos}"` : ''}>`;
export const tall = { w: [620, 1000], dim: [1000, 1400] };

const ic = (d) => `<svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round">${d}</svg>`;
export const icon = {
  go: ic('<path d="M7 17 17 7M8.500 7H17v8.500"/>'), tick: ic('<path d="m5.500 12.500 4.200 4.200L18.500 7.800"/>'), plus: ic('<path d="M12 5v14M5 12h14"/>'),
};

// Words rise one after another. Screen readers get the sentence once.
export const title = (t, tag = 'h2', attrs = '') => { let i = 0; return `<${tag} class="tt rv" ${attrs}><span class="sr">${t}</span><span aria-hidden="true">${t.split(' ').map((w) => `<span class="w"><span style="--i:${i++}">${w}</span></span>`).join(' ')}</span></${tag}>`; };
export const btn = (href, t, cls = '', attrs = '') => `<a class="btn ${cls}" href="${href}" ${attrs}>${t}</a>`;
export const media = (inner, cls = '') => `<div class="media ${cls}">${inner}</div>`;
export const face = (p, lazy = true) => `<div class="face t-${p.tint}"><img src="/assets/img/${p.img}.webp" alt="${p.name}, ${p.role} of Regom Finance" width="880" height="1100"${lazy ? ' loading="lazy"' : ''} decoding="async"></div>`;
export const people = (l = team, h = 'h3') => `<ul class="people n${l.length}">${l.map((p) => `<li class="rv">${face(p)}<${h}>${p.name}</${h}><p>${p.role}</p></li>`).join('')}</ul>`;

const brand = '<a class="brand" href="/" aria-label="Regom Finance, home"><img src="/assets/img/mark.webp" width="434" height="223" alt=""><span>Regom Finance</span></a>';
const header = (path) => `<a class="skip" href="#main">Skip to content</a>
<header class="top"><div class="top-in">${brand}
<nav class="links" aria-label="Main">${nav.map(([h, t]) => `<a href="${h}"${h === path ? ' aria-current="page"' : ''}>${t}</a>`).join('')}</nav>
${btn('/apply/', 'Apply', 'sm')}
<button class="burger" aria-expanded="false" aria-controls="menu" aria-label="Menu"><i></i><i></i><i></i></button></div></header>
<div class="menu" id="menu" hidden><nav aria-label="Menu">${[['/', 'Home'], ...nav, ['/team/', 'Our people'], ['/faqs/', 'Questions']].map(([h, t], i) => `<a style="--i:${i}" href="${h}"${h === path ? ' aria-current="page"' : ''}>${t}</a>`).join('')}</nav><p>${site.phones.map((p) => `<a href="tel:${p.tel}">${p.show}</a>`).join('')}</p></div>`;

const closing = () => `<section class="close"><canvas class="silk" data-silk="1" aria-hidden="true"></canvas><div class="wrap">${title('Tell us what you need the money to do.')}<p class="rv">It takes about two minutes. A person reads it and calls you back.</p><div class="acts rv">${btn('/apply/', 'Start an application')}${btn(`tel:${site.phones[0].tel}`, `Call ${site.phones[0].show}`, 'soft')}</div></div></section>`;

const footer = () => `<footer class="foot"><div class="wrap"><div class="foot-in">
<div class="foot-l"><img src="/assets/img/logo-full.webp" width="900" height="647" alt="Regom Finance. Your financial partner for a better tomorrow." loading="lazy"></div>
<nav aria-label="Services"><h2>Services</h2><a href="/loans/">Loans</a><a href="/business-support/">Business support</a><a href="/calculator/">Calculator</a><a href="/apply/">Apply</a></nav>
<nav aria-label="Company"><h2>Company</h2><a href="/about/">About</a><a href="/team/">Our people</a><a href="/how-it-works/">How it works</a><a href="/faqs/">Questions</a><a href="/contact/">Contact</a></nav>
<div><h2>Visit or call</h2>${site.phones.map((p) => `<a href="tel:${p.tel}">${p.show}</a>`).join('')}<address>${site.address.join('<br>')}</address><p>${site.hours}</p></div>
</div><div class="legal"><p>&copy; ${new Date().getFullYear()} Regom Finance</p><nav aria-label="Legal"><a href="/responsible-borrowing/">Responsible borrowing</a><a href="/privacy/">Privacy</a><a href="/terms/">Terms</a></nav></div></div></footer>`;

export function layout({ path, title: tt, desc, body, close = true, home = false, noindex = false, silk = false, v }) {
  const ld = { '@context': 'https://schema.org', '@type': 'FinancialService', name: site.name, url: site.url, slogan: site.tagline, image: site.url + '/og.jpg', logo: site.url + '/assets/img/logo-full.webp', telephone: site.phones.map((p) => p.tel), openingHours: 'Mo-Sa 08:00-18:00', address: { '@type': 'PostalAddress', streetAddress: 'Plot 12, Ademakun Street, Fadugba-Akanni Close, Dalemo Estate', addressLocality: 'Lagos', addressCountry: 'NG' } };
  const full = home ? tt : `${tt} | Regom Finance`;
  return `<!doctype html>
<html lang="en-NG"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${full}</title><meta name="description" content="${desc}">
${noindex ? '<meta name="robots" content="noindex">' : `<link rel="canonical" href="${site.url}${path}">`}
<meta name="theme-color" content="#ffffff"><meta property="og:type" content="website"><meta property="og:site_name" content="Regom Finance"><meta property="og:title" content="${full}"><meta property="og:description" content="${desc}"><meta property="og:url" content="${site.url}${path}"><meta property="og:image" content="${site.url}/og.jpg"><meta name="twitter:card" content="summary_large_image">
<link rel="icon" href="/favicon.png" type="image/png"><link rel="apple-touch-icon" href="/apple-touch-icon.png">
<link rel="preload" href="/assets/fonts/funnel-display.woff2" as="font" type="font/woff2" crossorigin><link rel="preload" href="/assets/fonts/funnel-sans.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="/assets/css/site.css?v=${v}"><script>document.documentElement.classList.add('js')</script>
${home ? `<script type="application/ld+json">${JSON.stringify(ld)}</script>` : ''}
<script defer src="/assets/js/lenis.min.js"></script>${close || silk ? `<script defer src="/assets/js/ribbon.js?v=${v}"></script>` : ''}<script defer src="/assets/js/site.js?v=${v}"></script></head>
<body>${header(path)}<main id="main">${body}</main>${close ? closing() : ''}${footer()}</body></html>`;
}
export const phead = (h1, lead, m = '') => `<section class="ph"><div class="wrap"><div class="ph-t">${title(h1, 'h1')}<p class="lead rv">${lead}</p></div>${m}</div></section>`;
