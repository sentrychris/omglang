const {chromium}=require('playwright');const http=require('http');
const log=[];
const s=http.createServer((q,r)=>{log.push(q.method+' '+q.url+' host='+q.headers.host+' auth='+(q.headers.authorization||'-')+' ref='+(q.headers.referer||'-'));
 if(q.url.startsWith('/need')&&!q.headers.authorization){r.writeHead(401,{'www-authenticate':'Basic realm="x"','content-type':'text/html'});return r.end('no');}
 if(q.url.startsWith('/go')){r.writeHead(302,{location:'http://u2:p2@127.0.0.1:8991/after'});return r.end();}
 r.writeHead(200,{'content-type':q.url.includes('.js')?'text/javascript':'text/html'});r.end(q.url.includes('.js')?'window.gotjs=1':'<title>t</title><a id=a href="rel.html">x</a>');});
s.listen(8991);
(async()=>{const b=await chromium.launch();const p=await b.newPage();p.on('console',m=>console.log('  console:',m.text().slice(0,200)));
const st=async n=>console.log(n, JSON.stringify(await p.evaluate(()=>({href:location.href,url:document.URL,base:document.baseURI,origin:location.origin,a:document.querySelector('a')?.href,ref:document.referrer}))), log.splice(0).join(' | '));
await p.goto('http://u:p@127.0.0.1:8991/one');await st('plain');
await p.goto('http://u:p@127.0.0.1:8991/need');await st('need');
await p.evaluate(()=>{const a=document.createElement('a');a.href='http://q:r@127.0.0.1:8991/two';document.body.append(a);a.click()});await p.waitForTimeout(400);await st('link');
await p.goto('http://127.0.0.1:8991/go');await st('redirect');
console.log(await p.evaluate(async()=>{const o=[];
 for (const f of ['http://u:p@127.0.0.1:8991/f']) { try{await fetch(f);o.push('ok')}catch(e){o.push(e.name+e.message)}}
 const x=new XMLHttpRequest;x.open('GET','http://u:p@127.0.0.1:8991/x');await new Promise(r=>{x.onloadend=r;x.send()});o.push('xhr '+x.status+' '+x.responseURL);
 await new Promise(r=>{const s=document.createElement('script');s.src='http://u:p@127.0.0.1:8991/s.js';s.onload=()=>{o.push('script load');r()};s.onerror=()=>{o.push('script error');r()};document.head.append(s)});
 await new Promise(r=>{const s=document.createElement('script');s.src='s2.js';s.onload=()=>{o.push('script load '+s.src);r()};s.onerror=()=>{o.push('script error');r()};document.head.append(s)});
 try{history.pushState(1,'','http://u:p@127.0.0.1:8991/ps');o.push('push '+location.href)}catch(e){o.push(e.name)}
 const u=new URL('http://u:p@h/x');o.push(u.origin);
 location.href='http://z:z@127.0.0.1:8991/three';
 return o.join('\n')}));await p.waitForTimeout(400);await st('loc');
await b.close();s.close()})()
