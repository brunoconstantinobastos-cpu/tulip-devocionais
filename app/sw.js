/* Service worker do Tulip Devocionais: guarda o app no aparelho para funcionar sem internet.
   Ao publicar uma nova versão do conteúdo ou do app, aumente VERSAO. */
const VERSAO = "tulip-v10";
const FONTES = "tulip-fontes";
const ARQUIVOS = [
  "./",
  "index.html",
  "dados/devocionais.js",
  "dados/apresentacao.js",
  "manifest.webmanifest",
  "icones/icone-192.png",
  "icones/icone-512.png",
  "icones/logo-1024.png",
  "icones/icone-180.png",
  "icones/favicon-32.png"
];

self.addEventListener("install", e => {
  e.waitUntil(caches.open(VERSAO).then(c => c.addAll(ARQUIVOS)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", e => {
  e.waitUntil(
    caches.keys()
      .then(nomes => Promise.all(nomes.filter(n => n !== VERSAO && n !== FONTES).map(n => caches.delete(n))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener("fetch", e => {
  const req = e.request;
  if (req.method !== "GET") return;
  const url = new URL(req.url);

  // Fontes do Google: guardadas na primeira visita e reutilizadas offline
  if (url.hostname === "fonts.googleapis.com" || url.hostname === "fonts.gstatic.com") {
    e.respondWith(
      caches.open(FONTES).then(async c => {
        const salvo = await c.match(req);
        if (salvo) return salvo;
        const resp = await fetch(req);
        if (resp.ok || resp.type === "opaque") c.put(req, resp.clone());
        return resp;
      })
    );
    return;
  }

  if (url.origin !== self.location.origin) return;

  // Arquivos do app: responde com a cópia guardada e atualiza em segundo plano
  e.respondWith(
    caches.open(VERSAO).then(async c => {
      const chave = req.mode === "navigate" ? "index.html" : req;
      const salvo = await c.match(chave, { ignoreSearch: true });
      const rede = fetch(req).then(resp => {
        if (resp.ok) c.put(chave, resp.clone());
        return resp;
      }).catch(() => salvo);
      return salvo || rede;
    })
  );
});
