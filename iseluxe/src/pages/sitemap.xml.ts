import { SITE_URL } from '../data/site';
import { services } from '../data/services';
export const GET = () => {
  const paths = ['', 'services/', ...services.map((s) => `services/${s.slug}/`), 'try-your-name/', 'gallery/', 'how-we-work/', 'artwork-guide/', 'about/', 'faq/', 'quote/', 'contact/', 'privacy/', 'terms/'];
  return new Response(`<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${paths.map((p) => `<url><loc>${SITE_URL}/${p}</loc></url>`).join('\n')}\n</urlset>\n`, { headers: { 'Content-Type': 'application/xml' } });
};
