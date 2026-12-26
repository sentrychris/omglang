// reduce.js FILE [STEPS]: cut a random page down for as long as the two browsers still differ in what they say.
// Works on the tree: takes elements away (with or without what is in them), attributes, rules, declarations, steps.
const fs=require('fs'),cp=require('child_process');const {chromium}=require('playwright');
const src=fs.readFileSync(process.argv[2],'utf8');const cutAt=src.lastIndexOf('<script>');
const nl=src.indexOf('\n');const FIX=src.slice(0,nl)+'</style>';let body='<style>'+src.slice(nl+1,cutAt);
let script=src.slice(cutAt);const i0=script.indexOf("(async()=>{");const lines=script.slice(i0).split('\n');
const nst=process.argv[3]==null?99:+process.argv[3];const stepLines=lines.filter(l=>l.startsWith('try{')).slice(0,nst);const pre=script.slice(0,i0)+lines[0]+'\n',post='\n})();\n</script>';
// --- the tree
const top={tag:'',kids:[]};const st=[top];const re=/<!--.*?-->|<\/([a-z-]+)>|<([a-z-]+)((?:\s+[a-z-]+(?:=(?:"[^"]*"|[^\s>"]+))?)*)\s*>|[^<]+|</gs;let m;
const splitCss=t=>{const out=[];let d=0,from=0;for(let i=0;i<t.length;i++){if(t[i]=='{')d++;if(t[i]=='}'&&--d==0){out.push(t.slice(from,i+1).trim());from=i+1}}if(t.slice(from).trim())out.push(t.slice(from).trim());return out.map(r=>{const k=r.indexOf('{');if(k<0)return{raw:r};const sel=r.slice(0,k),inner=r.slice(k+1,r.lastIndexOf('}'));if(sel.startsWith('@'))return{sel,rules:splitCss(inner)};const parts=[];let dd=0,f=0;for(let i=0;i<=inner.length;i++){if(inner[i]=='{')dd++;if(inner[i]=='}'){dd--;if(dd==0){parts.push(inner.slice(f,i+1));f=i+1}}if((inner[i]==';'||i==inner.length)&&dd==0){if(inner.slice(f,i).trim())parts.push(inner.slice(f,i));f=i+1}}return{sel,decls:parts}})};
while(m=re.exec(body)){const cur=st[st.length-1];if(m[1]){let k=st.length-1;while(k>0&&st[k].tag!=m[1])k--;if(k>0)st.length=k}else if(m[2]){const n={tag:m[2],attrs:(m[3].match(/[a-z-]+(?:=(?:"[^"]*"|[^\s>"]+))?/g)||[]),kids:[]};cur.kids.push(n);if(n.tag=='style'){const e=body.indexOf('</style>',re.lastIndex);n.css=splitCss(body.slice(re.lastIndex,e));re.lastIndex=e+8}else if(n.tag=='script'){const e=body.indexOf('</script>',re.lastIndex);n.text=body.slice(re.lastIndex,e);re.lastIndex=e+9}else st.push(n)}else cur.kids.push({text:m[0]})}
top.steps=stepLines;
const css=r=>r.raw??(r.rules?r.sel+'{'+r.rules.map(css).join('')+'}':r.sel+'{'+r.decls.join(';')+'}');
const show=n=>n.tag==''?n.kids.map(show).join(''):n.tag==null?n.text:'<'+[n.tag,...n.attrs].join(' ')+'>'+(n.css?n.css.map(css).join('\n'):n.tag=='script'?n.text:n.kids.map(show).join(''))+'</'+n.tag+'>';
const whole=()=>FIX+show(top)+pre+top.steps.join('\n')+post;
const norm=t=>t.replace(/(\||\d+)\.\d+px/g,'$1px').replace(/ +$/gm,'').trimEnd();
const OUT=`/tmp/w/shd/r/red-${process.pid}.html`;
(async()=>{const b=await chromium.launch();const ctx=await b.newContext({viewport:{width:1280,height:720}});let tests=0;
const theirs=async()=>{const p=await ctx.newPage();const out=[];p.on('console',m=>{const t=m.text();if(!/declarative|not support attachShadow/.test(t))out.push(t)});p.on('pageerror',e=>out.push('ERR'));await p.goto('file://'+OUT);await p.waitForTimeout(20+15*top.steps.length);await p.close();return norm(out.join('\n'))};
const ours=()=>new Promise(r=>cp.execFile('/tmp/w/svg/browser',['--console','--dump','--size','1292x762','--wait','20000',OUT],{timeout:10000,maxBuffer:1e8},(e,so)=>{const k=so.search(/^(<!DOCTYPE|<html>)/m);r(norm(k>=0?so.slice(0,k):so))}));
let last;const bad=async()=>{tests++;fs.writeFileSync(OUT,whole());const [x,y]=await Promise.all([theirs(),ours()]);if(/ERR/.test(x)||/Uncaught/.test(y)||!/\ntext /.test(x)||!/\ntext /.test(y)||(x.match(/^slots/gm)||[]).length!=top.steps.length+1)return false;if(x!=y){if(process.env.WANT){const w=new RegExp(process.env.WANT),X=x.split('\n'),Y=y.split('\n');if(!X.some((l,i)=>l!=Y[i]&&w.test(l)&&l.split(' ')[0]==(Y[i]||'').split(' ')[0]))return false}last=[x,y];return true}return false};
if(!await bad()){console.log('no difference');await b.close();fs.unlinkSync(OUT);return}
const end=Date.now()+(+process.env.SECS||40)*1000;const late=()=>Date.now()>end;
const lists=()=>{const out=[[top.steps,0]];const rules=l=>{out.push([l,0]);for(const r of l){if(r.rules)rules(r.rules);if(r.decls)out.push([r.decls,0])}};const go=n=>{if(n.attrs)out.push([n.attrs,0]);if(n.css)rules(n.css);if(n.kids){out.push([n.kids,1]);n.kids.forEach(go)}};go(top);return out};
let hit=true;while(hit&&!late()){hit=false;for(const [l,unwrap] of lists()){for(let n=Math.max(1,l.length>>1);n>=1&&!late();n>>=1)for(let i=0;i<l.length&&!late();){const was=l.splice(i,n);if(await bad()){hit=true;continue}l.splice(i,0,...was);i+=n}
 if(unwrap)for(let i=0;i<l.length&&!late();i++){const k=l[i];if(!k.kids||k.tag=='template'||k.css)continue;l.splice(i,1,...k.kids);if(await bad())hit=true;else l.splice(i,k.kids.length,k)}}}
await bad();console.log(show(top)+'\n'+top.steps.map(s=>s.slice(0,s.indexOf('}catch'))).join('\n'),'\n',tests,'tests');const xs=last[0].split('\n'),ys=last[1].split('\n');for(let i=0;i<xs.length;i++)if(xs[i]!=ys[i])console.log('< '+xs[i]+'\n> '+ys[i]);await b.close();fs.unlinkSync(OUT)})();
