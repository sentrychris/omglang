// tests/browser/charsets.js
//
// Writes tests/browser/charsets.txt: what Chromium makes of bytes in the
// encodings that pages came in before UTF-8, what it writes in them, and in
// which encoding it takes pages to be that say something about it.
//
//     node tests/browser/charsets.js [SEED] > tests/browser/charsets.txt
//
// Left out is where Chromium is not what the Encoding Standard says: what
// follows a broken ESC in ISO-2022-JP, katakana of half width written in it,
// and four pairs of Big5 that mean two characters. So is a <meta> with two
// attributes of the same name, of which it takes the last.

const http = require('http');
const crypto = require('crypto');
const {chromium} = require('playwright');

let state = ((Number(process.argv[2] || 1) * 2654435761) >>> 0) || 1;
function below(n) {
  state ^= state << 13; state >>>= 0;
  state ^= state >>> 17;
  state ^= state << 5; state >>>= 0;
  return state % n;
}
const pick = list => list[below(list.length)];
const hex = bytes => Buffer.from(bytes).toString('hex');
const sha = text => crypto.createHash('sha256').update(text).digest('hex');

const PAIRS = ['GBK', 'gb18030', 'Big5', 'EUC-JP', 'ISO-2022-JP', 'Shift_JIS', 'EUC-KR'];
const WIDE = ['UTF-8', 'UTF-16LE', 'UTF-16BE'];
const SINGLE = `IBM866 ISO-8859-2 ISO-8859-3 ISO-8859-4 ISO-8859-5 ISO-8859-6 ISO-8859-7
  ISO-8859-8 ISO-8859-8-I ISO-8859-10 ISO-8859-13 ISO-8859-14 ISO-8859-15 ISO-8859-16
  KOI8-R KOI8-U macintosh windows-874 windows-1250 windows-1251 windows-1252 windows-1253
  windows-1254 windows-1255 windows-1256 windows-1257 windows-1258 x-mac-cyrillic
  x-user-defined`.trim().split(/\s+/);

// --- bytes, right and wrong ones

function bytes(name) {
  const out = [];
  const size = 1 + below(14);
  while (out.length < size) {
    const k = below(10);
    if (name === 'ISO-2022-JP' && k < 5) {
      out.push(0x1B, ...pick([[0x28, 0x42], [0x28, 0x4A], [0x28, 0x49], [0x24, 0x40], [0x24, 0x42]]));
      for (let i = below(5); i > 0; i--) out.push(0x21 + below(0x5E));
    } else if (name === 'ISO-2022-JP') {
      out.push(k < 9 ? below(27) + 0x30 : pick([0x0E, 0x0F, 0x80, 0xFF, 0x20, 0x0A]));
    } else if (name === 'UTF-8' && k < 6) {
      const c = pick([below(0x800), below(0xD800), 0x10000 + below(0x100000), 0xD7FF, 0xE000, 0x10FFFF]);
      let b = [...Buffer.from(String.fromCodePoint(c))];
      if (below(3) === 0) b = b.slice(0, below(b.length) + 1);
      if (below(4) === 0) b[below(b.length)] = below(256);
      out.push(...b);
    } else if (WIDE.includes(name) && k < 6) {
      const high = pick([0xD8 + below(8), below(256), 0xFE, 0xFF]), low = below(256);
      out.push(...(name === 'UTF-16LE' ? [low, high] : [high, low]));
    } else if (/gb/i.test(name) && k < 5) {
      out.push(pick([0x81, 0x82, 0x84, 0x90, 0xE3, 0x81 + below(126)]), 0x30 + below(10), 0x81 + below(126), 0x30 + below(10));
    } else if (k < 7) {
      out.push(0x81 + below(0x7E), pick([0x40 + below(0xBF), 0xA1 + below(0x5E)]));
    } else if (k < 8) {
      out.push(0x8E + below(2), 0xA1 + below(0x5E), 0xA1 + below(0x5E));
    } else {
      out.push(below(k < 9 ? 256 : 128));
    }
  }
  if (WIDE.includes(name) && below(8) === 0) {
    out.unshift(...pick([[0xEF, 0xBB, 0xBF], [0xFF, 0xFE], [0xFE, 0xFF], [0xEF, 0xBB]]));
  }
  return out;
}

// Every byte, or pair of bytes, and in GB 18030 also four.
function every(name) {
  const out = [];
  for (let a = 0x80; a < 0x100; a++) {
    out.push(a, 0x0A);
    for (let b = 0x30; PAIRS.includes(name) && b < 0x100; b++) {
      if (a !== 0x88 || ![0x62, 0x64, 0xA3, 0xA5].includes(b)) out.push(a, b, 0x0A);
    }
    for (let b = 0xA1; name === 'EUC-JP' && b < 0x100; b++) out.push(0x8F, a, b, 0x0A);
  }
  for (let i = 0; name === 'gb18030' && i < 40000; i++) {
    out.push(0x81 + Math.floor(i / 12600), 0x30 + Math.floor(i / 1260) % 10, 0x81 + Math.floor(i / 10) % 126, 0x30 + i % 10);
  }
  return out;
}

// --- text

function text(name) {
  const kinds = [
    () => pick([...'aB\\~¥‾− é€']),
    () => String.fromCharCode(0x3041 + below(80)),
    () => String.fromCharCode(0x4E00 + below(0x5000)),
    () => String.fromCharCode(0xAC00 + below(0x2B00)),
    () => String.fromCharCode(0x80 + below(0x500)),
    () => String.fromCodePoint(0x10000 + below(0x10000)),
    () => name === 'ISO-2022-JP' ? 'x' : String.fromCharCode(0xFF61 + below(63)),
  ];
  return Array.from({length: 1 + below(8)}, () => pick(kinds)()).join('');
}

// --- pages that say what they are in

const LABELS = ['Shift_JIS', 'euc-jp', 'koi8-r', 'gbk', 'big5', 'utf-8', 'utf-16', 'x-user-defined', 'windows-1251',
                'foo', ' iso-8859-2 ', 'iso-2022-kr', 'latin1', '', 'UTF-16BE'];
const quoted = v => pick([`"${v}"`, `'${v}'`, v.trim()]);

function content() {
  const l = pick(LABELS);
  return pick([`text/html; charset=${l}`, `text/html;charset =${l}`, `charset= ${l} ; x`, `charsetx charset=${l}`,
               `charset='${l}'`, `charset='${l}`, 'text/html', `CHARSET=${l};foo`, `charset;charset=${l}`]);
}

function meta() {
  const l = pick(LABELS);
  return pick([
    `<meta charset=${quoted(l)}>`, `<META CharSet = ${quoted(l)} />`, `<meta/charset=${l.trim()}/>`,
    `<meta http-equiv=${pick(['content-type', '"Content-Type"', 'refresh'])} content="${content()}">`,
    `<meta content="${content()}" http-equiv=content-type>`, `<meta content="${content()}">`,
    '</meta charset=koi8-r>', `<metax charset=${l.trim()}>`, `<meta charset="${l}"`,
    `<meta name=x content="${content()}" =${l.trim()}>`,
  ]);
}

function other() {
  const inside = below(2) === 0 ? meta() : 'x';
  return pick([
    `<title>${inside}</title>`, `<script>${inside}</script>`, `<style>${inside}</style >`, `<!-- ${inside} -->`,
    `<textarea>${inside}</textarea>`, `<!x ${meta()}>`, `<?php ${meta()} ?>`, `<p title="${meta().replace(/"/g, "'")}">`,
    '<!-->', '<!--x-->', '<!DOCTYPE html>', '<html>', '<head>', '</head>', '<body>', '<p title=>', '</p <', '<object>',
    '< meta charset=big5>', '<noscript>', '</noscript>', '<link a=b>', '<div a="', 'text', '<a/b/>', '<base href=x>',
    ' '.repeat(below(500)), ' '.repeat(900),
  ]);
}

function page() {
  let out = '';
  if (below(6) === 0) {
    const l = pick(LABELS.filter(x => x === x.trim()));
    out += pick([`<?xml version="1.0" encoding="${l}"?>`, `<?xml encoding = '${l}' ?>`, '<?xml encoding=big5?>',
                 '<?xml version=1>', ' <?xml encoding="big5"?>', '<?xml encoding="big5"', '<?xml encoding "big5"?><p>']);
  }
  for (let k = 1 + below(5); k > 0; k--) out += below(3) === 0 ? meta() : other();
  if (below(2) === 0) out += meta();
  return /<meta[^>]*charset[^>]*charset *=/i.test(out) ? page() : out;
}

// --- asking

(async () => {
  const pages = Array.from({length: 250}, page);
  const server = http.createServer((ask, answer) => {
    const [, kind, which] = decodeURIComponent(ask.url).split('/');
    answer.setHeader('Content-Type', kind === 'in' ? `text/html;charset=${which}` : 'text/html');
    answer.end(kind === 'in' ? '<a id=a></a>' : kind === 'page' ? pages[which] : '');
  });
  await new Promise(done => server.listen(0, '127.0.0.1', done));
  const at = `http://127.0.0.1:${server.address().port}`;
  const browser = await chromium.launch();
  const tab = await browser.newPage();
  await tab.goto(at + '/in/UTF-8');
  const read = (name, list) => tab.evaluate(([name, list]) => list.map(b => {
    let bad = false;
    try { new TextDecoder(name, {fatal: true}).decode(new Uint8Array(b)); } catch (e) { bad = true; }
    return [new TextDecoder(name).decode(new Uint8Array(b)), bad];
  }), [name, list]);

  const out = ['# Written by tests/browser/charsets.js: do not edit, run that again.', '',
               '# read ENCODING BYTES TEXT (in UTF-8) RIGHT-OR-WRONG'];
  for (const name of [...WIDE, ...PAIRS, ...SINGLE]) {
    const list = Array.from({length: SINGLE.includes(name) ? 4 : 60}, () => bytes(name));
    (await read(name, list)).forEach(([s, bad], i) => out.push(`read ${name} ${hex(list[i])} ${hex(Buffer.from(s)) || '-'} ${bad ? 'wrong' : 'right'}`));
  }
  out.push('', '# every ENCODING: the SHA-256 of all that one byte or two can mean');
  for (const name of [...PAIRS, ...SINGLE]) {
    let s = (await read(name, [every(name)]))[0][0];
    out.push(`every ${name} ${sha(s)}`);
  }
  out.push('', '# write ENCODING TEXT ADDRESS: as what follows the "?" of a link;',
           '# "*" is all characters below U+10000 (for the encodings of one byte those',
           '# below U+2600 and from U+F700 to U+FBFF), and has a SHA-256');
  for (const name of [...PAIRS, ...SINGLE]) {
    await tab.goto(at + '/in/' + name);
    const list = Array.from({length: PAIRS.includes(name) ? 25 : 3}, () => text(name));
    if (name !== 'ISO-2022-JP') {
      let all = '';
      for (let c = 0x80; c < 0x10000; c++) {
        if (PAIRS.includes(name) ? c < 0xD800 || c > 0xDFFF : c < 0x2600 || c >= 0xF700 && c < 0xFC00) all += String.fromCharCode(c);
      }
      list.push(all);
    }
    const asked = await tab.evaluate(list => list.map(t => {
      document.getElementById('a').href = '?' + t;
      return document.getElementById('a').search.slice(1);
    }), list);
    asked.forEach((s, i) => out.push(i < 25 && list[i].length < 100 ? `write ${name} ${hex(Buffer.from(list[i]))} ${s}` : `write ${name} * ${sha(s)}`));
  }
  out.push('', '# page ENCODING HTML ("~9~" stands for nine spaces)');
  for (let i = 0; i < pages.length; i++) {
    await tab.goto(`${at}/page/${i}`, {waitUntil: 'commit'});
    out.push(`page ${await tab.evaluate(() => document.characterSet)} ${pages[i].replace(/ {5,}/g, s => `~${s.length}~`)}`);
  }
  console.log(out.join('\n'));
  await browser.close();
  server.close();
})();
