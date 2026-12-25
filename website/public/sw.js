// Shows an alert when the server says something happened. The words are asked for here, so they never pass through anyone else.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));
self.addEventListener('push', (e) => e.waitUntil((async () => {
  let n = null;
  try { n = (await (await fetch('/api/push/latest', { credentials: 'include' })).json()).notice; } catch { /* No connection. */ }
  n ??= { title: 'Malete Marketplace', body: 'Something new is waiting for you.', url: '/today' };
  await self.registration.showNotification(n.title, { body: n.body, icon: '/icon-192.png?2', badge: '/icon-badge.png', tag: n.url, renotify: true, vibrate: [200, 100, 200, 100, 400], data: n.url });
})()));
self.addEventListener('notificationclick', (e) => {
  e.notification.close();
  e.waitUntil((async () => {
    const to = new URL(e.notification.data || '/', self.location.origin).href;
    for (const c of await self.clients.matchAll({ type: 'window', includeUncontrolled: true })) if (c.url === to) return c.focus();
    return self.clients.openWindow(to);
  })());
});
