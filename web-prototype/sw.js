// يخلّي التطبيق يشتغل بدون إنترنت: الواجهة والخطوط والسور اللي اتفتحت قبل كده
const SHELL = 'sakina-shell-v1', DATA = 'sakina-data-v1';
const FILES = ['./', 'index.html', 'app.js', 'prayer.js', 'azkar.js', 'manifest.json', 'icon.svg'];

self.addEventListener('install', e => { e.waitUntil(caches.open(SHELL).then(c => c.addAll(FILES))); self.skipWaiting(); });
self.addEventListener('activate', e => e.waitUntil(self.clients.claim()));

self.addEventListener('fetch', e => {
  const url = new URL(e.request.url);
  if (e.request.method !== 'GET') return;
  const external = url.origin !== location.origin;
  if (external) {
    // الخطوط وبيانات المصحف: من الكاش أولًا، ولو مش موجودة تتجاب وتتحفظ
    e.respondWith(caches.open(DATA).then(async c => {
      const hit = await c.match(e.request);
      if (hit) return hit;
      const res = await fetch(e.request);
      if (res.ok || res.type === 'opaque') c.put(e.request, res.clone());
      return res;
    }));
  } else {
    // ملفات التطبيق: من الشبكة أولًا عشان التحديثات، والكاش احتياطي
    e.respondWith(fetch(e.request).then(res => {
      const copy = res.clone(); caches.open(SHELL).then(c => c.put(e.request, copy)); return res;
    }).catch(() => caches.match(e.request)));
  }
});
