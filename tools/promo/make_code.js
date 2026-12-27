// Makes promo codes for free diamonds, and shows the ones there are. Double-click "Make promo code.cmd", or:
//   node tools/promo/make_code.js            for the real game
//   node tools/promo/make_code.js --local    for trying it out with "wrangler dev"
const { execFileSync } = require('child_process'), crypto = require('crypto'), fs = require('fs'), path = require('path');
const where = process.argv.includes('--local') ? '--local' : '--remote';
const wrangler = path.join(__dirname, 'node_modules', 'wrangler', 'bin', 'wrangler.js');

// The password only guards this window. What really protects the codes is the Cloudflare login on this computer.
const passwordFile = path.join(__dirname, 'password.json'); // scrambled; delete it to choose a new password

function scramble(password, salt = crypto.randomBytes(16).toString('hex')) {
  return { salt, hash: crypto.scryptSync(password, salt, 32).toString('hex') };
}
const matches = (password, saved) => crypto.timingSafeEqual(Buffer.from(scramble(password, saved.salt).hash, 'hex'), Buffer.from(saved.hash, 'hex'));

// Reads a line and shows stars instead of the letters.
function hidden(question) {
  const { stdin, stdout } = process;
  stdout.write(question);
  stdin.setRawMode(true);
  stdin.setEncoding('utf8');
  stdin.resume();
  return new Promise((done) => {
    let text = '';
    stdin.on('data', function typed(keys) {
      if (keys.startsWith('\x1b')) return; // arrows and such
      for (const key of keys) {
        if (key === '\x03') process.exit(1); // Ctrl+C
        if (key === '\r' || key === '\n') {
          stdin.off('data', typed);
          stdin.setRawMode(false);
          stdin.pause();
          stdout.write('\n');
          return done(text);
        }
        if (key === '\b' || key === '\x7f') {
          if (text) stdout.write('\b \b');
          text = text.slice(0, -1);
        } else if (key >= ' ') {
          text += key;
          stdout.write('*');
        }
      }
    });
  });
}

async function unlock() {
  if (!process.stdin.isTTY) throw new Error('Open this in a window, so the password can be typed.');
  if (fs.existsSync(passwordFile)) {
    const saved = JSON.parse(fs.readFileSync(passwordFile, 'utf8'));
    for (let tries = 3; tries > 0; tries--) {
      if (matches(await hidden('Password: '), saved)) return true;
      console.log(tries > 1 ? '  Wrong password. Try again.' : '  Wrong password. Close this window and open it again.');
    }
    return false;
  }
  console.log('Choose a password for this window. Next time you need it to get in.');
  for (;;) {
    const password = await hidden('New password: ');
    if (password.length < 4) console.log('  Use at least 4 letters or numbers.');
    else if (await hidden('The same again: ') !== password) console.log('  Those were not the same. Try again.');
    else {
      fs.writeFileSync(passwordFile, JSON.stringify(scramble(password)));
      console.log('  Saved.');
      return true;
    }
  }
}

function sql(command) {
  const out = execFileSync(process.execPath, [wrangler, 'd1', 'execute', 'bubu-promo', where, '--json', '--command', command],
    { cwd: __dirname, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] });
  return JSON.parse(out.slice(out.indexOf('[')))[0].results;
}

// Every code with the times it was redeemed. rows: one for each redemption, or one without "at" for an unused code.
function collect(rows) {
  const codes = new Map();
  for (const { at, ...code } of rows) {
    if (!codes.has(code.code)) codes.set(code.code, { ...code, times: [] });
    if (at) codes.get(code.code).times.push(at);
  }
  return [...codes.values()];
}

const load = () => collect(sql('SELECT c.code, diamonds, uses, made, r.at FROM codes c LEFT JOIN redemptions r ON r.code = c.code ORDER BY made, c.code, r.at'));
const month = (time) => new Date(time * 1000).toLocaleDateString('en-US', { month: 'long', year: 'numeric' });
const day = (time) => time ? new Date(time * 1000).toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' }) : '-';
const info = (code) => ({
  code: code.code, made: day(code.made), diamonds: code.diamonds, used: `${code.times.length} of ${Math.max(code.uses, code.times.length)}`,
  'last used': day(code.times.at(-1)), status: code.times.length < code.uses ? 'works' : code.uses ? 'used up' : 'stopped',
});

function print(rows) {
  const lines = [Object.keys(rows[0]), ...rows.map(Object.values)].map((line) => line.map(String));
  const widths = lines[0].map((_, i) => Math.max(...lines.map((line) => line[i].length)));
  lines.splice(1, 0, widths.map((width) => '-'.repeat(width)));
  for (const line of lines) console.log('  ' + line.map((text, i) => text.padEnd(widths[i])).join('   '));
}

// The codes that were made or redeemed in each month, oldest month first.
function months(codes) {
  const all = codes.flatMap((code) => [code.made, ...code.times]).filter(Boolean).sort((a, b) => a - b);
  return [...new Set(all.map(month))].map((name) => {
    const now = codes.map((code) => ({ code, times: code.times.filter((time) => month(time) === name) }))
      .filter(({ code, times }) => times.length || code.made && month(code.made) === name);
    return {
      name, table: now.map(({ code, times }) => ({ ...info(code), 'used this month': times.length })),
      made: now.filter(({ code }) => code.made && month(code.made) === name).length,
      used: now.reduce((sum, { times }) => sum + times.length, 0),
      diamonds: now.reduce((sum, { code, times }) => sum + times.length * code.diamonds, 0),
    };
  });
}

async function main() {
  if (where === '--remote' && !await unlock()) return;
  const lines = require('readline').createInterface({ input: process.stdin, output: process.stdout, prompt: '' });
  const typed = lines[Symbol.asyncIterator]();
  async function ask(question, good, help) {
    for (;;) {
      process.stdout.write(question);
      const { value, done } = await typed.next();
      if (done) return null;
      const text = value.trim().toUpperCase();
      if (good(text)) return text;
      console.log('  ' + help);
    }
  }
  const number = (most) => (text) => /^[0-9]+$/.test(text) && +text >= 1 && +text <= most;

  async function make() {
    const code = await ask('Code: ', (text) => /^[A-Z0-9]{3,16}$/.test(text), 'Use 3 to 16 letters and numbers, without spaces.');
    const diamonds = code && await ask('How many diamonds: ', number(999), 'A number from 1 to 999.');
    const uses = diamonds && await ask('How many times can it be redeemed: ', number(100000), 'A number from 1 to 100000.');
    if (!uses) return;
    console.log('\nSaving...');
    // The checks above leave only letters and numbers, so nothing typed can change the command.
    const made = sql(`INSERT INTO codes (code, diamonds, uses, made) VALUES ('${code}', ${+diamonds}, ${+uses}, unixepoch()) ON CONFLICT DO NOTHING RETURNING code`);
    console.log(made.length ? `Done! ${code} gives ${+diamonds} diamonds, ${+uses} time(s) in total.` : `${code} already exists, so nothing was changed. Choose another code.`);
  }

  async function show() {
    const text = await ask('Which month? For example December, or December 2026. Just Enter shows all: ', () => true);
    if (text === null) return;
    console.log('\nLoading...');
    const found = months(load()).filter(({ name }) => name.toUpperCase().includes(text));
    if (!found.length) console.log('No codes were made or used then.');
    for (const { name, table, made, used, diamonds } of found) {
      console.log(`\n${name}: ${made} code(s) made, redeemed ${used} time(s), ${diamonds} diamonds given`);
      print(table);
    }
  }

  async function search() {
    const text = await ask('Code, or a part of it: ', (text) => text, 'Type at least one letter or number.');
    if (!text) return;
    console.log('\nLoading...');
    const found = load().filter(({ code }) => code.includes(text));
    if (!found.length) console.log('No code with that in it.');
    for (const code of found) {
      console.log();
      print([info(code)]);
      for (const time of code.times) console.log('    redeemed ' + new Date(time * 1000).toLocaleString('en-US', { dateStyle: 'medium', timeStyle: 'short' }));
    }
  }

  const choices = { 1: make, 2: show, 3: search };
  for (;;) {
    console.log('\nPromo codes for Bubu & Dudu\n  1  Make a new code\n  2  Show codes by month\n  3  Search for a code\n  4  Close');
    const choice = await ask('Choose 1, 2, 3 or 4: ', (text) => /^[1-4]$/.test(text), 'Type 1, 2, 3 or 4.');
    if (!choices[choice]) break;
    console.log();
    await choices[choice]();
  }
  lines.close();
}

module.exports = { collect, months, info, scramble, matches };
if (require.main === module) main().catch((error) => {
  console.error('\nIt did not work. Is there internet, and are you logged in to Cloudflare?\n' + (error.stdout || '') + (error.stderr || error.message));
  process.exit(1);
});
