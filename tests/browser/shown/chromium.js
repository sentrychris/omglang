// The pages beside this file as Chromium shows them. How chromium.png and
// the others were made:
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
  for (const [name, picture, height] of [['page', 'chromium', 1339], ['moved', 'moved', 515], ['behind', 'behind', 1236], ['large', 'large', 412], ['rolled', 'rolled', 721], ['framed', 'framed', 309], ['canvas', 'canvas', 309], ['lines', 'lines', 515], ['ontop', 'ontop', 309], ['icons', 'icons', 412], ['written', 'written', 309], ['dark', 'dark', 309], ['columns', 'columns', 412], ['fields', 'fields', 618], ['mixed', 'mixed', 721], ['many', 'many', 309], ['handed', 'handed', 309], ['bordered', 'bordered', 515], ['staying', 'staying', 412], ['staying', 'stayed', 412]]) {
    const page = await browser.newPage({ viewport: { width: 800, height } })
    await page.goto(`http://127.0.0.1:${server.address().port}/shown/${name}.html`)
    if (name === 'canvas') await page.waitForTimeout(500) // it draws more a little later
    if (picture === 'stayed') await page.evaluate(() => scrollTo(0, 150))
    await page.screenshot({ path: path.join(__dirname, picture + '.png') })
  }
  await browser.close()
  server.close()
})
