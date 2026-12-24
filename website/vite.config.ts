import preact from '@preact/preset-vite';
import { defineConfig, type Connect, type Plugin } from 'vite';

/** Gives each address its page, as .htaccess does on the server. */
const pages = (): Plugin => {
  const rewrite: Connect.NextHandleFunction = (req, _res, next) => {
    const path = (req.url ?? '/').split('?')[0];
    if (path !== '/' && !path.includes('.') && !/^\/(@|api\/|media\/|private\/)/.test(path)) req.url = `/${/^\/(team|drive|privacy|terms)(\/|$)/.exec(path)?.[1] ?? 'seller'}.html`;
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
    target: 'es2020',
    assetsInlineLimit: 0,
    rollupOptions: { input: { home: 'index.html', seller: 'seller.html', drive: 'drive.html', team: 'team.html', privacy: 'privacy.html', terms: 'terms.html' } },
  },
});
