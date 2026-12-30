const {chromium} = require('playwright'); const fs=require('fs');
(async()=>{ const b=await chromium.launch(); const p=await b.newPage(); await p.setContent('<p>');
 const L=fs.readFileSync(process.argv[2],'utf8').trim().split('\n').map(x=>JSON.parse(x)); let bad=0, n=0, notstable=0, mut=0;
 for(let i=0;i<L.length;i+=2000){ const r=await p.evaluate(cs=>cs.map(c=>{ const o=[]; for(const h of c.slice(1)){ const f=document.implementation.createHTMLDocument('').createElement('div'); f.innerHTML=h; const again=f.innerHTML;
    let names=new Set(); for(const e of f.querySelectorAll('*')){ names.add(e.namespaceURI.slice(-5)+' '+e.localName); for(const a of e.attributes) names.add('@'+a.name+(/script/i.test(a.value)&&/^(href|src|cite)$/.test(a.name)?'!':'')) }
    f.innerHTML=again; o.push([again.replaceAll('&nbsp;','\u00a0')===h.replaceAll('&nbsp;','\u00a0'),[...names], f.innerHTML===again]) } return o }), L.slice(i,i+2000));
  r.forEach((o,k)=>{ n++; if(!L[i+k][0]){ notstable++; if(notstable<4) console.log('not stable',JSON.stringify(L[i+k])) } o.forEach((q,m)=>{ for(const x of q[1]) all.set(x,(all.get(x)||0)+1); if(!q[0]){ mut++; if(mut<6) console.log('mutated',m,JSON.stringify(L[i+k][m+1])) } if(!q[2]) bad++ }) }) }
 console.log(n,'not stable',notstable,'mutated',mut,'second',bad); console.log([...all.keys()].sort().join(', ')); await b.close() })(); const all=new Map();
