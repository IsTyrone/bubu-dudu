// Checks the online counter on this computer. First start it:  cd tools/promo && npx wrangler dev
// Then, in another window:  node tools/promo/test_worker.js
const assert = require('assert'), { execFileSync } = require('child_process'), path = require('path');
const code = 'TEST' + Date.now().toString(36).toUpperCase(), device = (n) => n.toString(16).padStart(32, '0');
const ask = async (c, d) => { const r = await fetch(`http://localhost:8787/?code=${c}&device=${d}`, { method: 'POST' }); return [r.status, (await r.json()).diamonds]; };
const { collect, months, info, scramble, matches } = require('./make_code.js');
const at = (...date) => new Date(...date).getTime() / 1000; // in this computer's own time, like the lists

assert(matches('Bubu 123', scramble('Bubu 123')) && !matches('bubu 123', scramble('Bubu 123')) && !JSON.stringify(scramble('Bubu 123')).includes('Bubu'));

// Made in November, redeemed at the end of November and the start of December
const codes = collect([{ code: 'A', diamonds: 10, uses: 2, made: at(2026, 10, 3), at: at(2026, 10, 30, 23, 59) }, { code: 'A', diamonds: 10, uses: 2, made: at(2026, 10, 3), at: at(2026, 11, 1, 0, 1) },
  { code: 'B', diamonds: 5, uses: 9, made: at(2026, 11, 5), at: null }, { code: 'C', diamonds: 5, uses: 0, made: at(2027, 0, 1), at: null }]);
assert.deepEqual(months(codes).map(({ name, table, made, used, diamonds }) => [name, table.map((row) => row.code).join(), made, used, diamonds]),
  [['November 2026', 'A', 1, 1, 10], ['December 2026', 'A,B', 1, 1, 10], ['January 2027', 'C', 1, 0, 0]]);
assert.deepEqual(codes.map((code) => [info(code).used, info(code).status]), [['2 of 2', 'used up'], ['0 of 9', 'works'], ['0 of 0', 'stopped']]);

(async () => {
  execFileSync(process.execPath, [path.join(__dirname, 'node_modules/wrangler/bin/wrangler.js'), 'd1', 'execute', 'bubu-promo', '--local', '--file', 'schema.sql'], { cwd: __dirname, stdio: 'ignore' });
  execFileSync(process.execPath, [path.join(__dirname, 'make_code.js'), '--local'], { input: `1\n${code}\n7\n3\n4\n` });
  const all = await Promise.all([...Array(12).keys()].map((n) => ask(code, device(n))));
  assert.equal(all.filter(([status, diamonds]) => status === 200 && diamonds === 7).length, 3); // 12 at once, only 3 uses
  assert.equal(all.filter(([status]) => status === 410).length, 9);
  const winner = all.findIndex(([status]) => status === 200);
  assert.deepEqual(await ask(code, device(winner)), [200, 7]); // asking again isn't a new use
  assert.equal((await ask('NOSUCHCODE', device(1)))[0], 404);
  assert.equal((await ask("A'B", device(1)))[0], 400);
  assert.equal((await fetch(`http://localhost:8787/?code=${code}&device=${device(99)}`)).status, 400); // only POST
  const guesses = await Promise.all([...Array(40).keys()].map((n) => ask('GUESS' + n, device(1))));
  assert(guesses.filter(([status]) => status === 429).length >= 20); // someone trying many codes is stopped
  console.log('ALL PASSED');
})();
