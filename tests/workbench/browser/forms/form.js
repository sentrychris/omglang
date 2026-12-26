const {chromium}=require('playwright'),fs=require('fs'),http=require('http'),https=require('https'),net=require('net'),{spawnSync,spawn}=require('child_process');
const port=+process.argv[2],D='/tmp/w/sopdiff/';let heard=[],cur=null;
const W="http://www.one-q7x.com",WS="https://www.one-q7x.com",T="http://two-q7x.org",TS="https://two-q7x.org",S="https://sub.one-q7x.com";
const form=(a,m)=>`<form id=go action="${a}" method=${m||'post'}><input name=q value=v><button>b</button></form><script>addEventListener("load",()=>setTimeout(()=>document.querySelector("button").click(),30))</script>`;
const link=(a)=>`<a id=go href="${a}">x</a><script>addEventListener("load",()=>setTimeout(()=>document.querySelector("a").click(),30))</script>`;
const many=(T)=>`<img src="${T}/i.png"><script src="${T}/s.js"></script><link rel=stylesheet href="${T}/c.css"><script>fetch("${T}/f.txt").then(r=>console.log("f "+r.url),e=>console.log("f "+e.name))</script><noscript><img src="${W}/noscript.png"></noscript>`;
const C=[];
for(const at of [W,WS]){
 for(const p of ["form-action 'none'","form-action 'self'","form-action "+TS,"form-action","default-src 'none'; script-src 'unsafe-inline'","form-action https:"]) for(const a of [at+"/end",TS+"/end",at+"/to?"+TS+"/end",at+"/to?"+at+"/end"]) C.push([at,p,form(a)]);
 for(const p of ["upgrade-insecure-requests"]) for(const b of [form(T+"/end"),form(W+"/end","get"),form(T+"/to?"+T+"/end"),link(T+"/end"),link(W+"/end"),link(at+"/to?"+W+"/end"),many(T),many(W),many(TS+"/to?"+T)]) C.push([at,p,b]);
 for(const p of ["upgrade-insecure-requests; form-action "+TS,"upgrade-insecure-requests; form-action 'self'","upgrade-insecure-requests; form-action https:","form-action https:; upgrade-insecure-requests"]) for(const b of [form(T+"/end"),form(W+"/end"),form(at+"/to?"+T+"/end")]) C.push([at,p,b]);
 for(const p of ["sandbox","sandbox allow-scripts","sandbox allow-scripts allow-same-origin","sandbox allow-scripts allow-same-origin allow-forms","SANDBOX ALLOW-SCRIPTS allow-same-origin"]) for(const b of [many(W),many(at),form(at+"/end")]) C.push([at,p,b]);
 for(const p of ["default-src 'self' 'unsafe-inline'","default-src http://www.one-q7x.com 'unsafe-inline'","default-src http: 'unsafe-inline'","default-src https: 'unsafe-inline'","default-src * 'unsafe-inline'","default-src http://www.one-q7x.com:80 'unsafe-inline'","default-src https://www.one-q7x.com:443 'unsafe-inline'","default-src www.one-q7x.com 'unsafe-inline'","default-src www.one-q7x.com:80 'unsafe-inline'","default-src www.one-q7x.com:443 'unsafe-inline'"]) for(const b of [many(W),many(WS)]) C.push([at,p,b]);
}
function serve(sch){return (q,s)=>{const u=sch+"://"+q.headers.host+q.url.replace(/^http:\/\/[^\/]*/,'');const p=new URL(u);let h={'Cache-Control':'no-store','Access-Control-Allow-Origin':'*'};
 if(p.pathname=='/favicon.ico'){s.writeHead(404);return s.end()}
 if(p.pathname=='/page'){const c=C[cur];h['Content-Type']='text/html';h['Content-Security-Policy']=c[1];s.writeHead(200,h);return s.end('<!DOCTYPE html><title>p</title>'+c[2])}
 heard.push(q.method+' '+u);
 if(p.pathname.startsWith('/to')){h.Location=p.search.slice(1)+p.pathname.slice(3);s.writeHead(q.method=='POST'?307:302,h);return s.end()}
 h['Content-Type']=/js$/.test(p.pathname)?'text/javascript':/css$/.test(p.pathname)?'text/css':/png$/.test(p.pathname)?'image/png':/end$/.test(p.pathname)?'text/html':'text/plain';
 s.writeHead(200,h);s.end(/js$/.test(p.pathname)?'console.log("s ran")':/end$/.test(p.pathname)?'the end':'')}}
(async()=>{
 const h1=http.createServer(serve('http')).listen(port);const h2=https.createServer({key:fs.readFileSync(D+'k.pem'),cert:fs.readFileSync(D+'c.pem')},serve('https')).listen(port+1);
 h1.on('connect',(q,s)=>{const c=net.connect(port+1,()=>{s.write('HTTP/1.1 200 ok\r\n\r\n');c.pipe(s);s.pipe(c)});c.on('error',()=>{});s.on('error',()=>{})});
 const b=await chromium.launch({args:['--no-proxy-server','--ignore-certificate-errors','--disable-features=HttpsUpgrades,HttpsFirstBalancedModeAutoEnable,LocalNetworkAccessChecks',`--host-resolver-rules=MAP *:80 127.0.0.1:${port},MAP *:443 127.0.0.1:${port+1}`]});
 let bad=0;
 for(cur=0;cur<C.length;cur++){if(cur%2!=+process.argv[3])continue;const c=C[cur];
  heard=[];const x=await b.newContext({ignoreHTTPSErrors:true});const p=await x.newPage();let log=[];p.on('console',m=>{if(m.type()=='log')log.push(m.text())});
  await p.goto(c[0]+'/page').catch(e=>{});await new Promise(d=>setTimeout(d,180));const A=[heard.sort(),log.sort()];await x.close();
  heard=[];const o=await new Promise(d=>{const k=spawn('/tmp/w/sopdiff/browser',['--console','--dump','--wait','250','--ca-file',D+'ca.pem','--proxy','127.0.0.1:'+port,c[0]+'/page']);let t='';k.stdout.on('data',z=>t+=z);k.stderr.on('data',z=>t+=z);k.on('close',()=>d(t))});
  const B=[heard.sort(),o.split('\n').filter(l=>/^(f|s) /.test(l)).sort()];
  if(JSON.stringify(A)!=JSON.stringify(B)){bad++;console.log(cur,c[0],'|',c[1],'|',c[2].slice(0,90),'\n  C',JSON.stringify(A),'\n  O',JSON.stringify(B))}
 }
 console.log(C.length,'cases, half of them,',bad,'differ');process.exit(0)})()
