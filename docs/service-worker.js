// Written by tools/export.js. Lets the game open without internet.
(function worker(FILES, CACHE) {
  // Saves everything or nothing. Until that is done, and the game has been closed or says "start now", the version before stays in use.
  self.addEventListener('install', (event) => event.waitUntil((async () => {
    const cache = await caches.open(CACHE), version = CACHE.slice(-12);
    let done = 0, total = 0, told = -1;
    const tell = async () => { // the page shows it if it is waiting for this
      const percent = Math.min(Math.floor(done / total * 100), 100);
      if (percent === told) return;
      told = percent;
      for (const page of await self.clients.matchAll({ includeUncontrolled: true })) page.postMessage({ version, percent });
    };
    const good = async (saved, hash) => saved && [...new Uint8Array(await crypto.subtle.digest('SHA-256', await saved.arrayBuffer()))].map((byte) => byte.toString(16).padStart(2, '0')).join('') === hash;
    const missing = [];
    for (const [name, [hash, size]] of Object.entries(FILES)) { // one by one: old phones have little memory
      if (await good(await cache.match(name), hash)) continue;
      if (await good(await caches.match(name), hash)) await cache.put(name, await caches.match(name)); // the same as in the version before
      else { missing.push([name, hash]); total += size; }
    }
    for (const [name, hash] of missing) {
      const answer = await fetch(name, { cache: 'no-cache' });
      if (!answer.ok) throw new Error(name + ' ' + answer.status);
      const count = new TransformStream({ transform(part, out) { done += part.length; tell(); out.enqueue(part); } });
      await cache.put(name, new Response(answer.body.pipeThrough(count), { headers: { 'Content-Type': answer.headers.get('Content-Type') } }));
      if (!await good(await cache.match(name), hash)) { await cache.delete(name); throw new Error(name + ' is damaged'); }
    }
  })()));
  self.addEventListener('message', (event) => { if (event.data === 'start now') self.skipWaiting(); });
  self.addEventListener('activate', (event) => event.waitUntil((async () => {
    for (const old of await caches.keys()) if (old.startsWith('bubu-dudu-') && old !== CACHE) await caches.delete(old);
  })()));
  self.addEventListener('fetch', (event) => {
    const page = event.request.mode === 'navigate';
    event.respondWith((async () => await (await caches.open(CACHE)).match(page ? 'index.html' : event.request, { ignoreSearch: true }) || fetch(event.request))());
  });
})({
  "index.apple-touch-icon.png": [
    "a1d562d6f2068ab75626287f2b7e77064e987a6e6f832b38bb708a5add52d20b",
    26864
  ],
  "index.audio.position.worklet.js": [
    "9563a71ccf01e408b2ca37f5a0c9945a49f03c24971c3c7b88bc0c8f047a74a9",
    2968
  ],
  "index.audio.worklet.js": [
    "5b476a9c9ce642c0ee4256436d1bc31d9c38f868aca0f9a8e2a57c18d2dec2a3",
    7298
  ],
  "index.html": [
    "9703610e2b27fbece024bb527f544616b224eebb4998ce1ac570648175a156d1",
    10262
  ],
  "index.icon.png": [
    "93343a4d49184a570a2f882096557f508223cc7da5ee74b0317b9871c852b737",
    46186
  ],
  "index.js": [
    "c430d0e8fbfdbb756b1809ef7b5bb5a3131325ed100bd23c8ff9f353129bbd16",
    282807
  ],
  "index.pck": [
    "520f5189f6d60ba7f9445757c0734c85e9c85c75da4f82bed79564a6834eb9d3",
    26560132
  ],
  "index.png": [
    "604240787a94de2995f2d187c1d8d7fe5d570dec867612b1f768f902d5c293d9",
    285124
  ],
  "index.wasm": [
    "ff9a6dd128625680e56144c68144397c3ae8118f7b4af23ade85e5adee4446e0",
    32012415
  ]
}, 'bubu-dudu-08739e0897f8');
