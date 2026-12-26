// serve(SITE, listening): the folder of the site at http://127.0.0.1:PORT/omglang/,
// for the tests beside this file. Only this computer reaches it, and only files that
// were in the folder at the start are given out, whatever an address says.
const http = require('http'),
  fs = require('fs'),
  path = require('path');

const TYPES = {
  html: 'text/html',
  js: 'text/javascript',
  css: 'text/css',
  svg: 'image/svg+xml',
  png: 'image/png',
  webp: 'image/webp',
  jpg: 'image/jpeg',
  omg: 'text/plain',
  mp4: 'video/mp4',
  woff2: 'font/woff2',
  json: 'application/json',
  gz: 'application/gzip',
};

function files(root) {
  const found = new Map();
  const walk = (dir, at) => {
    for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
      const whole = path.join(dir, e.name);
      if (e.isDirectory()) walk(whole, `${at}${e.name}/`);
      else if (e.isFile()) {
        found.set(at + e.name, whole);
        if (e.name === 'index.html') {
          found.set(at, whole);
          if (at !== '/') found.set(at.slice(0, -1), whole);
        }
      }
    }
  };
  walk(root, '/');
  return found;
}

exports.serve = (root, listening) => {
  const there = files(root);
  const server = http.createServer((q, r) => {
    let name = '';
    try {
      name = decodeURIComponent(q.url.split('?')[0]).replace(/^\/omglang/, '');
    } catch {
      // not a valid address, so no file
    }
    const file = there.get(name);
    if (!file) {
      r.writeHead(404);
      return r.end();
    }
    const size = fs.statSync(file).size,
      head = {
        'content-type': TYPES[file.split('.').pop()] || 'application/octet-stream',
        'accept-ranges': 'bytes',
      },
      part = /bytes=(\d+)-(\d*)/.exec(q.headers.range || '');
    if (part) {
      const start = +part[1],
        end = part[2] ? Math.min(+part[2], size - 1) : size - 1;
      if (start > end) {
        r.writeHead(416, { 'content-range': `bytes */${size}` });
        return r.end();
      }
      r.writeHead(206, {
        ...head,
        'content-range': `bytes ${start}-${end}/${size}`,
        'content-length': end - start + 1,
      });
      return fs.createReadStream(file, { start, end }).pipe(r);
    }
    r.writeHead(200, { ...head, 'content-length': size });
    fs.createReadStream(file).pipe(r);
  });
  server.listen(0, '127.0.0.1', listening);
  return server;
};
