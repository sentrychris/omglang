// con.js FILE: console of a page from a file, in Chromium
const {chromium}=require('playwright');
(async()=>{ const b=await chromium.launch(); const p=await b.newPage(); const out=[]; let n=0;
 p.on('console',m=>out.push(m.text())); p.on('pageerror',e=>out.push('Uncaught '+e));
 await p.goto('file://'+process.argv[2]); await p.waitForTimeout(+(process.argv[3]||500)); await b.close(); require('fs').writeSync(1,out.join('\n')+'\n'); process.exit(0); })()
