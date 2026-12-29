// node h2-server.js PORT CERTIFICATE KEY [SETTINGS]: an HTTP/2 server (nghttp2) that answers in awkward ways to what
// pages/h2.html asks. SETTINGS are those that it wants from a browser, as JSON.
const http2 = require('http2'), fs = require('fs'), crypto = require('crypto')
const K = http2.constants, [port, cert, key] = process.argv.slice(2), settings = JSON.parse(process.argv[5] || '{}')
const seen = {}, first = k => !seen[k] && (seen[k] = 1)          // is it the first time?
let sessions = 0
const s = http2.createSecureServer({ key: fs.readFileSync(key), cert: fs.readFileSync(cert), allowHTTP1: true, settings })
s.on('session', x => { x.no = ++sessions; x.on('error', () => {}) }); s.on('sessionError', () => {}); s.on('error', () => {}); s.on('clientError', () => {})
s.on('request', (q, r) => {
  const u = new URL(q.url, 'https://a'), p = u.pathname, a = n => u.searchParams.get(n), st = r.stream, k = p + a('k')
  q.on('error', () => {}); r.on('error', () => {}); if (st) st.on('error', () => {})
  const text = t => { r.setHeader('content-type', 'text/plain'); r.end(String(t)) }
  if (p == '/') { r.setHeader('content-type', 'text/html'); r.end(fs.readFileSync(__dirname + '/pages/h2.html')); return }
  if (p == '/part') { r.setHeader('content-type', 'text/html'); r.end(fs.readFileSync(__dirname + '/pages/h2-part.html')); return }
  if (p == '/echo') { const h = crypto.createHash('sha1'); let n = 0; q.on('data', b => { n += b.length; h.update(b) }); q.on('end', () => text(n + ' ' + h.digest('hex'))); return }
  if (p == '/early') { text('no need'); return }                      // without reading the body
  if (p == '/big') { r.setHeader('content-type', 'application/octet-stream'); if (a('l')) r.setHeader('content-length', a('n')); let left = +a('n'), i = 0; const go = () => { while (left > 0) { const b = Buffer.alloc(Math.min(left, 50000), 97 + i++ % 26); left -= b.length; if (!r.write(b)) return r.once('drain', go) } r.end() }; go(); return }
  if (p == '/refuse' && st && first(k)) return st.close(K.NGHTTP2_REFUSED_STREAM)
  if (p == '/always' && st) return st.close(K.NGHTTP2_REFUSED_STREAM)
  if (p == '/older') { if (st && q.httpVersion == '2.0') return st.close(K.NGHTTP2_HTTP_1_1_REQUIRED); return text('version ' + q.httpVersion) }
  if (p == '/reset') { r.setHeader('content-type', 'text/plain'); r.write('x'.repeat(3000)); setTimeout(() => st.close(K.NGHTTP2_INTERNAL_ERROR), 30); return }
  if (p == '/none') return st.close(K.NGHTTP2_INTERNAL_ERROR)
  if (p == '/bye') { text('bye ' + a('k')); if (first(k)) st.session.goaway(0); return }
  if (p == '/abrupt' && first(k)) return st.session.destroy()
  if (p == '/hints') { st.additionalHeaders({ ':status': 103, link: '</x>; rel=preload' }); return text('hinted') }
  if (p == '/trailers') { r.setHeader('content-type', 'text/plain'); r.setHeader('trailer', 'x-sum'); r.write('with '); r.addTrailers({ 'x-sum': '1' }); r.end('trailers'); return }
  if (p == '/204') { r.statusCode = 204; return r.end() }
  if (p == '/cookies') { r.setHeader('set-cookie', ['a=1', 'b=2; Path=/', 'c=' + 'x'.repeat(3000)]); return text('set') }
  if (p == '/heads') { r.setHeader('content-type', 'text/plain'); return r.end(Object.entries(q.headers).filter(([k]) => a('of').split(',').includes(k)).map(([k, v]) => k + '=' + v).join('\n')) }
  if (p == '/many') { for (let i = 0; i < 300; i++) r.setHeader('x-' + i, 'v'.repeat(100)); return text('many') }
  if (p == '/slow') return setTimeout(() => text('slow ' + a('ms')), +a('ms'))
  if (p == '/session') return text(q.httpVersion == '2.0' ? st.session.no : 'none')
  if (p == '/moved') { r.statusCode = 302; r.setHeader('location', '/moved2'); return r.end() }
  if (p == '/moved2') return text('moved, ' + q.method)
  text(p.slice(1) + ' ' + q.method)
})
s.listen(+port, '127.0.0.1')
