// tests/browser/mkcharsets.js
//
// Writes tools/browser/charset_tables.omg: which character each byte, or
// pair of bytes, stands for in the encodings that pages came in before
// UTF-8. Chromium is asked; its tables are those of the Encoding Standard
// (https://encoding.spec.whatwg.org/#indexes).
//
//     node tests/browser/mkcharsets.js > tools/browser/charset_tables.omg
//
// Needed again only when the standard changes one of them, which happens
// once in a decade (GB 18030 did in 2022).

const zlib = require('zlib');
const {chromium} = require('playwright');

const SINGLE = `ibm866 iso-8859-2 iso-8859-3 iso-8859-4 iso-8859-5 iso-8859-6
  iso-8859-7 iso-8859-8 iso-8859-10 iso-8859-13 iso-8859-14 iso-8859-15
  iso-8859-16 koi8-r koi8-u macintosh windows-874 windows-1250 windows-1251
  windows-1252 windows-1253 windows-1254 windows-1255 windows-1256
  windows-1257 windows-1258 x-mac-cyrillic`.trim().split(/\s+/);

// Runs in the page. 0 stands for "nothing".
function ask(single) {
  const read = (name, ...bytes) => {
    const s = [...new TextDecoder(name).decode(new Uint8Array(bytes))];
    // a pair that means nothing gives U+FFFD, and its second byte again if
    // that is ASCII; four pairs of Big5 mean two characters (charsets.omg
    // knows them)
    return s.length === 1 && s[0] !== '\uFFFD' ? s[0].codePointAt(0) : 0;
  };
  const rows = (name, leads, trails, ...before) =>
    leads.flatMap(a => trails.map(b => read(name, ...before, a, b)));
  const span = (a, z) => [...Array(z - a + 1).keys()].map(i => i + a);
  const upper = span(0xA1, 0xFE);
  const out = {
    single: single.flatMap(name => span(0x80, 0xFF).map(b => read(name, b))),
    gb18030: rows('gb18030', span(0x81, 0xFE), [...span(0x40, 0x7E), ...span(0x80, 0xFE)]),
    big5: rows('big5', span(0x81, 0xFE), [...span(0x40, 0x7E), ...upper]),
    euc_kr: rows('euc-kr', span(0x81, 0xFE), span(0x41, 0xFE)),
    jis0208: rows('shift_jis', [...span(0x81, 0x9F), ...span(0xE0, 0xFC)],
                  [...span(0x40, 0x7E), ...span(0x80, 0xFC)]),
    jis0212: rows('euc-jp', upper, upper, 0x8F),
  };
  // Four bytes in GB 18030: only where a row of characters begins that
  // follow each other
  const runs = [];
  let next = -1;
  for (let i = 0; i <= 39420; i++) {
    const four = [0x81 + Math.floor(i / 12600), 0x30 + Math.floor(i / 1260) % 10,
                  0x81 + Math.floor(i / 10) % 126, 0x30 + i % 10];
    const s = new TextDecoder('gb18030').decode(new Uint8Array(four));
    const c = s.length === 1 && i < 39420 ? s.charCodeAt(0) : 0;
    if (c !== next && (c !== 0 || next !== 0)) runs.push([i, c]);
    next = c === 0 ? 0 : c + 1;
  }
  out.runs = runs;
  return out;
}

// A list of characters as text: how far each is from the one before, first
// the low halves, then the high ones, then 0 for nothing, 1 for a character
// below U+10000, 2 for the next 65536 and so on; packed, and in base64.
function packed(name, list) {
  const low = [], high = [], above = [];
  let before = 0;
  for (const c of list) {
    const step = c === 0 ? 0 : (c - before) & 0xFFFF;
    if (c !== 0) before = c;
    low.push(step & 255);
    high.push(step >> 8);
    above.push(c === 0 ? 0 : (c >> 16) + 1);
  }
  const text = zlib.deflateRawSync(Buffer.from([...low, ...high, ...above]), {level: 9}).toString('base64');
  return `proc ${name}() {\n    return [${list.length}, "${text}"]\n}\n`;
}

// The items of a list, on lines that are not too long.
function lines(items, width) {
  const out = [''];
  for (const item of items) {
    if (out[out.length - 1].length + item.length > width) out.push('');
    out[out.length - 1] += item + ', ';
  }
  return out.map(l => '    ' + l.trimEnd()).join('\n').replace(/,$/, '');
}

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  const t = await page.evaluate(ask, SINGLE);
  // the characters for one's own use between two parts of the table are
  // counted, not listed
  for (let i = 8836; i < 10716; i++) {
    if (t.jis0208[i] !== 0xE000 + i - 8836) throw new Error('jis0208 is not as expected');
    t.jis0208[i] = 0;
  }
  const out = [`;;;omg

# tools/browser/charset_tables.omg
#
# Which characters the bytes of older encodings stand for: the tables of the
# Encoding Standard, packed. charsets.omg unpacks and uses them.
#
# Written by tests/browser/mkcharsets.js: do not edit, run that again.

# The encodings of one byte: 128 characters for each of these, in this order.
alloc SINGLE := [
${lines(SINGLE.map(s => `"${s}"`), 74)}
]
`];
  for (const name of ['single', 'gb18030', 'big5', 'euc_kr', 'jis0208', 'jis0212']) {
    out.push(packed(name, t[name]));
  }
  out.push(`# Four bytes in GB 18030: from this number on, characters from this one on
# (0: nothing).
alloc RUNS := [
${lines(t.runs.map(r => `[${r[0]}, ${r[1]}]`), 74)}
]
`);
  process.stdout.write(out.join('\n'));
  await browser.close();
})();
