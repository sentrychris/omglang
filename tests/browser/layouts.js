// Makes up small layouts, asks Chromium and our browser where the boxes
// are, and prints the smallest layouts on which the two differ:
//
//     node tests/browser/layouts.js BROWSER [SEED] [COUNT] [KINDS]
//     node tests/browser/layouts.js BROWSER FILE
//
// BROWSER is a built tools/browser/browser.omg. KINDS are some of block,
// inline, float, abs, flex, grid and table, with commas. A FILE has a
// layout in each line, and both answers are printed for each. It needs
// Playwright with its Chromium.
//
// Letters are of different widths in the two, so layouts hold none.
// Those of pages/js/layout.html were found with this.
const { chromium } = require('playwright')
const { execFileSync } = require('child_process')
const fs = require('fs')
const os = require('os')
const path = require('path')

const WIDTH = 400
const NEAR = 1.6 // so many pixels do not count
const AT_ONCE = 60

// ---- making up ----

let state = 1
const random = () => {
  state = (state * 1664525 + 1013904223) % 4294967296
  return state / 4294967296
}
const chance = p => random() < p
const whole = (from, to) => from + Math.floor(random() * (to - from + 1))
const pick = list => list[whole(0, list.length - 1)]

const SIZES = ['50px', '120px', '50%', '100%', '30px', '300px', '200px', 'auto', 'max-content', 'min-content', 'fit-content']
const PLACES = ['center', 'start', 'end', 'stretch', 'flex-start', 'flex-end', 'baseline']
const SHARES = ['center', 'start', 'end', 'stretch', 'space-between', 'space-around', 'space-evenly']
const TRACKS = ['1fr', '2fr', '50px', 'auto', '30%', 'minmax(40px, 1fr)', 'minmax(0, 1fr)', 'min-content', 'max-content', '100px', 'fit-content(60px)', 'minmax(auto, 80px)', '20px']
const LINES = ['1', '2', '3', '-1', '-2', 'span 2', 'auto', '2 / 4', '1 / -1', 'span 2 / 4', '1 / span 3', 'a', 'b', '3 / 1']
const LISTS = ['repeat(auto-fill, 60px)', 'repeat(auto-fit, minmax(70px, 1fr))', 'repeat(2, 1fr 30px)', '[a] 60px [b] 1fr [c]', 'repeat(auto-fill, minmax(20%, 1fr)) 30px']

// How often a box has a property, and what it may say.
const ANY = [
  [0.35, 'margin', ['5px', '0 10px', '10px 0', '-5px 0 0 5px', '20px 5px 0', 'auto', '0 auto', '5% 0', '0 0 0 auto']],
  [0.25, 'padding', ['5px', '0 10px', '10px 0 0', '3%']],
  [0.2, 'border', ['1px solid', '3px solid']],
  [0.15, 'box-sizing', ['border-box']],
  [0.45, 'width', SIZES],
  [0.35, 'height', ['20px', '50px', '50%', '100%', '10px', '80px', 'auto']],
  [0.07, 'min-width', ['60px', '50%', '100%', '0']],
  [0.07, 'max-width', ['60px', '50%', '100%']],
  [0.06, 'min-height', ['40px', '50%']],
  [0.06, 'max-height', ['15px', '50%']],
  [0.08, 'overflow', ['hidden']],
  [0.05, 'text-align', ['center', 'right', 'left']],
  [0.05, 'line-height', ['0', '30px', '2']],
  [0.05, 'white-space', ['nowrap']],
  [0.03, 'aspect-ratio', ['1', '2 / 1', '1 / 3']]
]
const INSIDE = {
  flex: [
    [0.3, 'flex', ['1', '2', '0 0 50px', '1 1 100px', 'none', 'auto', '0 1 auto', '1 0 0%']],
    [0.15, 'align-self', PLACES],
    [0.1, 'order', ['-1', '1', '2']]
  ],
  grid: [
    [0.35, 'grid-column', LINES],
    [0.25, 'grid-row', LINES],
    [0.08, 'grid-area', ['a', 'b', '1 / 2 / 3 / 4', 'x']],
    [0.15, 'align-self', PLACES],
    [0.1, 'justify-self', PLACES],
    [0.1, 'order', ['-1', '1', '2']]
  ],
  cell: [
    [0.3, 'width', ['40px', '50%', '120px', '10%']],
    [0.2, 'height', ['30px', '50%']],
    [0.3, 'padding', ['3px', '0', '5px 10px']],
    [0.2, 'border', ['1px solid', '5px solid']],
    [0.3, 'vertical-align', ['middle', 'bottom', 'top', 'baseline']]
  ]
}
const OF_FLEX = [
  [0.35, 'flex-direction', ['column', 'row-reverse', 'column-reverse']],
  [0.4, 'flex-wrap', ['wrap', 'wrap', 'wrap-reverse']],
  [0.3, 'gap', ['5px', '10px 3px', '5%']],
  [0.4, 'justify-content', SHARES],
  [0.35, 'align-items', PLACES],
  [0.15, 'align-content', SHARES]
]
const OF_GRID = [
  [0.2, 'grid-auto-flow', ['column', 'dense', 'column dense']],
  [0.4, 'gap', ['5px', '10px 3px', '5%']],
  [0.15, 'justify-items', PLACES],
  [0.15, 'align-items', PLACES],
  [0.15, 'justify-content', SHARES],
  [0.15, 'align-content', SHARES],
  [0.12, 'grid-template-areas', ["'a a b' 'c d b'", "'a b' 'a c'", "'a . b'"]]
]
const OF_TABLE = [
  [0.4, 'border-spacing', ['4px', '2px 6px', '0']],
  [0.2, 'border-collapse', ['collapse']],
  [0.2, 'table-layout', ['fixed']]
]

const say = (box, list) => {
  for (const [often, name, values] of list) {
    if (chance(often)) box.style.push(`${name}: ${pick(values)}`)
  }
}

const tracks = n => Array.from({ length: n }, () => pick(TRACKS)).join(' ')

const displays = kinds => [
  ...Array(5).fill('block'),
  ...(kinds.inline ? ['inline', 'inline', ...Array(4).fill('inline-block')] : []),
  ...(kinds.flex ? ['flex', 'flex', 'flex', 'inline-flex'] : []),
  ...(kinds.grid ? ['grid', 'grid', 'grid', 'inline-grid'] : []),
  ...(kinds.table ? ['table', 'inline-table'] : [])
]

const makeTable = (box, depth, kinds) => {
  say(box, OF_TABLE)
  for (let rows = whole(1, 3); rows > 0; rows--) {
    const row = { tag: 'div', style: ['display: table-row'], kids: [] }
    for (let cells = whole(1, 3); cells > 0; cells--) {
      const cell = { tag: 'div', style: ['display: table-cell'], kids: [] }
      say(cell, INSIDE.cell)
      if (depth > 0) cell.kids.push(makeBox(depth - 1, '', kinds))
      row.kids.push(cell)
    }
    box.kids.push(row)
  }
}

// A box with others in it, `depth` deep, in a box of the kind `around`.
const makeBox = (depth, around, kinds, shown) => {
  const box = { tag: 'div', style: [], kids: [] }
  shown = shown || pick(displays(kinds))
  if (shown != 'block') box.style.push(`display: ${shown}`)
  if (shown == 'inline') {
    box.tag = 'span'
    if (chance(0.3)) box.style.push(`padding: 0 ${pick(['4px', '10px 0 0'])}`)
    if (chance(0.3)) box.style.push(`margin: 0 ${pick(['4px', '10px 0 -3px'])}`)
  } else {
    say(box, ANY)
  }
  if (kinds.float && chance(0.2)) box.style.push(`float: ${pick(['left', 'right'])}`)
  if (kinds.float && chance(0.08)) box.style.push(`clear: ${pick(['left', 'right', 'both'])}`)
  if (chance(0.06)) box.style.push('position: relative', `${pick(['left', 'top', 'right', 'bottom'])}: ${pick(['5px', '-5px', '10%'])}`)
  if (kinds.abs && chance(0.08)) {
    box.style.push('position: absolute')
    for (const side of ['left', 'right', 'top', 'bottom']) {
      if (chance(0.4)) box.style.push(`${side}: ${pick(['0', '5px', '10%', '-5px'])}`)
    }
  }
  if (around) say(box, INSIDE[around])
  if (shown.endsWith('table')) {
    makeTable(box, depth, kinds)
    return box
  }
  if (shown.endsWith('flex')) say(box, OF_FLEX)
  if (shown.endsWith('grid')) {
    if (chance(0.8)) box.style.push(`grid-template-columns: ${chance(0.4) ? pick(LISTS) : tracks(whole(1, 4))}`)
    if (chance(0.4)) box.style.push(`grid-template-rows: ${tracks(whole(1, 3))}`)
    if (chance(0.3)) box.style.push(`grid-auto-rows: ${tracks(1)}`)
    if (chance(0.15)) box.style.push(`grid-auto-columns: ${tracks(1)}`)
    say(box, OF_GRID)
  }
  const inner = shown.endsWith('flex') ? 'flex' : shown.endsWith('grid') ? 'grid' : ''
  const many = depth == 0 ? 0 : pick([0, 0, 1, 1, 2, 2, 3, 3, 4, 5])
  for (let i = 0; i < many; i++) {
    box.kids.push(makeBox(depth - 1, inner, kinds, shown == 'inline' ? pick(['inline', 'inline-block']) : false))
    if (chance(0.3)) box.kids.push(' ')
  }
  if (!many && shown != 'inline') {
    if (chance(0.7)) box.style.push(`min-height: ${whole(3, 30)}px`)
    if (shown == 'inline-block') box.style.push(`width: ${whole(8, 140)}px`)
  }
  return box
}

const written = box => {
  if (typeof box == 'string') return box
  const style = box.style.length ? ` style="${box.style.join('; ')}"` : ''
  return `<${box.tag}${style}>${box.kids.map(written).join('')}</${box.tag}>`
}

// ---- asking both ----

const HEAD = `<!DOCTYPE html><style>
body { margin: 0; font: 10px/20px sans-serif }
body > div { position: absolute; left: 0; width: ${WIDTH}px }
</style><body>
`
const TAIL = `<script>
for (const layout of document.querySelectorAll('body > div')) {
  const top = layout.getBoundingClientRect().top
  console.log('# ' + Array.from(layout.querySelectorAll('*'), e => {
    const r = e.getBoundingClientRect()
    return [r.x, r.y - top, r.width, r.height].map(n => Math.round(n * 10) / 10).join()
  }).join(' '))
}
</script>`

let page, browser, folder

const answers = text => text.split('\n').filter(l => l.startsWith('#')).map(l => l.slice(2).trim())

// What Chromium and our browser say about layouts: [[theirs, ours], ...].
const ask = async layouts => {
  const file = path.join(folder, 'layouts.html')
  fs.writeFileSync(file, HEAD + layouts.map((l, i) => `<div style="top: ${i * 1500}px">${l}</div>\n`).join('') + TAIL)
  let said = ''
  const hear = message => { said += message.text() + '\n' }
  page.on('console', hear)
  await page.goto('file://' + file)
  page.off('console', hear)
  const theirs = answers(said)
  const ours = answers(execFileSync(browser, ['--console', '--page-only', '--size', '900x700', '--dump', file], { encoding: 'utf8', maxBuffer: 1 << 28 }))
  if (theirs.length != layouts.length || ours.length != layouts.length) {
    throw new Error(`${layouts.length} layouts, ${theirs.length} answers from Chromium, ${ours.length} from ours`)
  }
  return theirs.map((t, i) => [t, ours[i]])
}

const differ = ([theirs, ours]) => {
  const a = theirs.split(/[ ,]/), b = ours.split(/[ ,]/)
  return a.length != b.length || a.some((n, i) => Math.abs(n - b[i]) > NEAR)
}

// ---- making smaller ----

// Every layout that is `boxes` with one thing less.
const smaller = boxes => {
  const out = []
  const walk = (list, put) => {
    list.forEach((box, i) => {
      const rest = [...list.slice(0, i), ...list.slice(i + 1)]
      put(rest)
      if (typeof box == 'string') return
      if (box.kids.length) put([...list.slice(0, i), ...box.kids, ...list.slice(i + 1)])
      const other = changed => put([...list.slice(0, i), { ...box, ...changed }, ...list.slice(i + 1)])
      box.style.forEach((_, k) => other({ style: box.style.filter((_, j) => j != k) }))
      walk(box.kids, kids => other({ kids }))
    })
  }
  walk(boxes, list => out.push(list))
  return out.filter(l => l.length).sort((a, b) => written({ tag: '', style: [], kids: a }).length - written({ tag: '', style: [], kids: b }).length)
}

const text = boxes => boxes.map(written).join('')

const smallest = async boxes => {
  for (;;) {
    const less = smaller(boxes)
    let found = false
    for (let i = 0; i < less.length && !found; i += AT_ONCE) {
      const some = less.slice(i, i + AT_ONCE)
      const at = (await ask(some.map(text))).findIndex(differ)
      if (at >= 0) found = some[at]
    }
    if (!found) return boxes
    boxes = found
  }
}

const main = async () => {
  const [seed, count, kinds] = process.argv.slice(3)
  browser = path.resolve(process.argv[2])
  folder = fs.mkdtempSync(path.join(os.tmpdir(), 'layouts-'))
  const chrome = await chromium.launch()
  page = await chrome.newPage({ viewport: { width: 900, height: 700 } })
  if (seed && isNaN(seed)) {
    const layouts = fs.readFileSync(seed, 'utf8').split('\n').filter(l => l.trim())
    const said = await ask(layouts)
    layouts.forEach((l, i) => console.log(`${differ(said[i]) ? 'differs' : 'same   '} ${l}\n        Chromium ${said[i][0]}\n        ours     ${said[i][1]}`))
  } else {
    const has = Object.fromEntries((kinds || 'block,inline,float,abs,flex,grid,table').split(',').map(k => [k, true]))
    const wanted = Number(count || 300)
    let different = 0
    for (let done = 0; done < wanted; done += AT_ONCE) {
      const layouts = []
      for (let i = done; i < Math.min(done + AT_ONCE, wanted); i++) {
        state = Number(seed || 1) * 100003 + i
        for (let k = 0; k < 5; k++) random()
        layouts.push(Array.from({ length: whole(1, 2) }, () => makeBox(whole(1, 3), '', has)))
      }
      const said = await ask(layouts.map(text))
      for (let i = 0; i < layouts.length; i++) {
        if (!differ(said[i])) continue
        different++
        const small = text(await smallest(layouts[i]))
        const [[theirs, ours]] = await ask([small])
        console.log(`${small}\n        Chromium ${theirs}\n        ours     ${ours}`)
      }
    }
    console.log(`${different} of ${wanted} layouts differ`)
  }
  await chrome.close()
  fs.rmSync(folder, { recursive: true })
}

main()
