// Makes a promo code for free diamonds. Double-click "Make promo code.cmd", or:
//   node tools/promo/make_code.js            for the real game
//   node tools/promo/make_code.js --local    for trying it out with "wrangler dev"
const { execFileSync } = require('child_process'), path = require('path');
const where = process.argv.includes('--local') ? '--local' : '--remote';
const wrangler = path.join(__dirname, 'node_modules', 'wrangler', 'bin', 'wrangler.js');

function sql(command) {
  const out = execFileSync(process.execPath, [wrangler, 'd1', 'execute', 'bubu-promo', where, '--json', '--command', command],
    { cwd: __dirname, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] });
  return JSON.parse(out.slice(out.indexOf('[')))[0].results;
}

async function main() {
  const lines = require('readline').createInterface({ input: process.stdin, output: process.stdout, prompt: '' });
  const typed = lines[Symbol.asyncIterator]();
  async function ask(question, good, help) {
    for (;;) {
      process.stdout.write(question);
      const { value, done } = await typed.next();
      if (done) process.exit(1);
      const text = value.trim().toUpperCase();
      if (good(text)) return text;
      console.log('  ' + help);
    }
  }
  const number = (most) => (text) => /^[0-9]+$/.test(text) && +text >= 1 && +text <= most;

  console.log('\nNew promo code for Bubu & Dudu\n');
  const code = await ask('Code: ', (text) => /^[A-Z0-9]{3,16}$/.test(text), 'Use 3 to 16 letters and numbers, without spaces.');
  const diamonds = +await ask('How many diamonds: ', number(999), 'A number from 1 to 999.');
  const uses = +await ask('How many times can it be redeemed: ', number(100000), 'A number from 1 to 100000.');
  lines.close();

  console.log('\nSaving...');
  // The checks above leave only letters and numbers, so nothing typed can change the command.
  const made = sql(`INSERT INTO codes (code, diamonds, uses) VALUES ('${code}', ${diamonds}, ${uses}) ON CONFLICT DO NOTHING RETURNING code`);
  console.log(made.length ? `Done! ${code} gives ${diamonds} diamonds, ${uses} time(s) in total.\n` : `${code} already exists, so nothing was changed. Choose another code.\n`);
  console.table(sql('SELECT code, diamonds, uses AS "can be used", (SELECT COUNT(*) FROM redemptions r WHERE r.code = codes.code) AS "used so far" FROM codes ORDER BY rowid'));
}

main().catch((error) => {
  console.error('\nIt did not work. Is there internet, and are you logged in to Cloudflare?\n' + (error.stdout || '') + (error.stderr || error.message));
  process.exitCode = 1;
});
