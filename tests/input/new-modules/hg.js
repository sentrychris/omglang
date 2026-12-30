const {chromium} = require('playwright'); const fs=require('fs');
const [,, seed, count, base] = process.argv;
let s=+seed; const rnd=n=>{ s=(s+0x6D2B79F5)|0; let t=Math.imul(s^(s>>>15),1|s); t=(t+Math.imul(t^(t>>>7),61|t))^t; return ((t^(t>>>14))>>>0)%n };
const pick=a=>a[rnd(a.length)];
const names=['a','b','i','p','div','span','table','tr','td','th','tbody','thead','caption','colgroup','col','select','option','optgroup','ul','li','ol','dl','dt','dd','h1','h2','form','input','button','textarea','title','style','script','noscript','svg','math','mi','mo','mtext','annotation-xml','foreignObject','desc','template','frameset','frame','body','html','head','br','hr','img','nobr','font','center','pre','listing','plaintext','xmp','iframe','noembed','noframes','marquee','object','applet','ruby','rt','rp','rb','rtc','address','fieldset','details','summary','dialog','main','menu','image','isindex','keygen','base','link','meta','x-y','path','circle','lineargradient','malignmark','mglyph','area','wbr','embed','param','source','track','hgroup','search','a','p','table','svg','math'];
const attrs=[' class=x',' id="a&amp;b"',' href=\'x"y\'',' onclick=x()',' type=hidden',' encoding="text/html"',' definitionurl=x',' viewbox=1',' xlink:href=y',' xml:lang=z',' a a=2 a=3',' =x',' "',' /',' color=red',' x=&copy;y',' x=&copy=1',' x="&notit;"','\n','\0y',' É=É',' style="a:b"', ' selected', ' multiple', ' size=2'];
const texts=['x',' ','\n','a b','&amp;','&lt','&copy;','&notin;','&noti','&#0;','&#x80;','&#xD800;','&#1114112;','&;','&#;','&#x;','<','<!','<?x?>','<!-- c -->','<!---->','<!-->','<!--->','<!-- a --!> b','<!--<!--','-->','</>','</ x>','<![CDATA[x]]>',']]>','é','\0','\r\n','\r','<!doctype html>','<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01//EN">','<!doctype x system "y">','<!doctype','"',"'",'=','>','<a','<b x="','\f','\u2028','&nbsp;','&amp','&ampx','&CounterClockwiseContourIntegral;'];
function gen(){ let o='',k=1+rnd(14); for(let i=0;i<k;i++){ const r=rnd(10); if(r<5){ o+='<'+pick(names); let m=rnd(3); if(rnd(3)==0) while(m--) o+=pick(attrs); o+=rnd(12)==0?'/>':'>' } else if(r<7) o+='</'+pick(names)+'>'; else o+=pick(texts)} return o }
(async()=>{
 const b=await chromium.launch(); const p=await b.newPage(); await p.setContent('<p>');
 const cases=[]; for(let i=0;i<+count;i++) cases.push(gen().replace(/&#0;/g,'').replace(/^[\0\s]+/,''));
 const out=[]; 
 for(let i=0;i<cases.length;i+=2000){ out.push(...await p.evaluate(cs=>cs.map(c=>{ const d=new DOMParser().parseFromString(c,'text/html'); const dt=d.doctype; 
   const f=document.implementation.createHTMLDocument('').createElement('div'); f.innerHTML=c;
   let pre=''; for(const n of d.childNodes) pre+= n.nodeType==8? '<!--'+n.data+'-->' : n.nodeType==10? '<!DOCTYPE '+n.name+'>' : n.outerHTML;
   return [pre,f.innerHTML] }), cases.slice(i,i+2000))) }
 fs.writeFileSync(base+'.in', cases.map(c=>JSON.stringify(c)).join('\n')+'\n'); fs.writeFileSync(base+'.want', out.map(c=>JSON.stringify(c)).join('\n')+'\n');
 console.log(b.version()); await b.close();
})();
