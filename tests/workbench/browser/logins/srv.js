// A server with realms. /REALM-WAY/... asks for the login of that realm; logs what it hears.
const http = require('http'), crypto = require('crypto');
const PORT = +process.argv[2] || 8790;
const md5 = s => crypto.createHash('md5').update(s).digest('hex'), sha = s => crypto.createHash('sha256').update(s).digest('hex');
let log = [], nonce = 1;
const users = { a: ['anna', 'secret'], b: ['bob', 'pass:word'], c: ['çé€', 'ß"\\x'], d: ['dora', ''], e: ['anna', 'secret'] };
function digest_ok(h, realm, method, url, hash) {
  const f = {}; for (const m of h.matchAll(/(\w+)=(?:"((?:[^"\\]|\\.)*)"|([^,\s]*))/g)) f[m[1]] = m[2] !== undefined ? m[2].replace(/\\(.)/g, '$1') : m[3];
  const one = p => { const n = f.username;
  let a1 = hash(Buffer.from(`${n}:${realm}:${p}`, 'utf8'));
  if (/sess/i.test(f.algorithm)) a1 = hash(`${a1}:${f.nonce}:${f.cnonce}`);
  const a2 = hash(`${method}:${url}`);
  const want = f.qop ? hash(`${a1}:${f.nonce}:${f.nc}:${f.cnonce}:auth:${a2}`) : hash(`${a1}:${f.nonce}:${a2}`);
  return f.response === want; };
  const words = ['anna:secret', 'secret', 'pass:word', 'ß"\\x', '', 'wrong', 'undefined', 'null'];
  const got = words.find(one), name = Buffer.from(f.username, 'utf8').toString();
  return { ok: name === users[realm][0] && got === users[realm][1] && f.uri === url && f.realm === realm, nonce: f.nonce, nc: f.nc + ' ' + name + ':' + got + (f.uri === url ? '' : ' uri ' + f.uri) };
}
http.createServer((q, r) => {
  const chunks = []; q.on('data', c => chunks.push(c)); q.on('end', () => {
    const body = Buffer.concat(chunks).toString();
    if (q.url === '/log') { r.setHeader('content-type', 'text/plain'); r.setHeader('access-control-allow-origin','*'); r.end(log.join('\n')); log = []; return; }
    if (q.url === '/run.js') { r.setHeader('content-type', 'text/javascript'); return r.end(require('fs').readFileSync('/tmp/w/lg/run.js')); }
    if (q.method === 'OPTIONS') { r.statusCode = 204; r.setHeader('access-control-allow-origin', q.headers.origin || '*'); r.setHeader('access-control-allow-credentials', 'true'); r.setHeader('access-control-allow-headers', 'authorization'); r.setHeader('access-control-allow-methods', 'GET,POST,HEAD,PUT'); return r.end(); }
    if (q.url === '/favicon.ico') { r.statusCode = 404; return r.end(); }
    const h = q.headers.authorization ? Buffer.from(q.headers.authorization, 'latin1').toString('utf8') : '';
    const m = /^\/([a-e])-(\w+)\//.exec(q.url);
    const way = m && m[2];
    let ok = !m, stale = false, said = h.split(' ')[0];
    if (said === 'Basic') said = 'Basic ' + Buffer.from(h.slice(6), 'base64').toString();
    if (m && h) {
      if (way === 'basic' || way === 'both1') ok = said === 'Basic ' + users[m[1]].join(':');
      else if (/^Digest/.test(h)) { const d = digest_ok(h, m[1], q.method, q.url, /sha/.test(way) ? sha : md5); ok = d.ok; said = 'Digest ok=' + d.ok + ' nc=' + d.nc;
        if (ok && way === 'stale' && +d.nonce < nonce) { ok = false; stale = true; } }
    }
    log.push(`${q.headers.host} ${q.method} ${q.url} ${said} ${body} ${q.headers.cookie || ''} -> ${ok ? 200 : 401}`);
    r.setHeader('content-type', 'text/html');
    if (/from=/.test(q.url)) r.setHeader('access-control-allow-origin', q.headers.origin || '*'), r.setHeader('access-control-allow-credentials', 'true');
    if (!ok) {
      nonce++;
      const D = (x) => `Digest realm="${m[1]}", nonce="${nonce}", opaque="op"${x}`;
      const c = { basic: `Basic realm="${m[1]}"`, md5: D(', algorithm=MD5, qop="auth,auth-int"'), old: D(''), sess: D(', qop=auth, algorithm=MD5-sess'), sha: D(', qop="auth", algorithm=SHA-256'),
        stale: D(', qop=auth' + (stale ? ', stale=true' : '')), both: [`Basic realm="${m[1]}"`, D(', qop=auth')], both1: ['Bearer realm="q"', `Basic realm="${m[1]}"`], other: 'Bearer realm="x"' }[way];
      r.statusCode = 401; r.setHeader('www-authenticate', c || 'Basic'); r.setHeader('set-cookie', 'seen=' + way + '; path=' + q.url.split('/').slice(0, 2).join('/'));
      return r.end('<title>no</title>not you' + (/[?&]page=/.test(q.url) ? '<script src=/run.js></script>' : ''));
    }
    const go = /[?&]go=([^&]*)/.exec(q.url);
    if (go) { r.statusCode = 302; r.setHeader('location', decodeURIComponent(go[1])); return r.end(); }
    r.end(`<title>yes</title><body>in ${q.url}` + (/[?&]page=/.test(q.url) ? '<script src=/run.js></script>' : ''));
  });
}).listen(PORT, '127.0.0.1');
