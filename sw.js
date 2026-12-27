// Permite jugar sin conexion. Siempre intenta primero la version nueva de la red;
// la copia guardada solo se usa si no hay internet.
const CACHE = 'color-killer';

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));
self.addEventListener('fetch', (e) => {
  const url = new URL(e.request.url);
  if (e.request.method !== 'GET' || url.origin !== location.origin) return;
  e.respondWith((async () => {
    const cache = await caches.open(CACHE);
    try {
      const respuesta = await fetch(e.request.url, { cache: 'no-cache' });
      if (respuesta.status === 200) await cache.put(e.request.url, respuesta.clone());
      return respuesta;
    } catch (error) {
      const guardada = await cache.match(e.request.url, { ignoreSearch: true });
      if (guardada) return guardada;
      throw error;
    }
  })());
});
