// ============================================================
//  MANTIA CMMS — Service Worker (modo offline)
//
//  Estrategias:
//   · App shell (HTML/CSS/JS locales): precache + stale-while-revalidate
//   · Navegación: network-first con fallback al caché
//   · Supabase REST (GET): network-first con fallback al caché
//     → permite consultar en modo lectura los datos ya visitados
//   · Supabase Storage + CDNs + fuentes: cache-first
//
//  El caché de datos se limpia al cerrar sesión (mensaje CLEAR_DATA).
// ============================================================

const VERSION     = 'v2.1.1';
const SHELL_CACHE = `mantia-shell-${VERSION}`;
const DATA_CACHE  = 'mantia-data-v1';
const MEDIA_CACHE = 'mantia-media-v1';

const SHELL_ASSETS = [
  'login.html',
  'dashboard.html',
  'activos.html',
  'ordenes.html',
  'mantenimientos.html',
  'planes.html',
  'reportes.html',
  'usuarios.html',
  'configuracion.html',
  'cambiar-password.html',
  'legal.html',
  'css/main.css',
  'js/config.js',
  'js/supabase-client.js',
  'js/auth.js',
  'js/nav.js',
  'js/utils.js',
  'js/plan.js',
  'js/formbuilder.js',
  'js/app.js',
  'js/qrcode.min.js',
  'favicon.svg',
  'manifest.json',
];

// ── Install: precachear el shell (tolerante a fallos individuales) ──
self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(SHELL_CACHE).then((cache) =>
      Promise.allSettled(SHELL_ASSETS.map((asset) => cache.add(asset)))
    ).then(() => self.skipWaiting())
  );
});

// ── Activate: limpiar versiones antiguas del shell ──
self.addEventListener('activate', (event) => {
  const keep = [SHELL_CACHE, DATA_CACHE, MEDIA_CACHE];
  event.waitUntil(
    caches.keys().then((keys) =>
      Promise.all(keys.filter((k) => !keep.includes(k)).map((k) => caches.delete(k)))
    ).then(() => self.clients.claim())
  );
});

// ── Mensajes desde la app ──
self.addEventListener('message', (event) => {
  if (!event.data) return;
  if (event.data.type === 'SKIP_WAITING') self.skipWaiting();
  if (event.data.type === 'CLEAR_DATA') {
    event.waitUntil(
      Promise.all([caches.delete(DATA_CACHE), caches.delete(MEDIA_CACHE)])
    );
  }
});

// ── Helpers de estrategia ──

async function networkFirst(request, cacheName, fallbackUrl) {
  const cache = await caches.open(cacheName);
  try {
    const response = await fetch(request);
    if (response && response.ok) cache.put(request, response.clone());
    return response;
  } catch (err) {
    const cached = await cache.match(request, { ignoreVary: true });
    if (cached) return cached;
    if (fallbackUrl) {
      const fallback = await cache.match(fallbackUrl);
      if (fallback) return fallback;
    }
    throw err;
  }
}

async function staleWhileRevalidate(request, cacheName) {
  const cache = await caches.open(cacheName);
  const cached = await cache.match(request, { ignoreVary: true });
  const network = fetch(request)
    .then((response) => {
      if (response && response.ok) cache.put(request, response.clone());
      return response;
    })
    .catch(() => cached);
  return cached || network;
}

async function cacheFirst(request, cacheName) {
  const cache = await caches.open(cacheName);
  const cached = await cache.match(request, { ignoreVary: true });
  if (cached) return cached;
  const response = await fetch(request);
  if (response && response.ok) cache.put(request, response.clone());
  return response;
}

// ── Fetch: enrutar según origen y tipo ──
self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;

  const url = new URL(request.url);

  // Navegación entre páginas → network-first, fallback al shell cacheado
  if (request.mode === 'navigate') {
    event.respondWith((async () => {
      try {
        return await networkFirst(request, SHELL_CACHE);
      } catch (e) {
        // Cloudflare Pages usa URLs limpias: probar con .html
        const cache = await caches.open(SHELL_CACHE);
        const path = url.pathname.replace(/\/$/, '');
        const withHtml = await cache.match(path.endsWith('.html') ? path : `${path || '/login'}.html`.replace(/^\//, ''));
        return withHtml || cache.match('login.html');
      }
    })());
    return;
  }

  // Recursos propios (css/js/svg/manifest) → stale-while-revalidate
  if (url.origin === self.location.origin) {
    event.respondWith(staleWhileRevalidate(request, SHELL_CACHE));
    return;
  }

  // Supabase REST → network-first con fallback (lectura offline)
  if (url.hostname.endsWith('.supabase.co') && url.pathname.startsWith('/rest/v1/')) {
    event.respondWith(networkFirst(request, DATA_CACHE));
    return;
  }

  // Supabase Storage (imágenes, documentos) → cache-first
  if (url.hostname.endsWith('.supabase.co') && url.pathname.startsWith('/storage/v1/')) {
    event.respondWith(cacheFirst(request, MEDIA_CACHE));
    return;
  }

  // Fuentes y CDNs → cache-first
  if (
    url.hostname === 'fonts.googleapis.com' ||
    url.hostname === 'fonts.gstatic.com' ||
    url.hostname === 'cdnjs.cloudflare.com' ||
    url.hostname === 'cdn.jsdelivr.net' ||
    url.hostname === 'esm.sh'
  ) {
    event.respondWith(cacheFirst(request, MEDIA_CACHE));
    return;
  }
});
