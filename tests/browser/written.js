// What Chromium writes by itself into small pages: the numbers and bullets
// of lists, ::before and ::after, counters, quotation marks.
//
//     node tests/browser/written.js FILE               fills in the answers of
//                                                      written.txt anew
//     node tests/browser/written.js --random SEED N    makes N more pages up
//
// Each page is a line of HTML, and the line after it, which begins with "= ",
// is its text from top to bottom, with what the style sheet wrote in { }.
// Needs Playwright with its Chromium.
const { chromium } = require('playwright')
const fs = require('fs')

let seed = 1
const below = n => { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return Math.floor(seed / 4294967296 * n) }
const pick = list => list[below(list.length)]
const some = (n, make) => Array.from({ length: n }, make)

const names = ['a', 'b', 'list-item']
const styles = ['decimal', 'lower-roman', 'upper-alpha', 'lower-greek', 'disc', 'square', 'none', '"*"', 'hebrew', 'decimal-leading-zero', 'mine', 'cjk-decimal', 'symbols(cyclic "+" "-")', 'nothing']
const count = () => pick([
  () => `counter-reset:${pick(names)}${pick(['', ' 3', ' -2'])}`,
  () => `counter-reset:${pick(names)} ${pick(names)} 7`,
  () => `counter-increment:${pick(names)}${pick(['', ' 2', ' -1', ' 0'])}`,
  () => `counter-increment:${pick(names)}`,
  () => `counter-set:${pick(names)} ${below(9)}`
])()
const content = () => 'content:' + some(1 + below(2), () => pick([
  () => `counter(${pick(names)})`, () => `counter(${pick(names)},${pick(styles)})`,
  () => `counters(${pick(names)},".")`, () => `counters(${pick(names)},"-",${pick(styles)})`,
  () => pick(['open-quote', 'close-quote', 'no-open-quote', 'no-close-quote']), () => '"x"', () => 'attr(title)', () => 'attr(lang,"?")'
])()).join(' ')
const plain = () => pick([
  count, count, count, () => `list-style-type:${pick(styles)}`, () => 'list-style:inside', () => `list-style:${pick(styles.slice(0, 7))} inside`,
  () => 'display:list-item', () => 'display:contents', () => 'display:none', () => 'display:block', () => 'quotes:"<" ">" "(" ")"', () => 'quotes:none'
])()
const tags = ['ol', 'ul', 'li', 'li', 'li', 'p', 'div', 'q', 'span', 'section']
const selector = () => pick([() => pick(tags), () => '.' + pick(['x', 'y', 'z']), () => pick(tags) + ' ' + pick(tags), () => pick(tags) + ':nth-child(2)'])()
const rule = () => below(2) ? `${selector()}{${some(1 + below(2), plain).join(';')}}`
  : `${selector()}::${pick(['before', 'before', 'after', 'marker'])}{${[content(), ...some(below(2), count)].join(';')}}`
let room = 0                   // how many more elements this page may have
const node = depth => {
  if (room-- <= 0) return ''
  const tag = pick(tags)
  const attrs = [below(3) ? '' : ` class=${pick(['x', 'y', 'z'])}`, below(12) ? '' : ` lang=${pick(['de', 'fr', 'ja', 'xx'])}`, below(9) ? '' : ' title=t']
  if (tag === 'ol') attrs.push(pick(['', '', '', ' start=5', ' reversed', ' reversed start=9']))
  if (tag === 'li') attrs.push(below(8) ? '' : ` value=${below(20)}`)
  const inside = depth > 3 || !below(4) ? pick(['t', 'u', '']) : (below(3) ? '' : pick(['v', 'w'])) + some(1 + below(4), () => node(depth + 1)).join('')
  return `<${tag}${attrs.join('')}>${inside}</${tag}>`
}
const made = () => {
  room = 3 + below(9)
  return `<style>@counter-style mine{system:${pick(['cyclic', 'fixed 2', 'symbolic', 'alphabetic', 'numeric'])};symbols:A B "c";prefix:"(";suffix:") ";${pick(['', 'range:2 5;', 'pad:3 "0";', 'negative:"<" ">";'])}}${some(2 + below(6), rule).join('')}</style>${some(1 + below(3), () => node(0)).join('')}`
}

async function ask (page, session, html) {
  await page.setContent('<!DOCTYPE html><body>' + html)
  const shot = await session.send('DOMSnapshot.captureSnapshot', { computedStyles: [] })
  const doc = shot.documents[0]
  const kind = {}
  doc.nodes.pseudoType.index.forEach((at, i) => { kind[at] = shot.strings[doc.nodes.pseudoType.value[i]] })
  const kids = {}
  doc.nodes.parentIndex.forEach((up, at) => { (kids[up] ||= []).push(at) })
  const texts = {}
  doc.layout.nodeIndex.forEach((at, i) => { if (doc.layout.text[i] >= 0) (texts[at] ||= []).push(shot.strings[doc.layout.text[i]]) })
  let out = ''
  // (what ::after says is listed before what is in the element)
  const place = at => ({ marker: 0, before: 1, after: 3 })[kind[at]] ?? 2
  const walk = (at, own) => {
    own ||= at in kind
    for (const text of texts[at] || []) out += own ? '{' + text + '}' : text
    for (const k of (kids[at] || []).sort((a, b) => place(a) - place(b) || a - b)) walk(k, own)
  }
  walk(0, false)
  return out.replace(/\}\{/g, '').replace(/\s+/g, ' ').replace(/\{\}/g, '').trim()
}

(async () => {
  const browser = await chromium.launch()
  const page = await browser.newPage()
  const session = await page.context().newCDPSession(page)
  if (process.argv[2] === '--random') {
    seed = Number(process.argv[3])
    const out = []
    for (let i = 0; i < Number(process.argv[4]); i++) {
      const html = made()
      out.push(html, '= ' + await ask(page, session, html))
    }
    console.log(out.join('\n'))
  } else {
    const lines = fs.readFileSync(process.argv[2], 'utf8').split('\n').filter(line => !line.startsWith('= '))
    const out = []
    for (const line of lines) {
      out.push(line)
      if (line !== '' && !line.startsWith('# ')) out.push('= ' + await ask(page, session, line))
    }
    fs.writeFileSync(process.argv[2], out.join('\n'))
  }
  await browser.close()
})()
