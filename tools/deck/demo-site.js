// Node port of tools/pages/build.py plus a tiny static server, for previewing the panel without Python:
//   node tools/deck/demo-site.js [port]
// Builds .ui-site from the real panel and settings page, then serves it (rebuild by restarting).
const fs = require('fs');
const path = require('path');
const http = require('http');

const ROOT = path.resolve(__dirname, '..', '..');
const WWW = path.join(ROOT, 'android', 'app', 'src', 'main', 'assets', 'www');
const AGENT = path.join(ROOT, 'agent', 'PhoneBox.Agent');
const PAGES = path.join(ROOT, 'tools', 'pages');
const OUT = path.join(ROOT, '.ui-site');
const read = (p) => fs.readFileSync(p, 'utf8');

const version = read(path.join(AGENT, 'PhoneBox.Agent.csproj')).match(/<Version>([^<]+)<\/Version>/)[1];
const demoTag = (panel) => `<script src="../demo.js" data-version="${version}"${panel ? ' data-panel' : ''}></script>\n`;

function build() {
  fs.rmSync(OUT, { recursive: true, force: true });
  fs.mkdirSync(path.join(OUT, 'panel'), { recursive: true });
  fs.mkdirSync(path.join(OUT, 'settings'));
  fs.mkdirSync(path.join(OUT, 'pair'));
  fs.copyFileSync(path.join(PAGES, 'demo.js'), path.join(OUT, 'demo.js'));
  let landing = read(path.join(PAGES, 'index.html'));
  const count = (n) => JSON.parse(read(path.join(AGENT, n))).length;
  landing = landing.replace('{{widgets}}', count('widgets.json')).replace('{{templates}}', count('templates.json')).replace(/\{\{version\}\}/g, version);
  fs.writeFileSync(path.join(OUT, 'index.html'), landing);
  for (const n of ['widgets.json', 'templates.json']) fs.copyFileSync(path.join(AGENT, n), path.join(OUT, n));
  fs.copyFileSync(path.join(AGENT, 'phonebox.ico'), path.join(OUT, 'favicon.ico'));
  fs.cpSync(WWW, path.join(OUT, 'panel'), { recursive: true, filter: (s) => path.relative(WWW, s) !== 'index.html' });
  const tag = '<script type="module" src="main.js"></script>';
  fs.writeFileSync(path.join(OUT, 'panel', 'index.html'), read(path.join(WWW, 'index.html')).replace(tag, demoTag(true) + tag));
  const settings = read(path.join(AGENT, 'settings.html')).replace('<script>', demoTag(false) + '<script>')
    .replace(/href="\/favicon.ico"/g, 'href="../favicon.ico"').replace(/src="\/favicon.ico"/g, 'src="../favicon.ico"');
  fs.writeFileSync(path.join(OUT, 'settings', 'index.html'), settings);
  fs.copyFileSync(path.join(PAGES, 'pair.html'), path.join(OUT, 'pair', 'index.html'));
}

const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.png': 'image/png',
  '.svg': 'image/svg+xml', '.woff2': 'font/woff2', '.ico': 'image/x-icon', '.webmanifest': 'application/manifest+json', '.webp': 'image/webp' };

build();
const port = +process.argv[2] || 8781;
http.createServer((req, res) => {
  let p = decodeURIComponent(req.url.split('?')[0]);
  let file = path.join(OUT, p);
  if (!file.startsWith(OUT)) { res.writeHead(403); return res.end(); }
  if (fs.existsSync(file) && fs.statSync(file).isDirectory()) {
    if (!p.endsWith('/')) { res.writeHead(301, { Location: p + '/' }); return res.end(); }
    file = path.join(file, 'index.html');
  }
  if (!fs.existsSync(file)) { res.writeHead(404); return res.end('not found'); }
  res.writeHead(200, { 'Content-Type': TYPES[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
  fs.createReadStream(file).pipe(res);
}).listen(port, '127.0.0.1', () => console.log(`PhoneBox demo on http://127.0.0.1:${port}/panel/`));
