// The answers in texts.txt, worked out by Chromium:
//
//     node tests/browser/texts.js              # writes them into the file
//     node tests/browser/texts.js --new 7 100  # questions made up with seed 7: 100 series
//                                              # of settings and 100 sheets, answered
//
// It needs Playwright with its Chromium. The end of a line of the file is the answer;
// what stands there before does not matter.
const { chromium } = require('playwright')
const fs = require('fs')
const path = require('path')

const FILE = path.join(__dirname, 'texts.txt')

// In the page: the answer to a line [kind, question...]
const answers = lines => {
  const old = document.getElementById('sheet')
  const el = document.createElement('div')
  const attempt = f => { try { return f() } catch (e) { return false } }
  const rules = list => [...list].map(rule => rule.cssText)
  return lines.map(([kind, a, b], i) => {
    old.textContent = `/* ${i} */`          // the same text would leave the sheet as it is
    const sheet = old.sheet
    el.removeAttribute('style')
    if (kind == 'set') {
      el.style.setProperty(a, b)
      return el.style.getPropertyValue(a)
    }
    if (kind == 'series') {
      for (const [name, value, how] of a) {
        if (value === undefined) el.style.removeProperty(name)
        else el.style.setProperty(name, value, how || '')
      }
      return el.style.cssText
    }
    if (kind == 'style') return attempt(() => {
      old.textContent = 'a{' + a + '}'
      return old.sheet.cssRules[0].style.cssText
    })
    if (kind == 'selector') return attempt(() => {
      sheet.insertRule(a + '{}')
      return sheet.cssRules[0].selectorText
    })
    if (kind == 'rule') return attempt(() => {
      sheet.insertRule(a)
      return sheet.cssRules[0].cssText
    })
    old.textContent = a
    return rules(old.sheet.cssRules)
  })
}

// --- made up --------------------------------------------------------------------------------

let state = 1
const random = () => {
  // mulberry32
  state = state + 0x6D2B79F5 | 0
  let t = Math.imul(state ^ state >>> 15, 1 | state)
  t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t
  return ((t ^ t >>> 14) >>> 0) / 4294967296
}
const pick = list => list[Math.floor(random() * list.length)]
const chance = p => random() < p

const PARTS = ['a', 'b', 'i', 'div', 'p', '*', '.x', '.y', '#d', '#e', '[t]', '[t=v]', "[t='v']", ':hover', ':not(.x)', ':is(a,.y)', ':first-child',
  ':nth-child(2n + 1)', '::before', ':foo', '&', 'a.x', 'p.y', 'A', 'DIV:not(.x,.y)', ':where(b)', 'b:last-child', ':has(b)', '.x\\:y', ' ', '*|a']
const VALUES = {
  color: ['red', 'BLUE', '#0f0', 'rgb(1,2,3)', 'foo', 'rgb(1 2 3 / 50%)'], width: ['1px', '20PX', '3em', '-1px', '50%', 'calc(1px + 2px)', 'var(--v)', '1'],
  margin: ['1px', '1px 2px', 'auto', '0 1px 2px', 'foo', 'var(--v)'], 'margin-top': ['3px', 'foo', '-2px'], '--v': ['7px', '', '{a:b}', ' 8px ', 'var(--w)'],
  display: ['block', 'none', 'flex', 'foo'], border: ['1px solid', '2px dashed red', 'none', 'solid'], content: ["'x'", '"}"', 'none', "'a\\'b'"],
  background: ['red', 'url(x;y.png)', "url( 'a b' ) no-repeat", 'none'], opacity: ['.5', '2', '50%'], foo: ['1'], 'z-index': ['3', '1.5']
}
const some = (counts, f) => Array.from({ length: pick(counts) }, f).join('')

const selector = (deep = 0) => {
  const text = Array.from({ length: pick([1, 1, 1, 2, 3]) }, () => pick(PARTS)).join(pick([' ', '>', ' > ', '+', '~', ' ~ ', '  ', '']))
  return chance(.25) && deep < 2 ? text + pick([',', ', ', ',,']) + selector(1) : text
}
const setting = () => {
  const name = pick(Object.keys(VALUES)), value = pick(VALUES[name])
  let text = (chance(.9) ? name : name.toUpperCase()) + pick([':', ': ', ' : ', ':']) + value
  if (chance(.12)) text += pick(['!important', ' ! important ', ' !IMPORTANT', '!foo'])
  return chance(.04) ? pick([name, name + ' ' + value, ':' + value, name + ':', text + ';;', '(' + text, text + ')', text + ']', '{' + text + '}', text + '{x}',
    "'" + text, text + '/* ; */', '@foo;', '@foo{a:b}', '\\' + text]) : text
}
const body = deep => some([0, 1, 1, 2, 2, 3], () => deep < 3 && chance(.18) ? rule(deep + 1, true) : setting() + pick([';', ';', '; ', ';\n', ' ;', ';;', ''])) +
  (chance(.03) ? pick(['}', '{', ')', '(', "'", '<!--', '-->', ']']) : '')
const rule = (deep, inside) => {
  const kind = random()
  const block = () => '{' + (inside ? body(deep + 1) : rules(deep + 1)) + '}'
  if (kind < (inside ? .7 : .75)) return (inside ? pick(['', '', '', '> ', '+ ', '&', ' &:hover ']) : '') + selector() + pick(['{', ' {', '\n{ ']) + body(deep) + '}'
  if (kind < .85) return '@media ' + pick(['print', 'screen', '(min-width:1px)', '(max-width: 1PX)', 'foo and', 'not print', 'screen,print', '']) + block()
  if (kind < .9) return '@supports ' + pick(['(color:red)', '(foo:bar)', 'not (foo:bar)', '(color:red) or (foo:bar)', 'foo', 'selector(a>b)']) + block()
  if (kind < .94) return '@layer ' + pick(['a', 'b', '', 'a.b']) + block()
  return inside ? pick(['@layer a;', '@foo;', '@foo{}', '@font-face{font-family:x}']) : pick(['@layer a,b;', "@import 'x.css';", "@charset 'x';",
    '@keyframes k{from{top:1px}50%,60%{color:RED}foo{}}', '@foo{a{}}', '@foo;', '@font-face{font-family:X;src:url(x)}', '@namespace url(x);', '@page{margin:1cm}',
    "@property --v{syntax:'*';inherits:true}", '@container (min-width:1px){a{top:1px}}'])
}
const rules = deep => some([0, 1, 1, 2, 3], () => (deep < 4 ? rule(deep, false) : selector() + '{' + setting() + '}') +
  pick([...Array(12).fill(''), '\n', ' ', ';', '}', ')', '<!--', '-->', '{}', 'a', "'", '\\']))

const series = known => {
  const names = [...new Set(known.map(line => line[1]))]
  // names that have to do with each other
  const first = pick(names).split('-')[0]
  const near = names.filter(name => name.split('-')[0] == first)
  return Array.from({ length: 2 + Math.floor(random() * 6) }, () => {
    const name = pick(chance(.85) ? near : names)
    const said = pick(known.filter(line => line[1] == name))[2]
    return chance(.12) ? [name] : chance(.12) ? [name, said, 'important'] : chance(.06) ? [name, 'var(--x)'] : [name, said]
  })
}

const main = async () => {
  const browser = await chromium.launch()
  const page = await browser.newPage()
  await page.setContent('<!DOCTYPE html><style id=sheet></style>')
  const lines = fs.readFileSync(FILE, 'utf8').split('\n')
  const asked = lines.filter(line => line[0] == '[').map(line => JSON.parse(line).slice(0, line.startsWith('["set"') ? 3 : 2))
  const at = process.argv.indexOf('--new')
  if (at < 0) {
    const said = await page.evaluate(answers, asked)
    let i = 0
    fs.writeFileSync(FILE, lines.map(line => line[0] == '[' ? JSON.stringify([...asked[i], said[i++]]) : line).join('\n'))
  } else {
    state = +process.argv[at + 1]
    const known = asked.filter(line => line[0] == 'set')
    const more = []
    for (let i = 0; i < +process.argv[at + 2]; i++) more.push(['series', series(known)], ['sheet', rules(0) || 'a{}'])
    const said = await page.evaluate(answers, more)
    more.forEach((line, i) => console.log(JSON.stringify([...line, said[i]])))
  }
  await browser.close()
}

main()
