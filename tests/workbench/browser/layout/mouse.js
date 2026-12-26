// mouse.js PAGE STEPS OUT.script: do STEPS in Chromium, write the same with its titles as a script for omg-desktop --script
const { chromium } = require('playwright'), fs = require('fs');
(async () => {
  const [,, page, steps, out] = process.argv;
  const b = await chromium.launch(), p = await b.newPage({ viewport: { width: 1000, height: 600 } });
  await p.goto('file://' + page); const m = p.mouse; let last = await p.title(), sh = 0;
  const s = [`run START http://one.test/page/${page.split('/').pop()}`, `wait ${last}`, `place 0 0 ${last}`];
  for (const line of fs.readFileSync(steps, 'utf8').split('\n')) {
    const [op, ...a] = line.split(' '); const n = a.map(Number);
    if (op == '' ) continue;
    if (op == 'echo' || op[0] == '#') { s.push(line); continue; }
    if (op == 'click') { await m.click(n[0], n[1]); s.push(`click ${n[0]} ${n[1] + 42}`); }
    if (op == 'drag') { await m.move(n[0], n[1]); await m.down(); await m.move(n[2], n[3], { steps: 10 }); await m.up(); s.push(`drag ${n[0]} ${n[1] + 42} ${n[2]} ${n[3] + 42}`); }
    if (op == 'move') { await m.move(n[0], n[1]); s.push(`move ${n[0]} ${n[1] + 42}`); }
    if (op == 'wheel') { for (let q = 0; q < Math.abs(n[0]); q++) { const by = n[0] > 0 ? -80 : 80; if (sh) await m.wheel(by, 0); else await m.wheel(0, by) } s.push(line); await p.waitForTimeout(700); }
    if (op == 'key') { await p.keyboard.press({ down: 'ArrowDown', up: 'ArrowUp', left: 'ArrowLeft', right: 'ArrowRight', pagedown: 'PageDown', pageup: 'PageUp', end: 'End', home: 'Home', space: 'Space' }[a[0]]); s.push(line); await p.waitForTimeout(500); }
    if (op == 'press') { sh = 1; await p.keyboard.down(a[0] == 'ctrl' ? 'Control' : 'Shift'); s.push(line); }
    if (op == 'release') { sh = 0; await p.keyboard.up(a[0] == 'ctrl' ? 'Control' : 'Shift'); s.push(line); }
    await p.waitForTimeout(60);
    const t = await p.title(); if (t != last) { s.push('wait ' + t); last = t; }
    else if (op != 'wheel' && op != 'move' && op != 'press' && op != 'release') s.push('# nothing');
  }
  s.push('quit', ''); fs.writeFileSync(out, s.join('\n')); console.log(s.join('\n')); await b.close();
})();
