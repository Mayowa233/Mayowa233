// Everything a client might ask to change lives here.
export const SITE_URL = 'https://glad-darkgreen-gazelle-69.hostingersite.com';

export const site = {
  name: 'ISELUXE Emporium',
  legal: 'ISELUXE Emporium Limited',
  slogan: 'Beyond Branding with Peace of Mind',
  rc: '10008256',
  founder: 'Gideon Onoseta Iyasele',
  // The number every form and WhatsApp button sends to, in international format without "+".
  whatsapp: '2348075080104',
  phones: ['0807 508 0104', '0813 655 5890', '0912 304 3670', '0818 371 8139'],
  email: 'iseluxeemporium.ng@yahoo.com',
  handle: '@iseluxe.ng',
  instagram: 'https://www.instagram.com/iseluxe.ng',
  area: 'Ojodu Berger, Lagos',
  map: 'https://www.google.com/maps/search/?api=1&query=Ojodu+Berger+Lagos+Nigeria',
  vision:
    "To become Africa's most trusted one-stop, multi-sector business brand, delivering premium innovative solutions, quality products and exceptional services across Nigeria and beyond.",
  mission:
    'To empower businesses and individuals with dependable, premium luxury products and professional services that elevate their brand image, through innovation, quality assurance, strategic partnerships and precision. We tell their story, and deliver lasting value and exceptional customer relationships.',
};

export const wa = (text: string) => `https://wa.me/${site.whatsapp}?text=${encodeURIComponent(text)}`;
export const tel = (n: string) => `tel:+234${n.replace(/\D/g, '').slice(1)}`;
