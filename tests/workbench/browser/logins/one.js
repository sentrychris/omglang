const { chromium } = require('playwright'); const http = require('http'), crypto = require('crypto');
http.createServer((q, r) => { console.log(q.url, q.headers.authorization); if (q.headers.authorization) return r.end('ok'); r.statusCode = 401; r.setHeader('www-authenticate', 'Digest realm="a", nonce="1", qop="auth", algorithm=SHA-256'); r.end('no'); }).listen(8799, '127.0.0.1', async () => {
  const b = await chromium.launch(), p = await b.newPage(); await p.goto('http://dora:x@127.0.0.1:8799/f').catch(e=>console.log(e.message)); await b.close(); process.exit(); });
