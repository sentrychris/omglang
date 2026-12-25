// The SVG drawings of a list, one to a line, as Chromium shows them: a
// sheet of pictures of 64 x 64 pixels, ten in a row. How the file
// drawings.png beside this one was made:
//
//     node tests/draw/drawings.js tests/draw/drawings.txt tests/draw/drawings.png
//
// It needs Playwright with its Chromium.
const { chromium } = require('playwright')
const fs = require('fs')

const CELL = 64
const COLUMNS = 10

async function main(list, out) {
  const drawings = fs.readFileSync(list, 'utf8').trim().split('\n')
  const browser = await chromium.launch()
  const page = await browser.newPage({
    viewport: { width: CELL * COLUMNS, height: Math.ceil(drawings.length / COLUMNS) * CELL },
  })
  const pictures = drawings.map((text) => {
    const address = 'data:image/svg+xml;base64,' + Buffer.from(text).toString('base64')
    return `<img src="${address}" style="width:${CELL}px;height:${CELL}px;display:block;float:left">`
  })
  await page.setContent(`<body style="margin:0;background:#fff">${pictures.join('')}`)
  await page.waitForLoadState('load')
  await page.screenshot({ path: out })
  await browser.close()
}

main(process.argv[2], process.argv[3])
