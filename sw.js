// Offline-Fähigkeit: erst Netz (damit Updates sofort ankommen), bei fehlendem Netz aus dem Zwischenspeicher.
// Eigene Dateien immer am Browser-Zwischenspeicher vorbei: GitHub Pages erlaubt dort 10 Minuten alte Kopien.
const CACHE = 'zeit-v27' // Nummer auch in index.html (#version) hochzählen
const DATEIEN = ['./', 'index.html', 'app.css', 'js/abgleich.js', 'js/app.js', 'js/daten.js', 'js/export.js', 'js/format.js', 'js/sprache.js', 'js/zusammen.js',
  'manifest.webmanifest', 'manifest.en.webmanifest', 'icons/icon.svg', 'icons/apple-touch-icon.png', 'icons/icon-192.png', 'icons/icon-512.png',
  'vendor/jspdf.umd.min.js', 'vendor/jspdf.plugin.autotable.min.js', 'vendor/jsQR.min.js']

self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(DATEIEN.map((f) => new Request(f, { cache: 'reload' })))).then(() => self.skipWaiting()))
})
self.addEventListener('activate', (e) => {
  e.waitUntil(caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim()))
})
self.addEventListener('fetch', (e) => {
  const req = e.request
  if (req.method !== 'GET') return
  e.respondWith(
    (new URL(req.url).origin === location.origin ? fetch(req, { cache: 'no-cache' }) : fetch(req)).then((res) => {
      if (res.ok || res.type === 'opaque') { const kopie = res.clone(); caches.open(CACHE).then((c) => c.put(req, kopie)) }
      return res
    }).catch(() => caches.match(req, { ignoreSearch: req.mode === 'navigate' }).then((r) => r || caches.match('index.html')))
  )
})
