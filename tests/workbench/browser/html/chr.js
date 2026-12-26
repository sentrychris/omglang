// chr.js IN OUT: the tree Chromium makes of each, as html5lib writes it
const {chromium}=require('playwright'); const fs=require('fs');
(async()=>{const list=JSON.parse(fs.readFileSync(process.argv[2]));
const b=await chromium.launch(); const c=await b.newContext(); const p=await c.newPage(); await p.goto('about:blank');
const out=await p.evaluate(list=>{
 const esc=s=>s;
 function dump(n,d,o){const ind='| '+'  '.repeat(d);
  if(n.nodeType==3)o.push(ind+'"'+n.data+'"');
  else if(n.nodeType==8)o.push(ind+'<!-- '+n.data+' -->');
  else if(n.nodeType==7)o.push(ind+'<?'+n.target+' '+n.data+'>');
  else if(n.nodeType==10)o.push(ind+'<!DOCTYPE '+n.name+(n.publicId||n.systemId?' "'+n.publicId+'" "'+n.systemId+'"':'')+'>');
  else if(n.nodeType==1){const ns=n.namespaceURI=='http://www.w3.org/2000/svg'?'svg ':n.namespaceURI=='http://www.w3.org/1998/Math/MathML'?'math ':'';
   o.push(ind+'<'+ns+n.localName+'>');
   [...n.attributes].map(a=>[(a.namespaceURI?(a.prefix||'')+(a.prefix?' ':''):'')+a.localName,a.value]).map(([k,v])=>k+'="'+v+'"').sort((a,b)=>a<b?-1:1).forEach(x=>o.push(ind+'  '+x));
   if(n.content&&n.localName=='template'&&!ns){o.push(ind+'  content');for(const k of n.content.childNodes)dump(k,d+2,o);}
   for(const k of n.childNodes)dump(k,d+1,o);}
  return o}
 return list.map(t=>{const o=[];
  if(t.f){let [a,b]=t.f.split(' '); let el=b?document.createElementNS(a=='svg'?'http://www.w3.org/2000/svg':'http://www.w3.org/1998/Math/MathML',b):document.createElement(a);
    el.innerHTML=t.d; for(const k of (el.content&&!b&&a=='template'?el.content:el).childNodes)dump(k,0,o);}
  else{const d=t.s==1?(()=>{const w=document.implementation.createHTMLDocument('');return new DOMParser().parseFromString(t.d,'text/html')})():new DOMParser().parseFromString(t.d,'text/html');
    for(const k of d.childNodes)dump(k,0,o);}
  return o.join('\n')})},list);
fs.writeFileSync(process.argv[3],JSON.stringify(out)); await b.close()})();
