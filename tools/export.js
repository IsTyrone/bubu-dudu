// Exports the web version, then writes service-worker.js, which saves the game on the device so it also opens without internet.
//   node tools/export.js             into docs/, the published game
//   node tools/export.js build/web   somewhere private
// Always export with this: without a new service-worker.js, players who saved the game keep the old version.
const { execFileSync } = require('child_process'), crypto = require('crypto'), fs = require('fs'), path = require('path');
const project = path.join(__dirname, '..'), folder = path.resolve(process.argv[2] || path.join(project, 'docs'));
const own = path.join(__dirname, 'godot', 'Godot_v4.8-stable_win64_console.exe');
const godot = process.env.GODOT || (fs.existsSync(own) ? own : 'godot');

fs.mkdirSync(folder, { recursive: true });
fs.rmSync(path.join(project, '.godot', 'exported'), { recursive: true, force: true }); // Godot's own copies: a scene that inherits a changed one would stay old
const log = execFileSync(godot, ['--headless', '--path', project, '--export-release', 'Web', path.join(folder, 'index.html')], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'], maxBuffer: 1 << 28 });
if (/SCRIPT ERROR/.test(log)) throw new Error(log.match(/SCRIPT ERROR.*/)[0]);

// Is everything on the screen where it is in the project?
const layout = (from, cwd) => execFileSync(godot, ['--headless', ...from, '--script', path.join(__dirname, 'layout.gd')], { cwd, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'], maxBuffer: 1 << 28 }).split(/\r?\n/).filter((line) => line.startsWith('LAYOUT')).sort();
const wanted = layout(['--path', project], project), got = layout(['--main-pack', path.join(folder, 'index.pck')], folder);
const moved = wanted.filter((line) => !got.includes(line));
if (!wanted.length || moved.length || got.length !== wanted.length) throw new Error(`the exported game looks different, don't publish it:\n${moved.join('\n')}`);

const files = {}; // every file and its fingerprint, so a half-updated or damaged download is never saved
for (const name of fs.readdirSync(folder).filter((name) => name.startsWith('index.')).sort())
{
  const bytes = fs.readFileSync(path.join(folder, name));
  files[name] = [crypto.createHash('sha256').update(bytes).digest('hex'), bytes.length];
}
const version = crypto.createHash('sha256').update(JSON.stringify(files)).digest('hex').slice(0, 12);

function worker(FILES, CACHE) {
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
}
fs.writeFileSync(path.join(folder, 'service-worker.js'), `// Written by tools/export.js. Lets the game open without internet.\n(${worker})(${JSON.stringify(files, null, 2)}, 'bubu-dudu-${version}');\n`);
console.log(`exported to ${folder}, version ${version}`);
