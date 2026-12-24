// Exports the web version, then writes service-worker.js, which saves the game on the device so it also opens without internet.
//   node tools/export.js             into docs/, the published game
//   node tools/export.js build/web   somewhere private
// Always export with this: without a new service-worker.js, players who saved the game keep the old version.
const { execFileSync } = require('child_process'), crypto = require('crypto'), fs = require('fs'), path = require('path');
const project = path.join(__dirname, '..'), folder = path.resolve(process.argv[2] || path.join(project, 'docs'));
const own = path.join(__dirname, 'godot', 'Godot_v4.8-stable_win64_console.exe');
const godot = process.env.GODOT || (fs.existsSync(own) ? own : 'godot');

fs.mkdirSync(folder, { recursive: true });
const log = execFileSync(godot, ['--headless', '--path', project, '--export-release', 'Web', path.join(folder, 'index.html')], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'], maxBuffer: 1 << 28 });
if (/SCRIPT ERROR/.test(log)) throw new Error(log.match(/SCRIPT ERROR.*/)[0]);

const files = {}; // every file and its fingerprint, so a half-updated or damaged download is never saved
for (const name of fs.readdirSync(folder).filter((name) => name.startsWith('index.')).sort())
  files[name] = 'sha256-' + crypto.createHash('sha256').update(fs.readFileSync(path.join(folder, name))).digest('base64');
const version = crypto.createHash('sha256').update(JSON.stringify(files)).digest('hex').slice(0, 12);

function worker(FILES, CACHE) {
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
}
fs.writeFileSync(path.join(folder, 'service-worker.js'), `// Written by tools/export.js. Lets the game open without internet.\n(${worker})(${JSON.stringify(files, null, 2)}, 'bubu-dudu-${version}');\n`);
console.log(`exported to ${folder}, version ${version}`);
