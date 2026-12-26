// random programs of loops, try, generators; node flow.js SEED COUNT writes them
let s=(+process.argv[2]||1)*7919;const R=n=>{s=(s+0x6D2B79F5)|0;let t=Math.imul(s^s>>>15,1|s);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)%n};
const pick=a=>a[R(a.length)];let uid=0;
function stmts(d,c){let o='';for(let n=1+R(3);n--;)o+=stmt(d,c);return o}
const log=()=>`l(${uid++});`;
function ex(d,c){const k=R(c.gen?9:c.async?8:6);
 if(k<3)return ''+R(9);if(k==3)return `f${R(3)}(${R(5)})`;if(k==4)return `(l('e${uid++}'),${R(4)})`;if(k==5)return `x`;
 if(k==8||c.gen&&!c.async)return d>0&&R(3)==0?`(yield* ${iter(d-1,c)})`:`(yield ${R(9)})`;
 return R(2)?`(await ${R(9)})`:`(await p(${R(9)},${R(3)==0}))`}
function iter(d,c){const k=R(c.async?6:4);if(k==0)return `[${R(9)},${R(9)}]`;if(k==1)return `it('${uid++}',${R(4)},${R(5)})`;if(k==2)return d>0?`g(function*(){${stmts(d-1,{gen:1,loop:0,fn:1})}})`:`it('${uid++}',3,9)`;
 if(k==3)return `new Set([1,2,3])`;if(k==4)return `ait('${uid++}',${R(4)},${R(5)})`;return d>0?`g(async function*(){${stmts(d-1,{gen:1,async:1,loop:0,fn:1})}})`:`ait('${uid++}',3,9)`}
function stmt(d,c){const k=d<=0?R(4):R(14);
 switch(k){case 0:return log();case 1:return `l(${ex(d,c)});`;case 2:{const o=[];if(c.loop)o.push('break;','continue;');if(c.labels)o.push(`break L${R(c.labels)};`);if(c.fn)o.push(`return ${ex(0,c)};`);o.push(`throw ${uid++};`);return `if(t(${2+R(3)}))${pick(o)}`}
 case 3:return `x=${ex(d,c)};`;
 case 4:case 5:return `try{${stmts(d-1,c)}}catch(e){l('c',e);${stmts(d-1,c)}}`;
 case 6:return `try{${stmts(d-1,c)}}finally{${stmts(d-1,c)}}`;
 case 7:return `try{${stmts(d-1,c)}}catch{${stmts(d-1,c)}}finally{l('f');${stmts(d-1,{...c})}}`;
 case 8:case 9:{const aw=c.async&&R(2);let i=iter(d-1,aw?c:{...c,async:0});return `for${aw?' await':''}(const y${d} of ${i}){if(q())break;l(y${d});${stmts(d-1,{...c,loop:1})}}`}
 case 10:return `{let [a,b=${R(9)}${R(2)?',...z':''}]=${iter(d-1,{...c,async:0})};l(a,b)}`;
 case 11:{const n=c.labels||0;return `L${n}:for(let i=0;i<2;i++){if(q())break;${stmts(d-1,{...c,loop:1,labels:n+1})}}`}
 case 12:return `l(...[${ex(0,c)}],()=>{${''}});`;
 case 13:return `l((()=>{${stmts(d-1,{fn:1})}})());`}}
const pre=`let n=0,steps=0,x=0,out=[];const l=(...a)=>{out.push(a.map(v=>typeof v=='function'?'F':typeof v=='object'&&v?JSON.stringify(v):String(v)).join(','));if(out.length>400)throw 'long'};const t=k=>(++n)%k==0;const q=()=>++steps>150;
const f0=a=>a+1,f1=a=>{if(t(5))throw 'f1';return a},f2=a=>{l('f2');return a*2};const g=f=>f();const p=(v,bad)=>new Promise((r,j)=>bad?j('p'+v):r(v));
const it=(id,n,m)=>({[Symbol.iterator](){let i=0;return{next(v){l(id+'n',v);if(i==m)throw id+'x';return{value:i,done:i++>=n}},return(v){l(id+'r',v);if(m==2)throw id+'rx';return m==3?1:{value:v,done:true}},...(m==4?{throw(e){l(id+'t',e);return{value:e,done:t(2)}}}:{})}}});
const ait=(id,n,m)=>({[Symbol.asyncIterator](){let i=0;return{async next(v){l(id+'an',v);if(i==m)throw id+'ax';return{value:i,done:i++>=n}},async return(v){l(id+'ar',v);return{value:v,done:true}},...(m==4?{async throw(e){l(id+'at',e);return{value:e,done:t(2)}}}:{})}}});
const drive=(g)=>{const o=[];let k=0;try{for(;k++<12;){const m=k%5==3?'throw':k%7==5?'return':'next';const r=g[m]('d'+k);l('D',r.value,r.done)}}catch(e){l('DX',e)}};
const adrive=async g=>{for(let k=0;k++<10;){try{const m=k%5==3?'throw':k%7==5?'return':'next';const r=await g[m]('d'+k);l('A',r.value,r.done)}catch(e){l('AX',e)}}};
`;
const N=+process.argv[3]||20;let body='';
for(let i=0;i<N;i++){uid=0;const k=R(4),d=2+R(2);
 const src=k==0?`(function(){${stmts(d,{fn:1})}})();`:k==1?`drive((function*(){${stmts(d,{gen:1,fn:1})}})());`:k==2?`await (async function(){${stmts(d,{async:1,fn:1})}})();`:`await adrive((async function*(){${stmts(d,{async:1,gen:1,fn:1})}})());`;
 body+=`await (async()=>{n=steps=x=0;out=[];try{${src}}catch(e){l('X',typeof e=='object'?e.name:e)}console.log(${i},out.join(' '))})();\n`}
console.log(pre+`(async()=>{${body}console.log("END")})();`);
