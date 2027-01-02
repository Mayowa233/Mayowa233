# Regom Finance website

Static site for regomfinance.com.ng. `node build.mjs` writes it to `dist/`; upload the contents of `dist/` to `public_html`.

- `src/site.mjs`: phone numbers, address, team, menu, header, footer
- `src/pages.mjs`: loan products and the words on every page
- `src/assets/`: styles, script, fonts, pictures (photographs from Pexels, portraits from the client)

- `src/assets/js/ribbon.js`: the moving silk ribbon (WebGL). Phones without WebGL simply do not show it
- `src/assets/fonts/naira-*`: a naira sign drawn to match, because Funnel Display and Funnel Sans do not have one

The application form opens WhatsApp on 0901 998 8801 with the answers written out. Nothing is stored on the site.
