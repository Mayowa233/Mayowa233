# ISELUXE Emporium website

A static site built with Astro. Every form opens WhatsApp with the message typed out; there is no server or database.

```sh
npm install
npm run dev
npm run build    # writes dist/, which goes in public_html
npm test         # uses the built site in a real browser (needs Playwright)
BASE=https://example.com npm test   # same checks on the live site
```

The design follows our other client sites: logo blue, navy, white and light grey, one photo per section, and no animation beyond hover.

| To change | Edit |
| --- | --- |
| WhatsApp number, phones, email, address, RC number, vision, mission, web address | `src/data/site.ts` |
| Services and their text | `src/data/services.ts` |
| Gallery pictures | `src/data/gallery.ts` |
| Photos | `scripts/images.mjs`, then `npm run images` |
| Colours | the `:root` block in `src/styles/global.css` |

The gallery uses stock photos and says so. Replace them with real ISELUXE jobs when there are some.

Photos are from Pexels (free licence, IDs in `scripts/images.mjs`). The typeface is Plus Jakarta Sans
(SIL Open Font License, text in `public/fonts`). The logo belongs to ISELUXE Emporium Limited.
