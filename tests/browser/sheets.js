// The answers in sheets.txt, worked out by Chromium:
//
//     node tests/browser/sheets.js
//
// It needs Playwright with its Chromium. For a new block write "= " alone
// as its fourth line.
const { chromium } = require('playwright')
const fs = require('fs')
const path = require('path')

const FILE = path.join(__dirname, 'sheets.txt')

const answer = ([sheet, body]) => {
  document.head.innerHTML = ''
  document.body.innerHTML = body
  const style = document.createElement('style')
  style.textContent = sheet
  document.head.append(style)
  return [...document.body.querySelectorAll('*')].map(e => getComputedStyle(e).order).join(' ')
}

const main = async () => {
  const browser = await chromium.launch()
  const page = await browser.newPage({ viewport: { width: 1000, height: 700 } })
  await page.setContent('<!DOCTYPE html><body></body>')
  const lines = fs.readFileSync(FILE, 'utf8').split('\n')
  for (const [i, line] of lines.entries()) {
    if (/^=/.test(line)) lines[i] = '= ' + await page.evaluate(answer, lines.slice(i - 2, i))
  }
  fs.writeFileSync(FILE, lines.join('\n'))
  await browser.close()
}

main()
