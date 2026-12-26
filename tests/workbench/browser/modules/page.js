// page.js ADDRESS PORT: the console of a page in Chromium, all sites on PORT
const {chromium}=require('playwright');
(async()=>{ const b=await chromium.launch({args:['--no-proxy-server','--disable-features=HttpsUpgrades,HttpsFirstBalancedModeAutoEnable,LocalNetworkAccessChecks',`--host-resolver-rules=MAP *:80 127.0.0.1:${process.argv[3]}, MAP * ~NOTFOUND`]});
 const p=await b.newPage(); const end=new Promise(d=>{ p.on('console',m=>{ const t=m.text(); if(m.type()=='error'||m.type()=='warning') return; console.log(t); if(t=='end') d() }); setTimeout(d,20000) });
 await p.goto(process.argv[2]); await end; await b.close(); process.exit(0); })()
