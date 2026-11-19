// Serves shield/assets on http://localhost:8765 for previewing the Shield app in a browser.
// Run: node tools/preview_shield.js
const http = require('http');
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..', 'shield', 'assets');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.png': 'image/png', '.mp4': 'video/mp4', '.m4a': 'audio/mp4', '.wav': 'audio/wav' };

http.createServer((req, res) => {
    // /proxy?url=https://... fetches for the page, like MainActivity does on the TV (no cross-site limits)
    if (req.url.startsWith('/proxy?url=')) {
        const target = decodeURIComponent(req.url.slice(11));
        if (!/^https:\/\//.test(target)) { res.writeHead(400); res.end(); return; }
        require('https').get(target, { headers: { 'User-Agent': 'RetroWeather/1.1 (personal app)', Accept: 'application/geo+json, application/json, */*' } }, up => {
            res.writeHead(up.statusCode, { 'Content-Type': up.headers['content-type'] || 'text/plain' });
            up.pipe(res);
        }).on('error', () => { res.writeHead(502); res.end(); });
        return;
    }
    const rel = decodeURIComponent(req.url.split('?')[0]).replace(/^\/+/, '') || 'index.html';
    const file = path.normalize(path.join(root, rel));
    if (!file.startsWith(root)) { res.writeHead(403); res.end(); return; }
    fs.readFile(file, (err, buf) => {
        if (err) { res.writeHead(404); res.end('not found'); return; }
        res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' });
        res.end(buf);
    });
}).listen(8765, () => console.log('Retro Weather preview on http://localhost:8765'));
