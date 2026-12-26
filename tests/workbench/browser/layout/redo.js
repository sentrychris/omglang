// redo.js SCRIPT WAIT: the steps of a script in Chromium again, one page alone, with WAIT ms after each step
const { chromium } = require('playwright'), fs = require('fs');
(async () => { const b = await chromium.launch(), p = await b.newPage({ viewport: { width: 700, height: 500 } }); const l = fs.readFileSync(process.argv[2], 'utf8').split('\n'), W = +process.argv[3];
await p.goto('file://' + l[0].split(' ').pop()); await p.waitForTimeout(200); let sh = 0, out = [];
for (const q of l) { const [op, a, c] = q.split(' '); 
 if (op == 'move') await p.mouse.move(+a, c - 42); if (op == 'click') await p.mouse.click(+a, c - 42); if (op == 'press') { await p.keyboard.down('Shift'); sh = 1 } if (op == 'release') { await p.keyboard.up('Shift'); sh = 0 }
 if (op == 'wheel') { if (sh) await p.mouse.wheel(-a * 80, 0); else await p.mouse.wheel(0, -a * 80) }
 if (op == 'key') await p.keyboard.press({ down: 'ArrowDown', up: 'ArrowUp', left: 'ArrowLeft', right: 'ArrowRight', pagedown: 'PageDown', pageup: 'PageUp', end: 'End', home: 'Home', space: 'Space' }[a]);
 if (op == 'wheel' || op == 'key' || op == 'click') await p.waitForTimeout(W);
 if (op == 'echo') { const t = await p.title(), was = q.split(' ').slice(2).join(' '); out.push(t == was ? '.' : `${a}: was ${was}, now ${t}`) } }
console.log(out.join(' ')); await b.close() })();
