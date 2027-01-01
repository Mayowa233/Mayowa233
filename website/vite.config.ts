import preact from '@preact/preset-vite';
import { defineConfig, type Connect, type Plugin } from 'vite';

/** Gives each address its page, as .htaccess does on the server. */
const pages = (): Plugin => {
  const rewrite: Connect.NextHandleFunction = (req, _res, next) => {
    const path = (req.url ?? '/').split('?')[0];
    if (path !== '/' && !path.includes('.') && !/^\/(@|api\/|media\/|private\/)/.test(path)) req.url = `/${/^\/(vis-ghf1|drive|privacy|terms|biker-terms|delete-account)(\/|$)/.exec(path)?.[1] ?? 'seller'}.html`;
    next();
  };
  return {
    name: 'pages',
    configureServer: (s) => void s.middlewares.use(rewrite),
    configurePreviewServer: (s) => void s.middlewares.use(rewrite),
  };
};

export default defineConfig({
  plugins: [pages(), preact({ prefreshEnabled: false })],
  appType: 'mpa',
  // While working on the pages, PHP runs beside Vite. See README.
  server: { proxy: Object.fromEntries(['/api', '/media', '/private'].map((p) => [p, 'http://localhost:8099'])) },
  build: {
    // Many phones here are a few years old. Newer grammar is rewritten for them, and src/old.ts adds what's missing.
    target: ['chrome70', 'edge79', 'firefox68', 'safari12.1', 'ios12.2'],
    assetsInlineLimit: 0,
    rollupOptions: { input: { home: 'index.html', soon: 'soon.html', seller: 'seller.html', drive: 'drive.html', admin: 'vis-ghf1.html', privacy: 'privacy.html', terms: 'terms.html', bikerTerms: 'biker-terms.html', gone: 'delete-account.html' } },
  },
});
