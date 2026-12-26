// wheel.js SEED COUNT: pages with boxes that scroll in boxes, and a user with a wheel and keys; writes page, script for the desk
const { chromium } = require('playwright'), fs = require('fs');
let s = +process.argv[2]; const N = +process.argv[3], dir = '/tmp/w/geo/wh/';
const rnd = n => { s = (s * 1103515245 + 12345) % 2147483648; return Math.floor(s / 65536) % n }, pick = l => l[rnd(l.length)];
let id = 0;
const box = d => { const n = 'b' + ++id, st = [`width:${pick([120, 200, 300])}px`, `height:${pick([80, 120, 200])}px`, `margin:${rnd(20)}px`];
  st.push('overflow:' + pick(['auto', 'auto', 'auto', 'scroll', 'hidden', 'hidden auto', 'auto hidden', 'clip', 'visible']));
  if (!rnd(3)) st.push('overscroll-behavior:' + pick(['contain', 'none'])); if (!rnd(5)) st.push('border:3px solid'); if (!rnd(5)) st.push('padding:10px');
  if (!rnd(6)) st.push('position:relative'); if (!rnd(12)) st.push('position:fixed;left:400px;top:20px'); if (!rnd(12)) st.push('position:absolute;left:350px');
  let k = ''; for (let i = 0; i < 2 + rnd(2); i++) k += d && rnd(3) ? box(d - 1) : `<div style="width:${pick([50, 100, 400, 700])}px;height:${pick([30, 60, 150, 400])}px;background:#${rnd(8) + 1}cc">${rnd(5) ? '' : '<a href=#>link</a> <input size=5>'}</div>`;
  return `<div id=${n} style="${st.join(';')}">${k}</div>` };
const T = `let n=0;const boxes=[...document.querySelectorAll('[id]')];function say(){return Math.round(scrollX)+','+Math.round(scrollY)+boxes.filter(b=>b.scrollTop||b.scrollLeft).map(b=>' '+b.id+':'+Math.round(b.scrollLeft)+','+Math.round(b.scrollTop)).join('')}
let was=say();setInterval(()=>{const t=say();document.title=t},20);document.title=say()`;
(async () => { const b = await chromium.launch(), seed = s;
const one = async i => { const p = await b.newPage({ viewport: { width: 700, height: 500 } }); s = seed * 1000 + i; for (let q = 0; q < 5; q++) rnd(2); id = 0; const html = `<!DOCTYPE html><meta charset=utf-8><body style="margin:8px;${pick(['', '', '', 'overflow:hidden', 'overflow-x:hidden'])}">${box(2)}${box(2)}${rnd(2) ? box(1) : ''}<div style="height:${pick([10, 900])}px;width:${pick([10, 1200])}px"></div><script>${T}</script>`;
  const f = `${dir}${i}.html`; fs.writeFileSync(f, html); const r = []; for (let q = 0; q < 200; q++) r.push(rnd(32768)); let ri = 0; const rnd1 = n => r[ri++] % n, pick1 = l => l[rnd1(l.length)]; await p.goto('file://' + f); await p.waitForTimeout(60);
  let last = await p.title(); const sc = [`run /tmp/w/svg/browser-nobar --size 712x${500 + 42} ${f}`, `wait ${last}`, `place 0 0 ${last}`]; let x = 0, y = 0;
  for (let k = 0; k < 14; k++) { const what = rnd1(10); let keep = false;
    if (what < 5) { if (what || !k) { x = 10 + rnd1(560); y = 10 + rnd1(480); await p.mouse.move(x, y); sc.push(`move ${x} ${y + 42}`) } const t = pick1([1, -1, -1, -1, -2, -4]), n = rnd1(3) ? 1 : 2; const sh = !rnd1(4);
      if (sh) { await p.keyboard.down('Shift'); sc.push('press shift') }
      for (let q = 0; q < n; q++) { if (sh) await p.mouse.wheel(-t * 80, 0); else await p.mouse.wheel(0, -t * 80); await p.waitForTimeout(170); sc.push('wheel ' + t, 'sleep 540') }
      if (sh) { await p.keyboard.up('Shift'); sc.push('release shift') } await p.waitForTimeout(100); sc.push('sleep 20') }
    else if (what < 7) { x = 10 + rnd1(560); y = 10 + rnd1(480); await p.mouse.click(x, y); sc.push(`click ${x} ${y + 42}`); await p.waitForTimeout(150); sc.push('sleep 80') }
    else { const key = pick1(['down', 'down', 'up', 'pagedown', 'pageup', 'end', 'home', 'right', 'left', 'space']); await p.keyboard.press({ down: 'ArrowDown', up: 'ArrowUp', left: 'ArrowLeft', right: 'ArrowRight', pagedown: 'PageDown', pageup: 'PageUp', end: 'End', home: 'Home', space: 'Space' }[key]); sc.push('key ' + key); await p.waitForTimeout(350); sc.push('sleep 80') }
    const t = await p.title(); sc.push('echo ' + (k + 1) + ' ' + t, 'windows'); last = t }
  sc.push('quit', ''); fs.writeFileSync(`${dir}${i}.script`, sc.join('\n')); await p.close() };
await Promise.all([...Array(N).keys()].map(one));
await b.close() })();
