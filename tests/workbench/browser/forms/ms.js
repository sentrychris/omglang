// ms.js SEED STEPS: what scripts hear of a mouse, see hov.js
const fs=require('fs'), {chromium}=require('playwright');
let S=+process.argv[2]*7919+1; const rnd=n=>{S^=S<<13;S^=S>>>17;S^=S<<5;S>>>=0;return S%n}, pick=a=>a[rnd(a.length)], ch=p=>rnd(100)<p;
let n=0;
function box(d,w,h){ let s=""; const k=2+rnd(3); for(let i=0;i<k;i++){ const cw=Math.floor(w/k)-6, chh=h-14-rnd(20); if(cw<14||chh<12)break; const x=4+i*Math.floor(w/k), y=4+rnd(8);
  const st=`style="left:${x}px;top:${y}px;width:${cw}px;height:${chh}px;border-width:${rnd(4)}px"`; const t=pick(["div","div","div","p","span","button","button disabled","label"]);
  s+=`<${t} ${st} id=i${n++}>${d>0&&ch(80)?box(d-1,cw,chh):pick(["x","","ab"])}</${t.split(" ")[0]}>`; } return s; }
const html=box(3,960,560);
const types="pointerover pointerenter pointerdown pointermove pointerup pointercancel pointerout pointerleave gotpointercapture lostpointercapture mouseover mouseenter mousedown mousemove mouseup mouseout mouseleave click auxclick dblclick contextmenu".split(" ");
let stop="";for(let i=rnd(4);i>0;i--)stop+=`on("i${rnd(n)}","${pick(["pointerdown","mousedown","mouseup","click","pointerup","contextmenu"])}",e=>{log("no");e.preventDefault()});\n`;
for(let i=rnd(3);i>0;i--)stop+=`on("i${rnd(n)}","pointerdown",e=>{const q=document.getElementById("i${rnd(n)}");q.setPointerCapture(e.pointerId);log("caught",q.id,q.hasPointerCapture(1))});\n`;
if(ch(30))stop+=`on("i${rnd(n)}","pointermove",e=>{e.target.releasePointerCapture(1);log("free")});\n`;
const page=`<!DOCTYPE html><title>Start</title><style>*{position:absolute;box-sizing:border-box;margin:0;border:1px solid silver;overflow:hidden;user-select:none}html,body,head,style,script,title{position:static;border:0}body{height:570px}style,script,head,title{display:none}
</style><body>${html}<script>
let n=0;const nm=t=>t===null?"-":t===undefined?"?":t.id||t.tagName||t.nodeName||"window";const log=(...a)=>console.log(...a), on=(i,t,f)=>document.getElementById(i).addEventListener(t,f);
const say=function(e){const b=/enter|leave/.test(e.type); log(e.type,nm(e.target),nm(e.currentTarget),e.eventPhase,nm(e.relatedTarget),e.constructor.name,e.bubbles,e.cancelable,e.button,e.buttons,e.detail,e.clientX,e.clientY,e.pageX,e.x,e.offsetX,e.offsetY,e.which,e.isTrusted,e.pointerId,e.pointerType,e.pressure,e.width,e.isPrimary)};
for(const t of types)if(/enter|leave/.test(t)){for(const q of document.body.querySelectorAll("*"))q.addEventListener(t,say)}else document.addEventListener(t,say,true);
${stop}</script>`.replace("of types",'of "'+types.join(" ")+'".split(" ")');
fs.writeFileSync('/tmp/w/idl/hv/p.html',page);
let steps=[],held=0,x=0,y=0; for(let i=0;i<+process.argv[3];i++){ const k=rnd(10); if(k<5||i<1){x=5+rnd(950);y=5+rnd(550);steps.push(["move",x,y])} else {const b=held||pick([1,1,1,1,2,3]);steps.push([held?"up":"down",b]);held=held?0:b;if(!held&&ch(30)){steps.push(["down",b],["up",b])}} }
let sc="run /tmp/w/svg/browser --console /tmp/w/idl/hv/p.html\nwait Start\nplace 0 0 Start\nsleep 100\nmove 500 30\nsleep 40\nmove 970 672\nsleep 40\n"; for(const s of steps){ sc+=s[0]=="move"?`move ${s[1]} ${s[2]+42}\n`:s.join(" ")+"\n"; sc+="sleep 35\n"; } sc+="quit\n"; fs.writeFileSync('/tmp/w/idl/hv/script',sc);
(async()=>{ const b=await chromium.launch(); const p=await b.newPage({viewport:{width:985,height:640}}); let out=""; p.on("console",m=>out+=m.text()+"\n"); p.on("pageerror",e=>out+="ERR "+e+"\n");
 await p.goto('file:///tmp/w/idl/hv/p.html'); await p.mouse.move(970,630); await p.waitForTimeout(60); const B=[,"left","middle","right"]; let last=[0,0],at="",cnt=0; for(const s of steps){ if(s[0]=="move"){await p.mouse.move(s[1],s[2]);} else if(s[0]=="down"){cnt=at==last+""+s[1]?cnt+1:1;at=last+""+s[1];await p.mouse.down({button:B[s[1]],clickCount:cnt})} else await p.mouse.up({button:B[s[1]],clickCount:cnt}); if(s[0]=="move")last=[s[1],s[2]]; await p.waitForTimeout(8); }
 await p.waitForTimeout(50); fs.writeFileSync('/tmp/w/idl/hv/a.txt',out); await b.close(); process.exit(0)})();
