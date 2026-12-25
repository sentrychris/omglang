// The page beside this file as Chromium shows it. How chromium.png was made:
//
//     node tests/browser/shown/chromium.js
//
// It needs Playwright with its Chromium. The page comes from a server of
// its own, because Chromium takes no masks from files.
const { chromium } = require('playwright')
const http = require('http')
const fs = require('fs')
const path = require('path')

const KINDS = { '.html': 'text/html', '.svg': 'image/svg+xml', '.png': 'image/png' }

const server = http.createServer((request, answer) => {
  const file = path.join(__dirname, path.basename(request.url))
  if (!fs.existsSync(file)) {
    answer.writeHead(404).end()
    return
  }
  answer.writeHead(200, { 'Content-Type': KINDS[path.extname(file)] || 'text/plain' })
  answer.end(fs.readFileSync(file))
})

server.listen(0, '127.0.0.1', async () => {
  const browser = await chromium.launch()
  const page = await browser.newPage({ viewport: { width: 800, height: 1339 } })
  await page.goto(`http://127.0.0.1:${server.address().port}/page.html`)
  await page.screenshot({ path: path.join(__dirname, 'chromium.png') })
  await browser.close()
  server.close()
})
