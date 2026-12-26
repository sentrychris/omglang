// gen.js SEED COUNT DIR: pages g0.html.. each with a random web of modules in gN/
const fs=require('fs');let s=+process.argv[2]*7919+13;const R=n=>{s=(s*1103515245+12345)&0x7fffffff;return (s>>8)%n};const pick=a=>a[R(a.length)];
const dir=process.argv[4];
for(let g=0;g<+process.argv[3];g++){const d=dir+'/g'+g;fs.rmSync(d,{recursive:true,force:true});fs.mkdirSync(d,{recursive:true});
const n=2+R(7);const names=['a','b','c','d','default'];const tla=R(3)==0?0:R(3);const bad=R(4)==0;
for(let i=0;i<n;i++){const o=[`log('${i} runs')`];const mine={};const local={};
 const other=()=>R(6)==0?R(n):Math.min(n-1,i+1+R(3));
 let k=R(4);while(k--){const j=other();const nm=pick(names);const t=R(9);const l='x'+Object.keys(local).length;
  if(t==0){o.push(`import './m${j}.js'`)}
  else if(t<3){o.push(`import {${nm} as ${l}} from './m${j}.js'`);local[l]=1}
  else if(t==3){o.push(`import * as ${l} from './m${j}.js'`);local[l]=2}
  else if(t==4){o.push(`export * from './m${j}.js'`)}
  else if(t==5){const e=pick(names);if(!mine[e]){mine[e]=1;o.push(`export {${nm} as ${e}} from './m${j}.js'`)}}
  else if(t==6){const e=pick(names);if(!mine[e]){mine[e]=1;o.push(`export * as ${e} from './m${j}.js'`)}}
  else if(t==7){const e=pick(names);o.push(`import {${nm} as ${l}} from './m${j}.js'`);local[l]=1;if(!mine[e]){mine[e]=1;o.push(`export {${l} as ${e}}`)}}
  else o.push(`setTimeout(()=>import('./m${j}.js').then(m=>log('${i} got ${j}',show(m)),e=>log('${i} no ${j}',e.name,clean(e.message))),${160+i*25+k*200})`)}
 for(const e of names)if(!mine[e]&&R(3)>0){const t=R(6);
  if(e=='default'){o.push(pick([`export default 'dflt${i}'`,`export default function(){return 'fn${i}'}`,`export default function named(){return named.name}`,`export default class{static s='${i}'}`,`export default (()=>'${i}')`,`let q=1;export {q as default};q=${i}`,`export default class Klass{}`]))}
  else if(t==0)o.push(`export function ${e}(){return 'f${e}${i}'}`);else if(t==1)o.push(`export var ${e}='v${e}${i}'`);
  else if(t==2)o.push(`export let ${e}='l${e}${i}';setTimeout(()=>{${e}+='!'},100)`);else if(t==3)o.push(`export const {${e},z${e}=2}={${e}:'p${e}${i}'}`)
  else if(t==4)o.push(`var i${e}='i${e}${i}';export {i${e} as ${e}}`);else o.push(`export class ${e}{static s='${i}'}`)}
 for(const l in local)o.push(R(2)?`log('${i} sees',show(${l}))`:`try{log('${i} sees',show(${l}))}catch(e){log('${i} caught',e.name)}`);
 if(tla&&R(4)<tla)o.splice(R(o.length+1),0,pick([`await null`,`await 1;log('${i} woke');await 2`,`await new Promise(d=>setTimeout(d,${R(3)*15}));log('${i} slept')`,`for await(const v of [1,2])log('${i} each',v)`]));
 if(bad&&R(5)==0)o.splice(R(o.length+1),0,pick([`throw new Error('from ${i}')`,`await null;throw new Error('late from ${i}')`,`null.x`]));
 if(R(3)==0)for(const l in local){if(local[l]==1&&R(2))o.push(`setTimeout(()=>log('${i} later',show(${l})),130)`)}
 o.push(`log('${i} ends')`);fs.writeFileSync(`${d}/m${i}.js`,o.join(';\n'))}
const tags=[];let k=1+R(3);while(k--){const j=R(Math.min(n,3));tags.push(R(3)?`<script type=module src=g${g}/m${j}.js onload="log('m${j} loaded')" onerror="log('m${j} error')"></script>`:`<script type=module>import * as all from './g${g}/m${j}.js';log('page',show(all))</script>`)}
if(R(3)==0)tags.push(`<script>setTimeout(()=>import('./g${g}/m${R(n)}.js').then(m=>log('page got',show(m)),e=>log('page no',e.name,clean(e.message))),850)</script>`);
fs.writeFileSync(`${dir}/g${g}.html`,`<!DOCTYPE html><script>
function log(...a){console.log(a.join(' '))} function clean(t){return String(t).replace(/Cannot read.*/,'null')}
function show(v,deep){if(v&&typeof v=='object'&&v[Symbol.toStringTag]=='Module'){if(deep)return '{module}';return '{'+Object.keys(v).map(k=>{let x;try{x=show(v[k],1)}catch(e){x=e.name}return k+':'+x}).join(',')+'}'}
if(typeof v=='function'){return /^class/.test(v)?'class '+v.name+' '+v.s:'function '+v.name}return String(v)}
addEventListener('error',e=>{log('error event',clean(e.message));e.preventDefault()});addEventListener('unhandledrejection',e=>{log('unhandled',clean(e.reason));e.preventDefault()});
document.addEventListener('DOMContentLoaded',()=>log('DCL'));addEventListener('load',()=>log('load'));</script>
${tags.join('\n')}`)}
