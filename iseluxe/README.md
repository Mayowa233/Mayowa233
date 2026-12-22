# ISELUXE Emporium website

A static site built with Astro. Every form opens WhatsApp with the message typed out; there is no server or database.

```sh
npm install
npm run dev
npm run build    # writes dist/, which goes in public_html
npm test         # uses the built site in a real browser (needs Playwright)
BASE=https://example.com npm test   # same checks on the live site
```

| To change | Edit |
| --- | --- |
| WhatsApp number, phones, email, address, RC number, vision, mission, web address | `src/data/site.ts` |
| Services and their text | `src/data/services.ts` |
| Gallery pictures | `src/data/gallery.ts` |
| Photos | `scripts/images.mjs`, then `npm run images` |
| The 3D set at the top of the home page (sign, bag, mug, cards, vinyl) | `src/scripts/kit.ts`, mark outline in `src/data/mark.ts` |
| Colours, type, spacing and corner sizes | the `:root` block in `src/styles/global.css` |
| Where the name sits on the billboard, van, sign, poster and bag | `src/data/scenes.ts` |

The gallery uses stock photos and says so. Replace them with real ISELUXE jobs when there are some.

Photos are from Pexels (free licence, IDs in `scripts/images.mjs`). Typefaces are Funnel Display, Funnel Sans, Abril Fatface and
Kaushan Script (SIL Open Font License, texts in `public/fonts`). The logo belongs to ISELUXE Emporium Limited.
