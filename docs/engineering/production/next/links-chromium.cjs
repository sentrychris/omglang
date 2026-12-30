const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage();await p.goto('http://127.0.0.1:8500/p0.html');
const r=await p.evaluate(async()=>{const start='http://127.0.0.1:8500/';const seen=new Map([[start,0]]),from=new Map();const w=[start];let count=0,pages=0;
for(let i=0;i<w.length;i++){const a=await fetch(w[i]);seen.set(w[i],a.status);if(a.status!=200||!(a.headers.get('content-type')||'').startsWith('text/html')){await a.arrayBuffer();continue}
pages++;const d=new DOMParser().parseFromString(await a.text(),'text/html');for(const l of d.querySelectorAll('a[href]')){count++;let u;try{u=new URL(l.getAttribute('href'),a.url)}catch(e){continue}u.hash='';u=u.href;if(!u.startsWith(start)||seen.has(u))continue;seen.set(u,0);from.set(u,w[i]);w.push(u)}}
const out=[];let wrong=0;for(const[u,s]of seen)if(s!=200){wrong++;out.push(`${s}  ${u}  from ${from.get(u)||'-'}`)}out.push(`${seen.size} addresses, ${pages} pages, ${count} links, ${wrong} lead nowhere`);return out});
console.log(r.join('\n'));await b.close()})()
