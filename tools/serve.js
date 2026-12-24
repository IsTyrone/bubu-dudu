// Play the web build locally: node tools/serve.js   then open http://localhost:8060
// On every iPhone and iPad size: http://localhost:8060/simulator.html
// Another build than the published one: node tools/serve.js build/web
const http = require('http'), fs = require('fs'), path = require('path');
const root = process.argv[2] || path.join(__dirname, '..', 'docs');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png' };
http.createServer((req, res) => {
  const name = path.basename(req.url.split('?')[0]) || 'index.html'; // the build is one flat folder
  fs.readFile(path.join(['simulator.html', 'devices.json'].includes(name) ? __dirname : root, name), (err, data) => {
    res.writeHead(err ? 404 : 200, { 'Content-Type': types[path.extname(name)] || 'application/octet-stream' });
    res.end(err ? 'not found' : data);
  });
}).listen(8060, '127.0.0.1', () => console.log('http://localhost:8060'));
