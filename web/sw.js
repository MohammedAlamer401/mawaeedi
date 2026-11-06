// عامل خدمة «مواعيدي»: يعرض التذكيرات القادمة من الخادم، ويشغّل التطبيق دون إنترنت.
'use strict';

const CACHE = 'mawaeedi-v1';

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE).then((cache) => cache.addAll(['./', 'index.html', 'manifest.json']).catch(() => {})),
  );
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim()),
  );
});

// الشبكة أولاً (حتى تصل التحديثات)، ثم النسخة المحفوظة عند انقطاع الإنترنت.
self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin || url.pathname.startsWith('/api/')) return;

  event.respondWith(
    fetch(request)
      .then((response) => {
        if (response.ok) {
          const copy = response.clone();
          caches.open(CACHE).then((cache) => cache.put(request, copy));
        }
        return response;
      })
      .catch(async () => {
        const cached = await caches.match(request, { ignoreSearch: true });
        if (cached) return cached;
        if (request.mode === 'navigate') {
          const shell = await caches.match('index.html');
          if (shell) return shell;
        }
        return Response.error();
      }),
  );
});

self.addEventListener('push', (event) => {
  let data = {};
  try {
    data = event.data ? event.data.json() : {};
  } catch (_) {
    data = { title: 'مواعيدي', body: event.data ? event.data.text() : '' };
  }
  const title = data.title || 'مواعيدي';
  event.waitUntil(
    self.registration.showNotification(title, {
      body: data.body || '',
      tag: data.id != null ? `appointment-${data.id}` : undefined,
      lang: 'ar',
      dir: 'rtl',
      icon: 'icons/Icon-192.png',
      badge: 'icons/Icon-192.png',
      data: { id: data.id },
    }),
  );
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  event.waitUntil(
    self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((windows) => {
      for (const client of windows) {
        if ('focus' in client) return client.focus();
      }
      return self.clients.openWindow('./');
    }),
  );
});
