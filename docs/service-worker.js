// Written by tools/export.js. Lets the game open without internet.
(function worker(FILES, CACHE) {
  // Saves everything or nothing. Until that is done, and the game has been closed, the version before stays in use.
  self.addEventListener('install', (event) => event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    for (const [name, integrity] of Object.entries(FILES)) // one by one: old phones have little memory
      if (!await cache.match(name)) await cache.add(new Request(name, { integrity, cache: 'no-cache' }));
  })()));
  self.addEventListener('activate', (event) => event.waitUntil((async () => {
    for (const old of await caches.keys()) if (old.startsWith('bubu-dudu-') && old !== CACHE) await caches.delete(old);
  })()));
  self.addEventListener('fetch', (event) => {
    const page = event.request.mode === 'navigate';
    event.respondWith((async () => await (await caches.open(CACHE)).match(page ? 'index.html' : event.request, { ignoreSearch: true }) || fetch(event.request))());
  });
})({
  "index.apple-touch-icon.png": "sha256-odVi1vIGirdWJih/K353Bk6Yem5vgys4u3CKWt1S0gs=",
  "index.audio.position.worklet.js": "sha256-lWOnHM8B5Aiyyjf1oMmUWknwPCSXHDx7iLwMjwR6dKk=",
  "index.audio.worklet.js": "sha256-W0dqnJzmQsDuQlZDbRvDHZw4+GisoPmo4qV8GNLewqM=",
  "index.html": "sha256-8V2iJ4jCOQr0mWY4jaQeYrvHWuHmOtyCTLI2/Pdao/w=",
  "index.icon.png": "sha256-kzQ6TUkYSlcKL4ggllV/UIIjzH2l7nSwMXuYcchStzc=",
  "index.js": "sha256-xDDQ6Pv9u3VrGAnve1u1oxMTJe0QC9I8j/nzUxKbvRY=",
  "index.pck": "sha256-mx15uKPdJ9NeEnYHpPsRy0imJBC7kSGLuS1CdxGnMOU=",
  "index.png": "sha256-YEJAeHqU3imV8tGHwdjX/l1XDeyGdhKx92j5AtXCk9k=",
  "index.wasm": "sha256-/5pt0ShiVoDlYUTGgUQ5fDroEY97SvI63oXlre5ERuA="
}, 'bubu-dudu-6df925e274d2');
