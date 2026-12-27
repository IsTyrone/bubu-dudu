// Checks the "Updating" screen and playing without internet, in a real Chrome with an empty profile:
//   node tools/export.js build/web && node tests/test_update.js
// CHROME can be set to another path. Pictures of the update screen are saved in build/.
const { spawn } = require('child_process'), crypto = require('crypto'), fs = require('fs'), http = require('http'), os = require('os'), path = require('path');
const build = path.join(__dirname, '..', 'build'), web = path.join(build, 'web'), wait = (ms) => new Promise((done) => setTimeout(done, ms));
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
const original = {};
for (const name of fs.readdirSync(web)) if (/^(index\.|service-worker)/.test(name)) original[name] = fs.readFileSync(path.join(web, name));
const hash = (bytes) => crypto.createHash('sha256').update(bytes).digest('hex');
const first = String(original['service-worker.js']).match(/bubu-dudu-([0-9a-f]{12})/)[1];

// A new version with a changed index.pck. If damaged, what is sent isn't what was promised.
function release(version, extra, damaged) {
  const pck = Buffer.concat([original['index.pck'], Buffer.from(extra)]);
  const worker = String(original['service-worker.js']).replace(first, version).replace(hash(original['index.pck']), damaged ? '0'.repeat(64) : hash(pck)).replace(`${original['index.pck'].length}`, `${pck.length}`);
  return { ...original, 'index.pck': pck, 'service-worker.js': Buffer.from(worker) };
}
let files = original, slow = false, asked = [];
const server = http.createServer(async (req, res) => {
  const name = path.basename(req.url.split('?')[0]) || 'index.html', data = files[name];
  asked.push(name);
  res.writeHead(data ? 200 : 404, { 'Content-Type': types[path.extname(name)] || 'application/octet-stream' });
  if (data && slow && name === 'index.pck') for (let at = 0; at < data.length; at += data.length / 10 | 0) { res.write(data.subarray(at, at + (data.length / 10 | 0))); await wait(300); }
  else if (data) res.write(data);
  res.end();
}).listen(8071, '127.0.0.1');

const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'bubu-update-'));
const chrome = spawn(process.env.CHROME || 'C:/Program Files/Google/Chrome/Application/chrome.exe', ['--headless=new', '--remote-debugging-port=9334', '--user-data-dir=' + profile, '--mute-audio', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', 'about:blank']);
let failed = 0;
const check = (ok, what) => { console.log(ok ? 'ok    ' : 'FAIL  ', what); failed += !ok; };
const end = () => { chrome.on('exit', () => { try { fs.rmSync(profile, { recursive: true, maxRetries: 5, retryDelay: 200 }); } catch {} console.log(failed ? 'FAILED: ' + failed : 'ALL PASSED'); process.exit(failed ? 1 : 0); }); chrome.kill(); };
setTimeout(() => { check(false, 'finished in time'); end(); }, 110000);

(async () => {
  let page; while (!page) { await wait(200); page = await fetch('http://127.0.0.1:9334/json').then((r) => r.json()).then((l) => l.find((p) => p.type === 'page')).catch(() => 0); }
  const ws = new WebSocket(page.webSocketDebuggerUrl); await new Promise((done) => ws.onopen = done);
  let n = 0; const open = {};
  ws.onmessage = (m) => { m = JSON.parse(m.data); if (m.id) open[m.id](m.result ?? {}); };
  const send = (method, params = {}) => new Promise((done) => { open[++n] = done; ws.send(JSON.stringify({ id: n, method, params })); });
  const js = async (expression) => (await send('Runtime.evaluate', { expression, awaitPromise: true })).result?.value;
  const until = async (expression, most = 30000) => { for (const start = Date.now(); Date.now() - start < most; await wait(100)) if (await js(expression)) return true; return false; };
  const ready = "document.readyState === 'complete' && !document.getElementById('status')", covered = "!!document.getElementById('update')";
  const version = "navigator.serviceWorker.controller?.scriptURL.split('?')[1]";
  const visit = async () => { await send('Page.navigate', { url: 'about:blank' }); await wait(200); asked = []; await send('Page.navigate', { url: 'http://127.0.0.1:8071/' }); return until(ready); };
  const shot = async (name) => fs.writeFileSync(path.join(build, name), Buffer.from((await send('Page.captureScreenshot')).data, 'base64'));
  await send('Emulation.setDeviceMetricsOverride', { width: 1280, height: 720, deviceScaleFactor: 1, mobile: false });

  await visit();
  check(await until("navigator.serviceWorker.ready.then(() => document.body.innerText.includes('Saved!'))") && !await js(covered), 'the first visit saves the game, without an update screen');
  await visit(); await wait(2500);
  check(await js(version) === first && !await js(covered) && !asked.includes('index.pck'), 'the newest version just opens');

  files = release('aaaaaaaaaaaa', 'x'); slow = true;
  await visit();
  check(await until(covered, 3000), 'an old version is covered');
  check(await js("document.elementFromPoint(300, 300).closest('#update') !== null"), 'so nothing under it can be tapped');
  check(await js("(() => { let got = false; const c = document.querySelector('canvas'); c.addEventListener('keydown', () => got = true); c.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true, cancelable: true })); return !got })()"), 'and no key reaches the game');
  const seen = new Set();
  let pictured = false;
  while (await js(version) !== 'aaaaaaaaaaaa' && seen.size < 200) {
    const percent = await js("document.getElementById('update-percent')?.textContent");
    if (percent) seen.add(parseInt(percent));
    if (!pictured && parseInt(percent) > 50) { pictured = true; await shot('update.png'); }
    await wait(60);
  }
  const steps = [...seen];
  check(steps.length > 5 && steps.every((s, i) => !i || s > steps[i - 1]) && steps.at(-1) > 85 && steps.at(-1) <= 100, 'the bar fills up: ' + steps.join(' '));
  check(!asked.includes('index.wasm'), 'only what changed is downloaded');
  await until(ready); await wait(2500);
  check(await js(version) === 'aaaaaaaaaaaa' && !await js(covered), 'then the new version opens by itself, once');

  files = release('bbbbbbbbbbbb', 'yy', true); slow = false;
  await visit(); await wait(4000);
  check(asked.includes('index.pck') && await js(version) === 'aaaaaaaaaaaa' && !await js(covered), 'after a damaged download the old version can be played');

  server.close(); server.closeAllConnections();
  check(await visit(), 'without internet it opens'); await wait(2500);
  check(!await js(covered), 'and can be played');
  end();
})();
