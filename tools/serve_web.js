// Serves the exported web build locally for testing (Godot web builds can't run from file://).
//   node tools/serve_web.js   ->   http://localhost:8038
const http = require('http');
const fs = require('fs');
const path = require('path');
const root = path.join(__dirname, '..', 'builds', 'web');
const types = {
  '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream', '.png': 'image/png', '.json': 'application/json',
};
http.createServer((req, res) => {
  let p = decodeURIComponent(req.url.split('?')[0]);
  if (p === '/') p = '/index.html';
  const file = path.join(root, path.normalize(p));
  if (!file.startsWith(root)) { res.writeHead(403); return res.end(); }
  fs.readFile(file, (err, data) => {
    if (err) { res.writeHead(404); return res.end('not found'); }
    res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
    res.end(data);
  });
}).listen(8038, () => console.log('Ready Chess Go web build on http://localhost:8038'));
