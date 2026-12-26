// Where Chromium lets a line end inside of texts without spaces, made up at random
// from characters of every class that Unicode has for this (UAX #14).
//
//     node tests/browser/breaks.js > tests/browser/breaks.txt
//
// Each line: what the style asks for, in the words of breaks.in_word(); the text, as
// code points in hexadecimal; before which of them a line may end, counted from 0.
// The text is laid out where there is no room at all, so that every place is taken.
//
// Left out is what cannot be compared so. Chromium looks at the characters before a
// place only as far as its line goes, which here is one word long at most: a hyphen
// that begins a line then holds what follows, and so on (`fresh` finds such texts: they
// answer otherwise in one line with a letter before them). And a mark or a
// U+2060 behind U+200B is drawn over nothing, so that nobody sees on which line it is.
// Needs Playwright with its Chromium.
const { chromium } = require('playwright')

let seed = 7
const below = n => { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return Math.floor(seed / 4294967296 * n) }
const pick = list => list[below(list.length)]

const classes = `AI 226A 256F 2616|AK 1B1B 1B48 1B4B|AL 41 7A 275 3FD 80C AAB 12E5 1DBF 2342|AS 1BC5 1BCE 1BD4|B2 2014 2E3A
BA 964 17D8 1B4E 2008 2E45|BA AD|BB 2CC C84 F09|CJ 3087 31F3 3041|CL 7D F3B 2771 3017 301B 3002|CM 300 737 900 20D7
CP 29 5D 2E56|EB 26F9 270B|EM 1F3FB 1F3FD|EX 21 3F 61F 1802 FF01|GL A0 35E F0C|H2 BCD8 CCD0|H3 AC3A D38E|HH 2010 58A 2012
HL 5D9 5DF 5EA|HY 2D|ID 2F23 30AE 65E5 329F 1F600|IN 2026 2025 22EF|IS 2C 2E 3A 37E|JL 1101 1123|JT 11BF 11CD|JV 1162 117C
NS 2047 3005 301C 30FB|NU 30 37 1049 1BB9|OP 28 5B 201E 276E 3018 300C|PO 25 2031 B0 2103|PR 24 2B A5 20AC 2116|QU 22 27 201B 2E05
QU 201C 2018 AB|QU 201D 2019 BB|RI 1F1EE 1F1F7|SY 2F|WJ 2060|ZW 200B|ZWJ 200D`.split(/[|\n]/).map(x => x.split(' ').slice(1).map(y => parseInt(y, 16)))

const asks = [
  ['', '', '', 500], ['strict', 'line-break:strict', '', 150], ['loose', 'line-break:loose', '', 150],
  ['eastern', '', 'zh', 200], ['eastern', 'line-break:normal', 'ja', 100], ['strict', 'line-break:strict', 'ja', 50],
  ['loose eastern', 'line-break:loose', 'ja', 200], ['break-all', 'word-break:break-all', '', 200],
  ['keep-all', 'word-break:keep-all', '', 200], ['loose keep-all eastern', 'line-break:loose;word-break:keep-all', 'zh', 100]
]

// (in the page) the places of each text, and those of the text with `before` in front of it
function look ([texts, css, lang]) {
  const range = document.createRange()
  const places = text => {
    const div = document.createElement('div')
    div.style.cssText = css
    div.lang = lang
    div.append(text)
    document.body.append(div)
    const out = []
    let at = 0, last = null
    for (const [i, c] of [...text].entries()) {
      range.setStart(div.firstChild, at)
      range.setEnd(div.firstChild, at += c.length)
      const boxes = range.getClientRects()
      if (!boxes.length) continue
      const y = boxes[boxes.length - 1].top
      if (last !== null && y > last + 2) out.push(i)
      last = y
    }
    div.remove()
    return out
  }
  return texts.map(t => [places(t), places('a' + t).map(i => i - 1)])
}

(async () => {
  const browser = await chromium.launch()
  const page = await browser.newPage()
  await page.setContent('<!DOCTYPE html><style>*{margin:0}body{font:10px Liberation Mono}div{width:0}</style><body>')
  for (const [words, css, lang, many] of asks) {
    const texts = Array.from({ length: many }, () => String.fromCodePoint(...Array.from({ length: 2 + below(5) }, () => pick(pick(classes)))))
    const answers = await page.evaluate(look, [texts, css, lang])
    texts.forEach((t, i) => {
      const [own, other] = answers[i]
      const fresh = own.join() !== other.filter(x => x > 0).join()
      if (fresh || /\u200b[\p{M}\u200d\u2060]/u.test(t)) return
      console.log([words, [...t].map(c => c.codePointAt(0).toString(16).toUpperCase()).join(' '), own.join(' ')].join('\t'))
    })
  }
  await browser.close()
})()
