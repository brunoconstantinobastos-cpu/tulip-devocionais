/* O app saiu deste endereço. Este service worker substitui o antigo: apaga o que estava guardado,
   se desliga e recarrega as abas abertas, que então mostram o aviso e seguem para o novo endereço. */
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", e => {
  e.waitUntil((async () => {
    for (const k of await caches.keys()) await caches.delete(k);
    await self.registration.unregister();
    for (const c of await self.clients.matchAll({ type: "window" })) c.navigate(c.url);
  })());
});
