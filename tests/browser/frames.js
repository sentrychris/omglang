// What Chromium's pages hear when a user goes through frames with a mouse and keys, as a script for
// a window of ours (frames.script), from a list of steps:
//
//   bin/omg tests/browser/server.omg 19791 &
//   node tests/browser/frames.js http://127.0.0.1:19791 STEPS > SCRIPT
//
// A step is "move X Y", "click X Y [3]", "down", "up", "wheel N", "key NAME", "type TEXT", "sleep MS" or
// "echo TEXT", with places on the page. Each "wait" has what the title of tests/browser/pages/js/frames-hands.html is then.
// Needs Playwright. Where a wheel turns Playwright sends each turn to what is below the mouse at
// that moment, which no user can do, and it does not count two clicks as a double one: those lines
// of frames.script are ours.
const { chromium } = require('playwright'), fs = require('fs')
const KEYS = { down: 'ArrowDown', up: 'ArrowUp', left: 'ArrowLeft', right: 'ArrowRight', pagedown: 'PageDown', pageup: 'PageUp', end: 'End', home: 'Home', space: 'Space', tab: 'Tab', 'shift+tab': 'Shift+Tab', enter: 'Enter' }
const BAR = 42  // pixels above the page in our window
;(async () => {
  const [, , server, steps] = process.argv
  const b = await chromium.launch({ proxy: { server }, args: ['--proxy-bypass-list=<-loopback>'] })
  const p = await b.newPage({ viewport: { width: 1086, height: 689 } })
  await p.goto('http://one.test/page/frames-hands.html'); await p.waitForTimeout(300)
  const m = p.mouse, s = ['key f9', 'wait 1.']
  await m.move(900, 640 - BAR); await p.keyboard.press('F9')
  let n = 1
  for (const line of fs.readFileSync(steps, 'utf8').split('\n')) {
    const [op, ...a] = line.split(' '), v = a.map(Number)
    if (op === '') continue
    if (op === 'echo') { s.push(line); continue }
    if (op === 'sleep') { s.push(line); await p.waitForTimeout(v[0]); continue }
    if (op === 'click') { await m.click(v[0], v[1], { button: v[2] === 3 ? 'right' : 'left' }); s.push(`click ${v[0]} ${v[1] + BAR}${v[2] ? ' ' + v[2] : ''}`) }
    if (op === 'move') { await m.move(v[0], v[1]); s.push(`move ${v[0]} ${v[1] + BAR}`) }
    if (op === 'down') { await m.down(); s.push(line) }
    if (op === 'up') { await m.up(); s.push(line) }
    if (op === 'wheel') { for (let i = 0; i < Math.abs(v[0]); i++) await m.wheel(0, v[0] > 0 ? -80 : 80); s.push(line); await p.waitForTimeout(700) }
    if (op === 'key') { await p.keyboard.press(KEYS[a[0]] || a[0]); s.push(line); if (/^(page|home|end|up|down)/.test(a[0])) await p.waitForTimeout(500) }
    if (op === 'type') { await p.keyboard.type(a.join(' ')); s.push(line) }
    await p.waitForTimeout(80)
    await p.keyboard.press('F8'); await p.waitForTimeout(80)
    s.push('key f8', 'wait ' + await p.title(), 'key f9', `wait ${++n}.`)
    await p.keyboard.press('F9'); await p.waitForTimeout(40)
  }
  console.log(s.join('\n')); await b.close()
})()
