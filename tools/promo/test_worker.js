// Checks the online counter on this computer. First start it:  cd tools/promo && npx wrangler dev
// Then, in another window:  node tools/promo/test_worker.js
const assert = require('assert'), { execFileSync } = require('child_process'), path = require('path');
const code = 'TEST' + Date.now().toString(36).toUpperCase(), device = (n) => n.toString(16).padStart(32, '0');
const ask = async (c, d) => { const r = await fetch(`http://localhost:8787/?code=${c}&device=${d}`, { method: 'POST' }); return [r.status, (await r.json()).diamonds]; };
(async () => {
  execFileSync(process.execPath, [path.join(__dirname, 'make_code.js'), '--local'], { input: `${code}\n7\n3\n` });
  const all = await Promise.all([...Array(12).keys()].map((n) => ask(code, device(n))));
  assert.equal(all.filter(([status, diamonds]) => status === 200 && diamonds === 7).length, 3); // 12 at once, only 3 uses
  assert.equal(all.filter(([status]) => status === 410).length, 9);
  const winner = all.findIndex(([status]) => status === 200);
  assert.deepEqual(await ask(code, device(winner)), [200, 7]); // asking again isn't a new use
  assert.equal((await ask('NOSUCHCODE', device(1)))[0], 404);
  assert.equal((await ask("A'B", device(1)))[0], 400);
  assert.equal((await fetch(`http://localhost:8787/?code=${code}&device=${device(99)}`)).status, 400); // only POST
  console.log('ALL PASSED');
})();
