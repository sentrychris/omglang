const {chromium}=require('playwright'),fs=require('fs');(async()=>{const b=await chromium.launch();const [,,U,n]=process.argv;let next=0;
const one=async()=>{for(;;){const i=next++;if(i>=+n)return;const p=await b.newPage();const out=[];p.on('console',m=>{const t=m.text();if(!/^Failed to load|^Access to /.test(t))out.push(t)});p.on('pageerror',m=>out.push('Uncaught '+m.message));
await p.goto(U+'/g'+i+'.html');await p.waitForTimeout(1100);fs.writeFileSync('out/'+i+'.a',out.map(x=>x+'\n').join(''));await p.close()}};
await Promise.all([one(),one(),one(),one(),one(),one()]);await b.close()})()
