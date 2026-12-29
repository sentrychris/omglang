// Makes up expressions with BigInts, numbers and other values, asks Chromium and
// our browser what they give, and prints those on which the two differ:
//
//     node tests/browser/bigints.js BROWSER [SEED] [COUNT] [BITS]
//
// BROWSER is a built tools/browser/browser.omg, BITS how long the largest numbers
// are. The expressions are made by pages/js/bigint.html. It needs Playwright with
// its Chromium.
const { chromium } = require('playwright')
const { execFileSync } = require('child_process')
const fs = require('fs')
const os = require('os')
const path = require('path')

const [browser, seed = 1, count = 3000, bits = 1000] = process.argv.slice(2)
const text = fs.readFileSync(path.join(__dirname, 'pages/js/bigint.html'), 'utf8')
  .replace(/const SEED = .*/, `const SEED = ${+seed}, COUNT = ${+count}, MOST = ${+bits}, WHOLE = true;`)
const folder = fs.mkdtempSync(path.join(os.tmpdir(), 'bigints-'))
const page = path.join(folder, 'page.html')
fs.writeFileSync(page, text)

async function main() {
  const theirs = []
  const chrome = await chromium.launch()
  const tab = await chrome.newPage()
  tab.on('console', m => theirs.push(...m.text().split('\n')))
  tab.on('pageerror', e => theirs.push('Uncaught ' + e))
  await tab.goto('file://' + page)
  await tab.waitForTimeout(500)
  await chrome.close()
  const ours = execFileSync(browser, ['--console', '--dump', '--wait', '30000', page], { encoding: 'utf8', maxBuffer: 1 << 30 })
    .split(/^<!DOCTYPE/m)[0].trimEnd().split('\n')
  let differ = 0
  for (let i = 0; i < Math.max(theirs.length, ours.length); i++) {
    if (theirs[i] === ours[i]) continue
    differ++
    if (differ <= 20) console.log(`${String(theirs[i - 1]).slice(0, 600)}\n  Chromium: ${String(theirs[i]).slice(0, 300)}\n  ours:     ${String(ours[i]).slice(0, 300)}`)
  }
  fs.rmSync(folder, { recursive: true })
  console.log(`${count} expressions, ${theirs.length} lines, ${differ} differ`)
}
main()
