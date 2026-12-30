const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const b=await chromium.launch({proxy:{server:process.env.HTTPS_PROXY}});
const list=fs.readFileSync(process.argv[2]||'go.txt','utf8').trim().split('\n').map(l=>l.split(' '));
let i=0;const run=async()=>{while(i<list.length){const [n,u]=list[i++];const c=await b.newContext({viewport:{width:1200,height:850},locale:'en-US'});const p=await c.newPage();const t=Date.now();let s='',errs=[];
p.on('pageerror',e=>errs.push(String(e).split('\n')[0].slice(0,200)));
try{const r=await p.goto(u,{waitUntil:'load',timeout:20000});s=r.status()}catch(e){s=String(e).split('\n')[0].slice(0,90)}
await p.waitForTimeout(1500);try{await p.screenshot({path:`chr/${n}.png`,timeout:8000})}catch(e){s+=' noshot'}
fs.writeFileSync(`chr/${n}.err`,errs.join('\n'));
console.log(n,s,((Date.now()-t)/1000).toFixed(1),errs.length);await c.close()}};
await Promise.all([run(),run(),run()]);await b.close()})()
