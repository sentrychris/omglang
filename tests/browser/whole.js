// Where Chromium puts the elements of whole pages, with a doctype and
// without one: what the older rules ("quirks") change.
//
//     node tests/browser/whole.js FILE               fills in the answers of
//                                                    whole.txt anew
//     node tests/browser/whole.js --random SEED N    makes N more pages up
//
// Each page is a line of HTML, and the line after it, which begins with "= ",
// is the place and size of <html>, <body> and all that is in it: x,y,w,h.
// PIC stands for the address of a picture of one pixel. Pages whose answer
// depends on the font are left out. Needs Playwright with its Chromium.
const { chromium } = require('playwright')
const fs = require('fs')

let seed = 1
const chance = () => { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return seed / 4294967296 }
const below = n => Math.floor(chance() * n)
const pick = list => list[below(list.length)]
const some = (n, make) => Array.from({ length: n }, make)

const heights = ['height:50%', 'height:100%', 'height:30', 'height:20px', 'min-height:50%', 'height:0']
const margins = ['margin:10px 0', 'margin-top:5px', 'margin:0', 'margin-bottom:12px', 'margin:-4px 0', 'margin:7']
const edges = ['border:1px solid', 'padding:3px', 'padding-top:2px', 'padding-bottom:4', 'border-bottom:2px solid']
const lines = ['line-height:30px', 'line-height:8px', 'line-height:1']
const style = (share, ...lists) => {
  const said = lists.filter(() => chance() < share).map(pick)
  return said.length ? ` style="${said.join(';')}"` : ''
}
const inline = deep => some(1 + below(3), () => pick([
  () => '<b>x</b>', () => '<b>x</b>', () => ' ', () => '<br>',
  () => `<img src=PIC width=${pick([10, 30])} height=${pick([5, 25])}>`, () => `<img src=PIC width=${pick([10, 30])} height=${pick([5, 25])}>`,
  () => deep > 0 ? `<a${style(0.4, lines, ['border:1px solid', 'padding:2px'])}>${inline(deep - 1)}</a>` : '',
  () => `<div style="display:inline-block;width:20px;height:${pick(['10px', '50%'])}"></div>`
])()).join('')
const cell = deep => {
  const tag = pick(['td', 'td', 'th'])
  return `<${tag}${pick(['', '', '', ' width=30', ' height=40', ' valign=top'])}${style(0.15, heights)}>${chance() < 0.6 ? blocks(deep - 1) : inline(1)}</${tag}>`
}
const block = deep => {
  const kind = chance()
  if (kind < 0.3 || deep === 0) {
    const tag = pick(['p', 'div', 'h3', 'div', 'blockquote', 'form'])
    return `<${tag}${style(0.3, heights, margins, edges, lines)}>${chance() < 0.8 ? inline(1) : ''}</${tag}>`
  }
  if (kind < 0.5) return `<div${style(0.3, heights, margins, edges, ['overflow:hidden', 'float:left', 'display:flow-root', 'display:flex'])}>${blocks(deep - 1)}</div>`
  if (kind < 0.65) return `<ul${style(0.25, margins, edges)}>${some(1 + below(2), () => `<li${style(0.2, margins)}>${blocks(deep - 1)}</li>`).join('')}</ul>`
  if (kind < 0.95) return `<table cellspacing=0${pick(['', ' border=1', ' cellpadding=0', ' width=100', ' height=80'])}>${some(1 + below(2), () => `<tr>${some(1 + below(3), () => cell(deep)).join('')}</tr>`).join('')}</table>`
  return inline(1)
}
const blocks = deep => some(1 + below(2), () => block(deep)).join('')
const made = () => pick(['', '', '<!DOCTYPE html>']) +
  `<style>b{font-size:0}body{font:10px/20px sans-serif${pick(['', '', ';margin:0', ';padding:0 0 5px', ';border:1px solid', ';margin:20px 0', ';height:50%'])}}` +
  `${pick(['', '', '', 'html{padding:3px}', 'html{margin:0 auto;width:300px}', 'html{height:50%}'])}</style><body>${blocks(2)}`

// (setContent() would do for a page with a doctype, but not without)
let shown = ''
const ask = async (page, html, font) => {
  shown = html.replace(/PIC/g, 'data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7').replace(/sans-serif/g, font)
  await page.goto('http://page.test/')
  return page.evaluate(() => [...document.querySelectorAll('html, body, body *')].filter(e => e.tagName !== 'BR').map(e => {
    const r = e.getBoundingClientRect()
    return [r.x, r.y, r.width, r.height].map(v => Math.round(v * 10) / 10).join()
  }).join(' '))
}

(async () => {
  const browser = await chromium.launch()
  const page = await browser.newPage({ viewport: { width: 900, height: 700 } })
  await page.route('**/*', route => route.fulfill({ contentType: 'text/html', body: shown }))
  const out = []
  if (process.argv[2] === '--random') {
    seed = Number(process.argv[3])
    for (let i = 0; i < Number(process.argv[4]); i++) {
      const html = made()
      const said = await ask(page, html, 'sans-serif')
      if (said === await ask(page, html, 'DejaVu Sans')) out.push(html, '= ' + said)
    }
    console.log(out.join('\n'))
  } else {
    for (const line of fs.readFileSync(process.argv[2], 'utf8').split('\n').filter(line => !line.startsWith('= '))) {
      out.push(line)
      if (line !== '' && !line.startsWith('# ')) out.push('= ' + await ask(page, line, 'sans-serif'))
    }
    fs.writeFileSync(process.argv[2], out.join('\n'))
  }
  await browser.close()
})()
