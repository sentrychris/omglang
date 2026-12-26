// What Chromium knows about every character: which of them each \p{...} of a
// regular expression means, their capital and small letters and their normal forms.
//
//     node tests/browser/letters.js FILE          writes letters.txt anew
//
// FILE names a property in each line that begins with "\p{"; a line is
//     \p{NAME} HOW-MANY CHECKSUM
// and those after them are blocks of characters, FIRST: and a checksum for each
// form of the whole block. Needs Playwright with its Chromium.
const { chromium } = require('playwright')
const fs = require('fs')

const ask = names => {
    const all = []
    for (let c = 0; c < 0x110000; c++) {
        if (c === 0xd800) c = 0xe000
        all.push(String.fromCodePoint(c))
    }
    const text = all.join('')
    const out = []
    for (const name of names) {
        let n = 0, sum = 0
        for (const m of text.matchAll(new RegExp(name + '+', 'gu'))) {
            const many = [...m[0]].length
            n += many
            sum = (sum * 31 + m[0].codePointAt(0) * 7 + many) % 1000000007
        }
        out.push(`${name} ${n} ${sum}`)
    }
    const sum = s => { let x = 0; for (const c of s) x = (x * 31 + c.codePointAt(0)) % 1000000007; return x }
    const forms = {
        up: s => s.toUpperCase(), low: s => s.toLowerCase(),
        'up-each': (s, l) => l.map(c => c.toUpperCase()).join('|'), 'low-each': (s, l) => l.map(c => c.toLowerCase()).join('|'),
        nfc: s => s.normalize(), nfd: s => s.normalize('NFD'), nfkc: s => s.normalize('NFKC'), nfkd: s => s.normalize('NFKD')
    }
    for (let i = 0; i < 0x32800; i += 2048) {
        const block = all.slice(i, i + 2048), s = block.join('')
        out.push(block[0].codePointAt(0).toString(16) + ': ' + Object.keys(forms).map(k => k + ' ' + sum(forms[k](s, block))).join(' '))
    }
    return out
}

;(async () => {
    const file = process.argv[2]
    const names = fs.readFileSync(file, 'utf8').split('\n').filter(l => l.startsWith('\\p{')).map(l => l.split(' ')[0])
    const browser = await chromium.launch()
    const page = await browser.newPage()
    const parts = []
    for (let i = 0; i < names.length; i += 200) parts.push(...(await page.evaluate(ask, names.slice(i, i + 200))).filter(l => l[0] === '\\' || i === 0))
    fs.writeFileSync(file, [...parts.filter(l => l[0] === '\\'), ...parts.filter(l => l[0] !== '\\')].join('\n') + '\n')
    await browser.close()
})()
