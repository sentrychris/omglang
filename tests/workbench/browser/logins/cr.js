const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch(); 
  for (const seed of process.argv.slice(3)) {
    const c = await b.newContext(); const page = await c.newPage();
    await page.goto(`http://127.0.0.1:8790/?page=${seed}.0${process.argv[2]}`).catch(e => console.log(e.message));
    for (let i = 0; i < 100 && await page.title().catch(() => '') !== 'end'; i++) await page.waitForTimeout(50);
    require('fs').writeFileSync(`/tmp/w/lg/o/${seed}.c`, await get(8790) + '\n==\n' + await get(8791));
    await c.close();
  }
  await b.close();
})();
const get = p => new Promise(r => require('http').get(`http://127.0.0.1:${p}/log`, a => { let t = ''; a.on('data', d => t += d); a.on('end', () => r(t)); }));
