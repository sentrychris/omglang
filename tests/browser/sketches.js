// Random drawings on a <canvas>, by this browser and by Chromium, compared pixel by pixel:
//
//     node tests/browser/sketches.js BROWSER [KIND|all] [FIRST] [COUNT]     # which seeds
//     node tests/browser/sketches.js BROWSER fills 12 --show                # one, with its statements
//     node tests/browser/sketches.js --write                                # pages/js/canvas-theirs.js anew
//
// BROWSER is a built tools/browser/browser.omg. A pixel counts as different when one of its four
// parts, multiplied by its alpha, is off by more than 40 of 255. The three worst of
// each kind are named. It needs Playwright with its Chromium. The drawings are made by pages/js/sketch-maker.js.
const { chromium } = require('playwright')
const { execFileSync } = require('child_process')
const fs = require('fs')
const os = require('os')
const path = require('path')

const [browser, kind = 'all', first = '1', count = '20'] = process.argv.slice(2)
const show = process.argv.includes('--show')
const MAKER = fs.readFileSync(path.join(__dirname, 'pages/js/sketch-maker.js'), 'utf8')
const from = +first, to = show ? from + 1 : from + +count

const FONT = `data:font/ttf;base64,${fs.readFileSync(path.join(__dirname, '../../tools/draw/fonts/LiberationSans-Regular.ttf')).toString('base64')}`

const RUN = `
await document.fonts.add(new FontFace('Sketch', 'url(${FONT})')).load('16px Sketch')
const pic = sketched_picture()
for (let seed = ${from}; seed < ${to}; seed++) {
  const all = sketcher(seed).kinds
  for (const kind of ${JSON.stringify(kind)} == 'all' ? all : [${JSON.stringify(kind)}]) {
    const maker = sketcher(seed * 100 + all.indexOf(kind))
    const data = sketch(maker.make(kind), maker.w, maker.h, pic)
    let text = ''
    for (let i = 0; i < data.length; i++) text += String.fromCharCode(data[i])
    say('@' + kind + ' ' + seed + ' ' + btoa(text))
  }
}`

const wet = b => { const o = Buffer.from(b); for (let i = 0; i < o.length; i += 4) for (let k = 0; k < 3; k++) o[i + k] = Math.round(b[i + k] * b[i + 3] / 255); return o }

// What the pages canvas-paths.html and canvas-drawings.html compare with.
const write = async page => {
  const file = path.join(__dirname, 'pages/js/canvas-theirs.js')
  fs.writeFileSync(file, "const THEIRS = { paths: '', drawings: '' }\n")
  await page.goto('file://' + path.join(__dirname, 'pages/js/canvas-paths.html'))
  const paths = await page.evaluate(`MAPS.join('').replace(/.{4}/g, m => parseInt(m.replace(/#/g, '1').replace(/[.]/g, '0'), 2).toString(16))`)
  await page.goto('file://' + path.join(__dirname, 'pages/js/canvas-drawings.html'))
  const drawings = await page.evaluate(`(async () => {
    await document.fonts.load('16px Sketch')
    const pic = sketched_picture(), { kinds, w, h } = sketcher(1)
    let out = ''
    for (const kind of kinds) for (let i = 1; i <= COUNT; i++) {
      for (const v of boxed(sketch(sketcher(i * 100 + kinds.indexOf(kind)).make(kind), w, h, pic), w, h)) out += String.fromCharCode(v)
    }
    return btoa(out)
  })()`)
  fs.writeFileSync(file, `// Written by tests/browser/sketches.js --write, from Chromium ${page.context().browser().version()}.\nconst THEIRS = {\n  paths: '${paths}',\n  drawings: '${drawings}'\n}\n`)
}

;(async () => {
  const chrome = await chromium.launch()
  const page = await chrome.newPage()
  if (browser == '--write') {
    await write(page)
    return chrome.close()
  }
  const theirs = await page.evaluate(`(async () => { const out = []; const say = t => out.push(t); ${MAKER.replace("'use strict'", '')}; ${RUN}; return out })()`)
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'sketches-'))
  fs.writeFileSync(path.join(dir, 'page.html'), `<!DOCTYPE html><script>const say = t => console.log(t); ${MAKER}; (async () => { ${RUN} })()</script>`)
  const said = execFileSync(browser, ['--console', '--dump', '--wait', '60000', '--script-limit', '100000', path.join(dir, 'page.html')], { maxBuffer: 1 << 30, encoding: 'latin1' })
  const ours = said.split('\n').filter(l => l.startsWith('@'))
  for (const l of said.split('\n')) if (l.startsWith('Uncaught')) console.log(l)
  const results = []
  for (const line of theirs) {
    const [k, seed, data] = line.split(' ')
    const mine = ours.find(l => l.startsWith(`${k} ${seed} `))
    if (!mine) { console.log(`${k} ${seed}: nothing`); continue }
    const a = wet(Buffer.from(data, 'base64')), b = wet(Buffer.from(mine.split(' ')[2], 'base64'))
    let off = 0, sum = 0, most = 0
    for (let i = 0; i < a.length; i += 4) {
      let d = 0
      for (let j = 0; j < 4; j++) d = Math.max(d, Math.abs(a[i + j] - b[i + j]))
      if (d > 40) off++
      sum += d
      most = Math.max(most, d)
    }
    results.push({ name: `${k.slice(1)} ${seed}`, kind: k.slice(1), off, mean: sum / (a.length / 4), most, a, b })
  }
  results.sort((p, q) => p.off - q.off || p.mean - q.mean)
  const tell = r => console.log(`${r.name}: ${r.off} pixels differ, ${r.mean.toFixed(2)} on average, ${r.most} at most`)
  for (const name of new Set(results.map(r => r.kind))) results.filter(r => r.kind == name).slice(-3).forEach(tell)
  for (const name of new Set(results.map(r => r.kind))) {
    const some = results.filter(r => r.kind == name)
    console.log(`${name.padEnd(9)} ${some.length} drawings, ${some.filter(r => r.off == 0).length} without a different pixel, ` +
      `${(some.reduce((n, r) => n + r.off, 0) / some.length / 48).toFixed(3)}% of the pixels differ, ${(some.reduce((n, r) => n + r.mean, 0) / some.length).toFixed(2)} on average`)
  }
  if (show) {
    const lines = await page.evaluate(`(() => { ${MAKER.replace("'use strict'", '')}; return sketcher(${from} * 100 + sketcher(1).kinds.indexOf(${JSON.stringify(kind)})).make(${JSON.stringify(kind)}) })()`)
    console.log(lines.join('\n'))
    const put = async (data, name) => {
      const url = await page.evaluate(([t, w, h]) => {
        const c = document.createElement('canvas'), z = 5
        c.width = w * z; c.height = h * z
        const s = document.createElement('canvas'); s.width = w; s.height = h
        s.getContext('2d').putImageData(new ImageData(Uint8ClampedArray.from(atob(t), c => c.charCodeAt(0)), w, h), 0, 0)
        const x = c.getContext('2d'); x.fillStyle = 'white'; x.fillRect(0, 0, w * z, h * z); x.imageSmoothingEnabled = false; x.drawImage(s, 0, 0, w * z, h * z)
        return c.toDataURL()
      }, [data, 80, 60])
      fs.writeFileSync(name, Buffer.from(url.split(',')[1], 'base64'))
    }
    await put(theirs[0].split(' ')[2], path.join(os.tmpdir(), 'theirs.png'))
    await put(ours[0].split(' ')[2], path.join(os.tmpdir(), 'ours.png'))
    console.log(`pictures: ${os.tmpdir()}/theirs.png, ours.png`)
  }
  await chrome.close()
})()
