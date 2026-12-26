// same.js BASE OMG: does every example of the tour print in the page what omg prints on this machine?
const { chromium } = require('playwright');
const { spawnSync } = require('child_process');
const fs = require('fs'),
  os = require('os'),
  path = require('path');
(async () => {
  const [, , base, command] = process.argv;
  const omg = path.resolve(command);
  const b = await chromium.launch({
    proxy:
      process.env.HTTPS_PROXY && /^https/.test(base)
        ? { server: process.env.HTTPS_PROXY }
        : undefined,
  });
  const norm = (s) =>
    s
      .replace(/File "[^"]*"/g, 'File "x"')
      .replace(/^\s*Output · [\d.,]+\s*m?s/, '')
      .replace(/\s+/g, ' ')
      .trim();
  const native = (src, extra) => {
    const d = fs.mkdtempSync(path.join(os.tmpdir(), 'sn-'));
    for (const [n, t] of Object.entries(extra)) fs.writeFileSync(path.join(d, n), t);
    fs.writeFileSync(path.join(d, 'main.omg'), src);
    const r = spawnSync(omg, ['main.omg'], { cwd: d, encoding: 'utf8', timeout: 15000 });
    fs.rmSync(d, { recursive: true });
    return norm((r.stdout || '') + (r.stderr || ''));
  };
  const p = await b.newPage();
  p.on('pageerror', (e) => console.log('ERR', e.message));
  await p.goto(base + 'learn/');
  await p.waitForTimeout(1500);
  const rs = await p.evaluate(async () => {
    const r = [];
    for (const s of document.querySelectorAll('.snippet')) {
      const src = s.querySelector('textarea').value;
      const go = [...s.querySelectorAll('button')].find((x) => /run/i.test(x.textContent));
      go.click();
      const o = s.querySelector('.snippet-out');
      for (let i = 0; i < 150; i++) {
        await new Promise((q) => setTimeout(q, 60));
        if (
          !o.hidden &&
          /\d\s*m?s/.test(o.firstElementChild?.textContent || '') &&
          !/Stop/.test(go.textContent)
        )
          break;
      }
      r.push([s.closest('section')?.id, src, o.textContent]);
    }
    return r;
  });
  const files = {};
  try {
    const h = await p.evaluate(() => window.OMG_FILES || window.Omg?.files || null);
    if (h) Object.assign(files, h);
  } catch {}
  let same = 0;
  const diff = [];
  rs.forEach(([id, src, out], i) => {
    const n = native(src, files),
      w = norm(out);
    if (n === w) same++;
    else
      diff.push(`  ${i} #${id}\n     page:   ${w.slice(0, 260)}\n     native: ${n.slice(0, 260)}`);
  });
  console.log(`${rs.length} examples of the tour, ${same} print the same as ${omg}`);
  diff.forEach((x) => console.log(x));
  await b.close();
})();
