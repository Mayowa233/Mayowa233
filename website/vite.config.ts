import preact from '@preact/preset-vite';
import { defineConfig, type Connect, type Plugin } from 'vite';

/** Sends every address that isn't a file to the seller app, as .htaccess does on the server. */
const pages = (): Plugin => {
  const rewrite: Connect.NextHandleFunction = (req, _res, next) => {
    const path = (req.url ?? '/').split('?')[0];
    if (path !== '/' && !path.includes('.') && !path.startsWith('/@')) req.url = '/seller.html';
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
  build: {
    target: 'es2020',
    assetsInlineLimit: 0,
    rollupOptions: { input: { home: 'index.html', seller: 'seller.html' } },
  },
});
