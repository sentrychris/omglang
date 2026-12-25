// Makes up pages with boxes that scroll, stick and stay, scrolls them in
// Chromium and in our browser, and prints the smallest pages on which the
// two differ:
//
//     node tests/browser/rolls.js BROWSER [SEED] [COUNT] [KINDS]
//     node tests/browser/rolls.js BROWSER same [SEED] [COUNT] [KINDS]
//
// BROWSER is a built tools/browser/browser.omg. KINDS are some of fixed and
// sticky, with a comma. With `same` it prints pages that the two agree on, in
// the lines of pages/js/rolls.html, whose script does the scrolling and says
// what comes of it. It needs Playwright with its Chromium.
const { chromium } = require('playwright')
const { execFile } = require('child_process')
const fs = require('fs')
const os = require('os')
const path = require('path')

// ---- making up ----

let state = 1
const random = () => {
  state = (Math.imul(state, 1664525) + 1013904223) >>> 0
  return state / 4294967296
}
const below = n => Math.floor(random() * n)
const chance = p => random() < p
const pick = list => list[below(list.length)]
const size = () => pick([20, 30, 45, 60, 80, 110, 150]) + 'px'

function box (deep, kinds) {
  const style = []
  const rolls = chance(0.45)
  if (rolls) style.push('overflow:' + pick(['auto', 'auto', 'scroll', 'hidden', 'hidden auto', 'auto hidden', 'clip', 'visible',
    'clip auto', 'scroll clip', 'auto;overflow-x:visible', 'hidden;overflow-y:visible']))
  if (rolls || chance(0.5)) style.push('height:' + size())
  else if (chance(0.15)) style.push('max-height:' + size())
  if (chance(0.5)) style.push('width:' + pick([size(), 'calc(100% + 40px)', 'calc(100% - 40px)', '300px']))
  if (chance(0.3)) style.push('padding:' + pick(['5px', '3px 9px', '0 0 12px', '7px 0 0 4px']))
  if (chance(0.3)) style.push('border:' + pick(['2px solid', '1px solid;border-left-width:6px']))
  if (chance(0.3)) style.push('margin:' + pick(['6px', '0 0 9px', '4px 11px', '-3px', '0 0 0 -5px']))
  if (chance(0.12)) style.push('float:' + pick(['left', 'right']))
  const position = pick(['', '', '', '', '', 'relative', 'relative', 'absolute', 'absolute', kinds.includes('fixed') ? 'fixed' : 'relative'])
  if (position) {
    style.push('position:' + position)
    if (chance(0.7)) style.push(pick(['top', 'bottom']) + ':' + pick([0, 5, 30, -8, 70]) + 'px')
    if (chance(0.7)) style.push(pick(['left', 'right']) + ':' + pick([0, 5, 30, -8, 90]) + 'px')
  } else if (kinds.includes('sticky') && chance(0.4)) {
    style.push('position:sticky;' + pick(['top', 'bottom', 'top', 'left']) + ':' + pick([0, 5, 12]) + 'px')
  }
  if (chance(0.08)) style.push('transform:' + pick(['translate(8px,5px)', 'scale(2);transform-origin:0 0', 'rotate(90deg);transform-origin:20px 20px']))
  if (chance(0.12)) style.push('display:' + pick(['flex', 'grid', 'inline-block', 'flex;flex-direction:column']))
  if (chance(0.08)) style.push('z-index:' + pick([-1, 1, 2]))
  if (chance(0.06)) style.push('opacity:.5')
  if (chance(0.05)) style.push('border-radius:9px')
  // Chromium finds what lies under the border of a box that scrolls and is
  // drawn on its own, so those have none
  const alone = rolls && /position|transform|z-index|opacity|flex|grid/.test(style.join(';'))
  let inside = ''
  if (deep > 0) for (let i = below(4); i >= 0; i--) inside += box(deep - 1, kinds)
  else if (chance(0.4)) for (let i = below(8); i >= 0; i--) inside += pick(['<b></b>', '<b></b>', `<b style="width:${size()}"></b>`, ' ', '<br>'])
  if (chance(0.1)) inside = `<span style="position:relative${chance(0.5) ? ';left:7px' : ''}"><b></b>${inside}</span>`
  return `<div style="${style.filter(s => !(alone && s.startsWith('border:'))).join(';')}">${inside}</div>`
}

// ---- asking both ----

const frame = fs.readFileSync(path.join(__dirname, 'pages/js/rolls.html'), 'utf8')
const [, before, after] = /^([^]*<script id="pages" type="text\/plain">\n)[^]*?(<\/script>[^]*)$/.exec(frame)
const folder = fs.mkdtempSync(path.join(os.tmpdir(), 'rolls-'))
let browser, ours, same
let turn = 0

const answers = lines => {
  const out = []
  for (const line of lines) {
    const [, page, what] = /^(\d+) (.*)$/.exec(line) || []
    if (page) (out[page - 1] = out[page - 1] || []).push(what)
  }
  return out
}

// Where a place is on an edge, to a pixel, there is nothing to compare.
const unsure = (at, x, y) => [[-1, -1], [1, 1], [-1, 1], [1, -1]].some(([a, b]) => at(x + a, y + b) !== at(x, y))
const alike = (want, got) => want.startsWith('hits') && got !== undefined && got.length === want.length
  ? [...want].every((c, i) => c === '~' || c === got[i])
  : want === got

async function compare (pages) {
  const file = path.join(folder, `${++turn}.html`)
  fs.writeFileSync(file, before + pages.join('\n') + '\n' + after)
  const mine = new Promise(resolve => execFile(ours, ['--console', '--page-only', '--size', '500x400', '--dump', file],
    { maxBuffer: 1 << 28, timeout: 60000 }, (_, text) => resolve(answers(String(text).split('\n')))))
  const page = await browser.newPage({ viewport: { width: 500, height: 400 } })
  const lines = []
  page.on('console', message => lines.push(message.text()))
  if (!same) await page.addInitScript(`window.unsure = ${unsure}`)
  await page.goto('file://' + file)
  await page.close()
  const got = await mine
  return answers(lines).map((want, i) => {
    const wrong = want.map((line, j) => [line, (got[i] || [])[j]]).filter(([a, b]) => !alike(a, b))
    return wrong.length ? wrong[0] : false
  })
}

// ---- cutting down ----

// The page without one element, without a box around others, and without one
// line of a style.
function smaller (page) {
  const out = []
  const open = []
  const tag = /<(\/?)(div|br|b)\b[^>]*>/g
  for (let m; (m = tag.exec(page));) {
    const end = tag.lastIndex
    if (m[2] === 'br') {
      out.push(page.slice(0, m.index) + page.slice(end))
    } else if (!m[1]) {
      open.push([m.index, end])
    } else {
      const [from, inside] = open.pop()
      out.push(page.slice(0, from) + page.slice(end))
      if (m[2] === 'div') out.push(page.slice(0, from) + page.slice(inside, m.index) + page.slice(end))
    }
  }
  for (const m of page.matchAll(/style="([^"]+)"/g)) {
    const lines = m[1].split(';')
    lines.forEach((_, i) => out.push(page.slice(0, m.index) + `style="${lines.filter((_, j) => j !== i).join(';')}"` + page.slice(m.index + m[0].length)))
  }
  return out.filter(p => p.includes('<div')).sort((a, b) => a.length - b.length)
}

async function cut (page, wrong) {
  const kind = wrong[0].split(' ')[0]
  for (let i = 0; i < 25; i++) {
    const tries = smaller(page).slice(0, 60)
    const found = tries.length ? await compare(tries) : []
    const next = found.findIndex(w => w && w[0].split(' ')[0] === kind)
    if (next < 0) break
    page = tries[next]
    wrong = found[next]
  }
  return [page, wrong]
}

;(async () => {
  const args = process.argv.slice(2)
  ours = path.resolve(args.shift())
  same = args[0] === 'same' && args.shift()
  state = +(args[0] || 1)
  const kinds = (args[2] || '').split(',')
  const pages = Array.from({ length: +(args[1] || 60) }, () => `${1 + below(1e9)} ${box(2, kinds)}${chance(0.5) ? box(2, kinds) : ''}`)
  browser = await chromium.launch()
  const found = await compare(pages)
  if (same) {
    pages.forEach((page, i) => { if (!found[i]) console.log(page) })
  } else {
    const wrong = pages.map((page, i) => [page, found[i]]).filter(p => p[1])
    console.log(`${wrong.length} of ${pages.length} differ`)
    for (const [page, [want, got]] of await Promise.all(wrong.slice(0, 5).map(p => cut(...p)))) console.log(`${page}\n    Chromium ${want}\n    here     ${got}`)
  }
  await browser.close()
  fs.rmSync(folder, { recursive: true })
})()
