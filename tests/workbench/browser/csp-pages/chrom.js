const {chromium}=require('playwright'),http=require('http');
const port=+process.argv[2],n=+process.argv[3];
const heard=()=>new Promise(d=>http.get({port,path:'/heard'},r=>{let s='';r.on('data',x=>s+=x);r.on('end',()=>d(JSON.parse(s)))}));
(async()=>{const b=await chromium.launch({proxy:{server:'127.0.0.1:'+port},args:['--disable-features=HttpsUpgrades,HttpsFirstBalancedModeAutoEnable,LocalNetworkAccessChecks,PreloadScanner']});
for(let i=0;i<n;i++){const c=await b.newContext();const p=await c.newPage();let got=null,done;const w=new Promise(d=>done=d);
 p.on('console',m=>{const t=m.text();if(t.startsWith('GOT '))got=JSON.parse(t.slice(4));if(t=='DONE')done()});
 await p.goto('http://www.one.test/page/'+i,{waitUntil:'load'}).catch(e=>{});
 await Promise.race([w,new Promise(d=>setTimeout(d,await_ms(p)))]);
 console.log(JSON.stringify([got,await heard()]));await c.close()}
await b.close();process.exit(0)})();
function await_ms(){return 900}
