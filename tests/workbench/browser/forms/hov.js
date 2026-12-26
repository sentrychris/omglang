// hov.js SEED STEPS: makes hv/p.html, hv/script (for the window) and writes what Chromium says to hv/a.txt
const fs=require('fs'), {chromium}=require('playwright');
let S=+process.argv[2]*7919+1; const rnd=n=>{S^=S<<13;S^=S>>>17;S^=S<<5;S>>>=0;return S%n}, pick=a=>a[rnd(a.length)], ch=p=>rnd(100)<p;
const cols=["red","green","blue","#123456","#fedcba","teal","navy","rgba(0,0,0,.3)"];
let n=0;
function box(d,w,h){ let s="";const cls=()=>ch(75)?` class="${pick("abcd")}${ch(25)?" "+pick("abcd"):""}"`:"";
 const k=2+rnd(3); for(let i=0;i<k;i++){ const cw=Math.floor(w/k)-6, chh=h-14-rnd(20); if(cw<14||chh<12)break; const x=4+i*Math.floor(w/k), y=4+rnd(8);
  const st=`style="left:${x}px;top:${y}px;width:${cw}px;height:${chh}px"`; const t=pick(["div","div","div","p","span","input","textarea","label"]);
  if(t=="input"||t=="textarea") s+=`<${t}${t=="input"&&ch(30)?" placeholder=q":""} ${ch(25)?"required ":""}${st}${cls()} id=i${n++}>${t=="textarea"?"</textarea>":""}`;
  else s+=`<${t} ${st}${cls()} id=i${n++}>${d>0&&ch(80)?box(d-1,cw,chh):pick(["x","","ab"])}</${t}>`; } return s; }
const html=box(3,960,560);
const simple=()=>{let s=pick(["","",".a",".b",".c",".d","div","p","input","span","#i"+rnd(n)]);if(ch(55))s+=pick([":hover",":hover",":active",":focus",":focus-within",":focus-visible",":not(:hover)",":is(.a:hover,.b)",":not(.a:hover)",":is(:hover,:focus)",":has(:focus)",":has(> .b:hover)",":nth-child(1 of :hover)",":where(.c:active)",":not(:focus-within)",":placeholder-shown",":invalid",":valid",":hover:not(:active)"]);return s||"*"};
let css="";
for(let i=0;i<16;i++){ let sel=simple(); for(let j=rnd(3);j>0;j--) sel+=pick([" "," > "," + "," ~ "])+simple();
 const dec=pick([()=>`color:${pick(cols)}`,()=>`background-color:${pick(cols)}`,()=>`outline:2px solid ${pick(cols)}`,()=>`border-color:${pick(cols)}`,()=>`padding-left:${rnd(5)}px`,()=>`opacity:${pick(["1",".5"])}`,()=>`font-size:${10+rnd(8)}px`,()=>`display:${pick(["none","block","flex"])}`,()=>`--v:${rnd(9)}`,()=>`box-shadow:0 0 3px ${pick(cols)}`,()=>`text-decoration:underline`,()=>`visibility:hidden`,()=>`text-transform:uppercase`,()=>`background-color:${pick(cols)};color:var(--v, red)`]);
 let d=dec(); if(d[0]=="d"&&(/^\*|^:/.test(sel)))d="color:gray"; css+=ch(25)?`${sel}{&:hover{${d}}}\n`:`${sel}{${d}}\n`; }
const page=`<!DOCTYPE html><title>Start</title><style>*{position:absolute;box-sizing:border-box;margin:0;border:1px solid silver;overflow:hidden}html,body,head,style,script,title{position:static;border:0}body{height:570px}style,script,head,title{display:none}input,textarea{padding:0;background:white;color:black;font:13px Arial;resize:none}
${css}</style><body>${html}<script>
let n=0,say=e=>{const o=[];for(const q of document.body.querySelectorAll("[id]")){const c=getComputedStyle(q);o.push(q.id+(q.matches(":hover")?"h":"")+(q.matches(":active")?"a":"")+(q.matches(":focus")?"f":"")+" "+[c.color,c.backgroundColor,c.outlineStyle,c.borderTopColor,c.width,c.opacity,c.fontSize,c.display,c.boxShadow,c.textDecorationLine,c.visibility,c.textTransform,c.paddingLeft,c.getPropertyValue("--v")].join("|"))} console.log(++n,e.type,e.target.id||e.target.tagName,"\\n"+o.join("\\n"));document.title=n+"."};
for(const t of ["mousemove","mousedown","mouseup","input"])document.addEventListener(t,say,true);
</script>`;
fs.writeFileSync('/tmp/w/idl/hv/p.html',page);
let steps=[]; let x=0,y=0; for(let i=0;i<+process.argv[3];i++){ const k=rnd(10); if(k<6||i<1){x=5+rnd(950);y=5+rnd(550);steps.push(["move",x,y])} else if(k<9){steps.push(["down"]);if(ch(20)){x=5+rnd(950);y=5+rnd(550);steps.push(["up"])}else steps.push(["up"])} else steps.push(["type",pick("xyz")]); }
let sc="run "+(process.env.B||'/tmp/w/svg/browser')+" --console /tmp/w/idl/hv/p.html\nwait Start\nplace 0 0 Start\nsleep 100\nmove 500 30\nsleep 40\n"; for(const s of steps){ sc+=s[0]=="move"?`move ${s[1]} ${s[2]+42}\n`:s[0]=="type"?`type ${s[1]}\n`:s[0]+"\n"; sc+="sleep 45\n"; } sc+=process.argv[4]?`shot /tmp/w/idl/hv/b.png\nquit\n`:"quit\n"; fs.writeFileSync('/tmp/w/idl/hv/script',sc);
(async()=>{ const b=await chromium.launch(); const p=await b.newPage({viewport:{width:985,height:640}}); let out=""; p.on("console",m=>out+=m.text()+"\n"); p.on("pageerror",e=>out+="ERR "+e+"\n");
 await p.goto('file:///tmp/w/idl/hv/p.html'); await p.mouse.move(970,630); await p.waitForTimeout(60); await p.evaluate(()=>{n=0}); out=''; for(const s of steps){ if(s[0]=="move")await p.mouse.move(s[1],s[2]); else if(s[0]=="down")await p.mouse.down(); else if(s[0]=="up")await p.mouse.up(); else await p.keyboard.type(s[1]); await p.waitForTimeout(8); }
 await p.waitForTimeout(50); if(process.argv[4]) await p.screenshot({path:"/tmp/w/idl/hv/a.png"}); fs.writeFileSync('/tmp/w/idl/hv/a.txt',out); await b.close(); process.exit(0)})();
