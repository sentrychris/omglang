// cut.js SCRIPT STEP: drop earlier steps as long as Chromium still answers STEP differently from a fresh page; prints what is left
const { chromium } = require('playwright'), fs = require('fs');
(async () => { const b = await chromium.launch(); const l = fs.readFileSync(process.argv[2], 'utf8').split('\n'), K = +process.argv[3];
let steps = [[]]; for (const q of l.slice(3)) { if (q.startsWith('echo')) steps.push([]); else if (/^(move|click|press|release|wheel|key)/.test(q)) steps.at(-1).push(q) } steps = steps.slice(0, K);
let flat = steps.flat(); // keep the last step whole
const lastN = steps.at(-1).length;
const run = async list => { const p = await b.newPage({ viewport: { width: 700, height: 500 } }); await p.goto('file://' + l[0].split(' ').pop()); let sh = 0, before = '';
 for (let i = 0; i < list.length; i++) { if (i == list.length - lastN) { await p.waitForTimeout(150); before = await p.title() } const [op, a, c] = list[i].split(' ');
 if (op == 'move') await p.mouse.move(+a, c - 42); if (op == 'click') await p.mouse.click(+a, c - 42); if (op == 'press') { await p.keyboard.down('Shift'); sh = 1 } if (op == 'release') { await p.keyboard.up('Shift'); sh = 0 }
 if (op == 'wheel') { if (sh) await p.mouse.wheel(-a * 80, 0); else await p.mouse.wheel(0, -a * 80) }
 if (op == 'key') await p.keyboard.press({ down: 'ArrowDown', up: 'ArrowUp', left: 'ArrowLeft', right: 'ArrowRight', pagedown: 'PageDown', pageup: 'PageUp', end: 'End', home: 'Home', space: 'Space' }[a]);
 await p.waitForTimeout(op == 'wheel' || op == 'key' ? 250 : 40) } await p.waitForTimeout(150); const t = await p.title(); await p.close(); return t == before };
let list = flat; if (!await run(list)) { console.log('not seen'); await b.close(); return }
for (let i = 0; i < list.length - lastN;) { const w = list.filter((_, j) => j != i); if (await run(w)) list = w; else i++ }
console.log(process.argv[2].split('/').pop(), list.join('; ')); await b.close() })();
