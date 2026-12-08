// Service worker for the installed Playground app. Its one job is to let the launcher open
// offline or on a poor connection; it never makes the page stale while the network is healthy.
//
// Scope: a worker controls only the folder it is served from, and GitHub Pages cannot send the
// Service-Worker-Allowed header that would widen it, so this one covers /playground/ only. The
// games and tools at /{repo}/ are NOT cached here: offline, they load only if their own repo
// ships a worker. (The manifest's scope is "/" so they still open inside the app window; that
// is a separate setting from this worker's scope.)
//
// Strategy:
//   - Our own files are network-first, so every launch gets the live page and the weekly date
//     refresh or any push shows up at once. The cached copy is used when the network fails, or
//     when it is slower than NAV_TIMEOUT_MS on a page we already have (the fresh copy still
//     lands in the cache for next time).
//   - Google Fonts are stale-while-revalidate: their URLs are versioned, and the page falls back
//     to system fonts anyway.
//
// Every project shares the iamyvj.github.io origin and so one CacheStorage. Caches here are
// named playground-*, and only those are ever deleted. A worker in another repo that deletes
// every cache but its own would wipe this one too; the launcher then just re-caches on the
// next online visit.
//
// Bump VERSION only when the list of shell files changes; content edits need no bump.

const VERSION = 'v1';
const CACHE = `playground-${VERSION}`;
const SHELL = [
  './',
  'manifest.webmanifest',
  'icons/icon-192.png',
  'icons/icon-512.png',
  'icons/apple-touch-icon.png'
];
const FONT_HOSTS = new Set(['fonts.googleapis.com', 'fonts.gstatic.com']);
const NAV_TIMEOUT_MS = 3000;

self.addEventListener('install', (event) => {
  event.waitUntil(caches.open(CACHE).then((c) => c.addAll(SHELL)).then(() => self.skipWaiting()));
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(
        keys.filter((k) => k.startsWith('playground-') && k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

// Pages are stored without their query string: links shared on social media arrive with a
// unique ?fbclid=… or utm_* each time, and keying on the full URL would keep one copy of the
// page per click. Every query on this page serves the same document.
function cacheKey(request) {
  if (request.mode !== 'navigate') return request;
  const url = new URL(request.url);
  url.search = '';
  url.hash = '';
  return url.href;
}

async function networkFirst(event) {
  const { request } = event;
  const cache = await caches.open(CACHE);
  const key = cacheKey(request);

  const network = fetch(request);
  // Registered now, while respondWith is still pending (waitUntil throws once the event has
  // finished), and before anything below reads the body, so the clone is always possible. It
  // keeps the worker alive to finish the write even when the timeout answers from the cache.
  event.waitUntil(network
    .then((res) => (res.ok ? cache.put(key, res.clone()) : undefined))
    .catch(() => {}));

  const cached = await cache.match(key);
  if (cached && request.mode === 'navigate') {
    // Weak signal: show the copy we have rather than a blank screen, once the wait gets long.
    const timeout = new Promise((resolve) => setTimeout(() => resolve(cached), NAV_TIMEOUT_MS));
    return Promise.race([network.catch(() => cached), timeout]);
  }
  try {
    return await network;
  } catch (err) {
    if (cached) return cached;
    if (request.mode === 'navigate') {
      const shell = await cache.match('./');
      if (shell) return shell;
    }
    throw err;
  }
}

async function staleWhileRevalidate(event) {
  const { request } = event;
  const cache = await caches.open(CACHE);
  const hit = await cache.match(request);
  const fresh = fetch(request);
  // The stylesheet link has no crossorigin attribute, so its response is opaque (status 0,
  // ok false). It is still the right file, and the font files it points at are CORS, so
  // accept both kinds or the stylesheet is never cached and offline launches lose the font.
  // Registered before returning, as in networkFirst, so the background refresh can finish.
  event.waitUntil(fresh
    .then((res) => (res.ok || res.type === 'opaque' ? cache.put(request, res.clone()) : undefined))
    .catch(() => {}));
  return hit || fresh;
}

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;          // the idea form's POST goes straight through
  const url = new URL(request.url);

  if (url.origin === self.location.origin) {
    // Only our own folder: never answer for another project's files.
    if (url.pathname.startsWith(new URL(self.registration.scope).pathname)) {
      event.respondWith(networkFirst(event));
    }
    return;
  }
  if (FONT_HOSTS.has(url.hostname)) {
    event.respondWith(staleWhileRevalidate(event));
  }
  // Everything else (GoatCounter, Web3Forms, hCaptcha) is left to the browser untouched.
});
