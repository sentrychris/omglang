// gen.js SEED: a page with shadow trees made up at random, that changes and says how all of it looks
let a=(+process.argv[2]*7919+13)>>>0;
const rnd=()=>{a=(a+0x6D2B79F5)>>>0;let t=a;t=Math.imul(t^t>>>15,t|1);t^=t+Math.imul(t^t>>>7,t|61);return((t^t>>>14)>>>0)/4294967296};
const R=n=>Math.floor(rnd()*n),pick=l=>l[R(l.length)],P=p=>rnd()<p;
const TAGS=['div','p','b','i','section','span','x-a','ul','slot','u','a','button'];
const HOSTS=['div','p','section','span','x-a','x-b','article'];
const CL=['a','b','c','d'],SL=['','','s','t','u'],PT=['p','q','r'];
let col=0;const color=()=>`rgb(${++col%256},${R(256)},${R(256)})`;
const decl=()=>{let o=[];const n=1+R(3);for(let i=0;i<n;i++)o.push(pick([
 ()=>'color:'+color(),()=>'color:'+color(),()=>'background-color:'+color(),()=>'border-top-width:'+R(9)+'px',()=>'border-top-style:'+pick(['solid','none','dashed']),
 ()=>'margin-left:'+R(30)+'px',()=>'padding-top:'+R(9)+'px',()=>'display:'+pick(['block','inline','inline-block','contents','flex','none','list-item','grid','inline-flex']),()=>'opacity:0.'+(1+R(9)),
 ()=>'--v:'+R(99),()=>'z-index:var(--v)',()=>'font-weight:'+pick([400,700,'inherit','bolder']),()=>'text-align:'+pick(['left','right','center']),()=>'color:inherit',()=>'width:'+(20+R(200))+'px',()=>'height:'+(5+R(40))+'px',
 ()=>'position:'+pick(['relative','absolute','static']),()=>'top:'+R(20)+'px',()=>'font-size:'+pick(['10px','20px','2em','50%']),()=>'all:'+pick(['initial','unset','inherit']),()=>'float:'+pick(['left','right','none'])])()+(P(.15)?'!important':''));return o.join(';')};
const simple=()=>pick([()=>pick(TAGS),()=>'.'+pick(CL),()=>'.'+pick(CL),()=>'#e'+R(30),()=>'['+pick(['slot','class','part','data-x'])+']',()=>'*',()=>':'+pick(['first-child','last-child','empty','only-child','nth-child(2n+1)','first-of-type','root','defined']),()=>':not(.'+pick(CL)+')',()=>':is(.'+pick(CL)+','+pick(TAGS)+')',()=>':where(.'+pick(CL)+')',()=>'[slot='+pick(['s','t'])+']',()=>':has('+pick(['b','.a','slot','> i'])+')'])();
const comp=()=>{let s=simple();if(P(.25)){const t=simple();if(/^[.#:\[]/.test(t))s+=t}return s};
const complex=()=>{let s=comp();let n=R(3);while(n--)s+=pick([' ',' ',' > ',' + ',' ~ '])+comp();return s};
const hostsel=()=>pick([()=>':host',()=>':host('+comp()+')',()=>':host-context('+comp()+')',()=>':host(:not('+comp()+'))',()=>':is(:host,.a)',()=>':host:not(.a)',()=>':host:has('+pick(['','> ','','+ '])+comp()+')',()=>':host(:has('+comp()+'))',()=>':host:not(:has('+comp()+'))',()=>':has('+comp()+')'])();
const sel=inner=>{const k=R(inner?12:7);let s;
 if(k<4)s=complex();else if(k==4)s=(P(.6)?complex()+pick([' ',' > ','']):'').replace(/([ >]*)$/,'$1')+(P(.5)?pick(HOSTS):'')+'::part('+pick(PT)+(P(.2)?' '+pick(PT):'')+')'+(P(.15)?':first-child':'')+(P(.2)?'::before':'');
 else if(k==5)s=complex()+pick(['::before','::after']);else if(k==6)s=complex()+','+complex();
 else if(k<9)s=hostsel()+(P(.5)?pick([' ',' > '])+complex():'');else if(k<11)s=(P(.4)?complex()+' ':'')+(P(.3)?'slot':'')+'::slotted('+comp()+')'+(P(.2)?'::before':'');else s=hostsel()+' ::slotted('+comp()+')';return s};
const sheet=inner=>{let o=[];let n=R(7);for(let i=0;i<n;i++){let s=sel(inner);let d=decl();if(/before|after/.test(s))d+=';content:"'+pick(['x','yy'])+'"';let rule=s+'{'+d+'}';if(P(.12))rule='@layer '+pick(['l','m'])+'{'+rule+'}';if(P(.08))rule='@media (min-width:'+pick([1,9999])+'px){'+rule+'}';if(P(.08))rule=s+'{'+d+';&:first-child{'+decl()+'}'+(P(.5)?'& '+comp()+'{'+decl()+'}':'')+'}';o.push(rule)}return o.join('\n')+'style{display:none!important}'};
let ids=0;
const attrs=(host)=>{let s=P(.7)?' id=e'+(ids++):'';if(P(.5))s+=' class="'+pick(CL)+(P(.3)?' '+pick(CL):'')+'"';if(host?P(.5):P(.35)){const n=pick(SL);s+=' slot'+(n?'='+n:'')}if(P(.3))s+=' part="'+pick(PT)+(P(.3)?' '+pick(PT):'')+'"';if(P(.15))s+=' style="'+decl()+'"';if(P(.2))s+=' exportparts="'+pick([()=>pick(PT),()=>pick(PT)+':'+pick(PT),()=>pick(PT)+','+pick(PT)+':'+pick(PT)])()+'"';if(P(.1))s+=' data-x';return s};
const VOIDP=t=>t;
const nodes=(d,inner)=>{let o='';let n=R(d>2?2:4);for(let i=0;i<n;i++){
 if(P(.25))o+=pick(['text ','w','\n',' ']);
 else if(inner&&P(.35)){const nm=pick(SL);o+='<slot'+(nm?' name='+nm:'')+attrs(false).replace(/ slot(=\w+)?/,P(.2)?' slot=s':'')+'>'+(P(.4)?nodes(d+1,inner):'')+'</slot>'}
 else if(P(.25)&&d<4)o+=host(d+1);
 else{const t=pick(['div','b','i','span','u','section','x-a','em']);o+='<'+t+attrs(true)+'>'+nodes(d+1,inner)+'</'+t+'>'}}return o};
const host=d=>{const t=pick(['div','section','span','x-a','x-b','article']);const mode=P(.8)?'open':'closed';return '<'+t+attrs(true)+' data-h>'+'<template shadowrootmode='+mode+'>'+(P(.8)?'<style>'+sheet(true)+'</style>':'')+nodes(d+1,true)+(P(.5)?'<slot></slot>':'')+'</template>'+nodes(d+1,false)+'</'+t+'>'};
const doc='<!DOCTYPE html><meta charset=utf-8><style>*{margin:0}body{font:10px Liberation Mono!important;width:600px!important;display:block!important;position:static!important;opacity:1!important}\n'+sheet(false)+'</style><body><script>const ROOTS=[],as=Element.prototype.attachShadow;</script>'+host(0)+nodes(0,false)+host(0)+(P(.5)?host(0):'');
const steps=[];const ns=6;
for(let i=0;i<ns;i++){const q=()=>'at('+R(1000)+')',h=()=>'hostAt('+R(1000)+')';steps.push(pick([
 ()=>q()+'.className='+JSON.stringify(pick(CL)),()=>'reslot('+q()+','+JSON.stringify(pick(SL))+')',()=>q()+'.remove()',()=>q()+'.toggleAttribute("data-x")',()=>q()+'.setAttribute("part","'+pick(PT)+'")',
 ()=>'move('+q()+','+q()+')',()=>'move('+q()+','+q()+')',()=>q()+'.prepend("tt")',()=>'rename(slotAt('+R(1000)+'),'+JSON.stringify(pick(SL))+')',()=>'slotAt('+R(1000)+').remove()',
 ()=>'styleAt('+R(100)+').textContent='+JSON.stringify(sheet(true)),()=>h()+'.setAttribute("exportparts","'+pick(PT)+':'+pick(PT)+'")',()=>q()+'.setHTMLUnsafe('+JSON.stringify(nodes(2,true))+')',
 ()=>'adopt('+h()+','+JSON.stringify(sheet(true))+')',()=>q()+'.style.cssText='+JSON.stringify(decl()),()=>'move(cl('+q()+'),'+q()+')',()=>'fresh('+q()+','+JSON.stringify(sheet(true))+','+JSON.stringify(nodes(2,true))+')',()=>'insertSlot('+q()+','+JSON.stringify(pick(SL))+')'])())}
console.log(doc+`<script>
let n=0;const LOG=[];const seen=new WeakSet;
const root=h=>h.shadowRoot||null;
const all=(t=document.body,o=[])=>{for(const e of t.children){if(e.tagName=='SCRIPT'||e.tagName=='TEMPLATE')continue;o.push(e);if(root(e)){if(!seen.has(root(e))){seen.add(root(e));root(e).addEventListener('slotchange',x=>LOG.push(nm(x.target)))}all(root(e),o)}all(e,o)}return o};
const nm=e=>e==null?'-':e.nodeType==3?JSON.stringify(e.data):e.nodeType!=1?'#':(e._n??=e.localName+(n++));
const at=i=>{const l=all().filter(e=>e.localName!='style');return l[i%l.length]};
const hostAt=i=>{const l=all().filter(root);return l.length?l[i%l.length]:document.createElement('div')};
const slotAt=i=>{const l=all().filter(e=>e.localName=='slot');return l.length?l[i%l.length]:document.createElement('slot')};
const styleAt=i=>{const l=all().filter(e=>e.localName=='style');return l.length?l[i%l.length]:document.createElement('style')};
const reslot=(e,n)=>{if(e.slot!=n)e.slot=n};
const rename=(s,n)=>{if(s.name!=n)s.name=n};
const move=(a,b)=>{b.append(a)};const cl=a=>a.cloneNode(true);
const adopt=(h,t)=>{const s=new CSSStyleSheet;s.replaceSync(t);const r=root(h);if(r)r.adoptedStyleSheets=[...r.adoptedStyleSheets,s]};
const fresh=(e,t,x)=>{e.attachShadow({mode:'open'}).innerHTML='<style>'+t+'</style>'+x};
const insertSlot=(e,n)=>{const s=document.createElement('slot');s.name=n;e.prepend(s)};
const PR=['display','color','background-color','border-top-width','margin-left','padding-top','opacity','--v','z-index','font-weight','text-align','width','height','font-size','position','float','top'];
const f=x=>Math.round(x-.04);
const say=t=>{console.log('== '+t);for(const e of all()){if(e.localName=='style')continue;const c=getComputedStyle(e),r=e.getBoundingClientRect();
 let s=nm(e)+' <'+nm(e.parentNode)+' '+PR.map(p=>c.getPropertyValue(p).replace('start','left').replace(/^(\\d+)\\.\\d+px$/,'$1px')).join('|');
 for(const b of ['::before','::after']){const d=getComputedStyle(e,b);if(d.content!='none'&&d.content!='normal')s+=' '+b+d.content+d.color+d.display+d.fontSize}
 s+=' ['+[r.x,r.y,r.width,r.height].map(f)+'] '+nm(e.offsetParent)+' '+(c.display=='inline'?'':e.offsetTop+','+e.offsetLeft)+' in '+nm(e.assignedSlot);
 if(e.localName=='slot')s+=' has '+e.assignedNodes().map(nm)+' / '+e.assignedNodes({flatten:true}).map(nm)+' / '+e.assignedElements().map(nm);
 console.log(s)}
 console.log('text '+JSON.stringify(document.body.innerText)+' at '+[[5,5],[50,15],[100,30],[30,60],[10,100],[200,40]].map(([x,y])=>nm(document.elementFromPoint(x,y))))};
const tick=()=>new Promise(r=>setTimeout(r));
(async()=>{await new Promise(r=>addEventListener('load',r));say('start');await tick();console.log('slots '+LOG.sort());LOG.length=0;
${steps.map(s=>`try{${s}}catch(e){console.log(e.name)};say(${JSON.stringify(s.slice(0,300))});await tick();console.log('slots '+LOG.sort());LOG.length=0;`).join('\n')}
})();
</script>`);
