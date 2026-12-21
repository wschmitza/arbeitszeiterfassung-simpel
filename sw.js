// Offline-Fähigkeit: erst Netz (damit Updates sofort ankommen), bei fehlendem Netz aus dem Zwischenspeicher.
const CACHE = 'zeit-v12'
const DATEIEN = ['./', 'index.html', 'app.css', 'js/app.js', 'js/daten.js', 'js/export.js', 'js/format.js',
  'manifest.webmanifest', 'icons/icon.svg', 'icons/apple-touch-icon.png', 'icons/icon-192.png', 'icons/icon-512.png',
  'vendor/jspdf.umd.min.js', 'vendor/jspdf.plugin.autotable.min.js']

self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(DATEIEN)).then(() => self.skipWaiting()))
})
self.addEventListener('activate', (e) => {
  e.waitUntil(caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim()))
})
self.addEventListener('fetch', (e) => {
  const req = e.request
  if (req.method !== 'GET') return
  e.respondWith(
    fetch(req).then((res) => {
      if (res.ok || res.type === 'opaque') { const kopie = res.clone(); caches.open(CACHE).then((c) => c.put(req, kopie)) }
      return res
    }).catch(() => caches.match(req, { ignoreSearch: req.mode === 'navigate' }).then((r) => r || caches.match('index.html')))
  )
})
