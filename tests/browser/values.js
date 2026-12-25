// The answers in values.txt, worked out by Chromium:
//
//     node tests/browser/values.js
//
// It needs Playwright with its Chromium. Lines may be written without an
// answer ("width; calc(1em + 2px)").
const { chromium } = require('playwright')
const fs = require('fs')
const path = require('path')

const FILE = path.join(__dirname, 'values.txt')
const PAGE = `<!DOCTYPE html><style>
#p { width: 500px; font-size: 20px; color: #336699; line-height: 1.5 }
#x { position: relative }
</style><div id=p><div id=x></div></div>`

const answers = lines => {
  const x = document.getElementById('x')
  const canvas = document.createElement('canvas')
  canvas.width = canvas.height = 1
  const g = canvas.getContext('2d', { willReadFrequently: true })
  return lines.map(line => {
    if (!line || line[0] == '#') return line
    const [name, value] = line.split('; ')
    x.removeAttribute('style')
    x.style.setProperty(name, value)
    if (!x.style.length) return `${name}; ${value}; no value`
    let answer = getComputedStyle(x).getPropertyValue(name)
    if (name.endsWith('color')) {
      g.clearRect(0, 0, 1, 1)
      g.fillStyle = answer
      g.fillRect(0, 0, 1, 1)
      answer = [...g.getImageData(0, 0, 1, 1).data].join(' ')
    }
    return `${name}; ${value}; ${answer}`
  })
}

const main = async () => {
  const browser = await chromium.launch()
  const page = await browser.newPage({ viewport: { width: 1024, height: 768 } })
  await page.setContent(PAGE)
  const lines = fs.readFileSync(FILE, 'utf8').split('\n')
  fs.writeFileSync(FILE, (await page.evaluate(answers, lines)).join('\n'))
  await browser.close()
}

main()
