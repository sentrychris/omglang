const {chromium}=require('playwright');
(async()=>{ const b=await chromium.launch(); const p=await b.newPage({viewport:{width:985,height:640}});
 await p.goto('file:///tmp/w/psl/tests/browser/pages/js/pointing.html');
 const t=async(s)=>{await p.waitForTimeout(110);console.log(s,"|",await p.title())}; const m=p.mouse;
 const col=async(x,y)=>{const {PNG}={};const buf=await p.screenshot({clip:{x,y,width:1,height:1}});console.log("  pixel",x,y+42,(await p.evaluate(async d=>{const i=new Image;i.src="data:image/png;base64,"+d;await i.decode();const c=document.createElement("canvas");const g=c.getContext("2d");g.drawImage(i,0,0);return [...g.getImageData(0,0,1,1).data].slice(0,3).map(v=>v.toString(16).padStart(2,"0")).join("")},buf.toString("base64"))))};
 await m.move(600,500); await p.waitForTimeout(100);
 await m.move(60,40); await t("move 60 40"); await col(150,30); await m.move(160,40); await t("move 160 40"); await col(150,30); await m.move(160,130); await t("move 160 130"); await col(150,30);
 await m.move(60,120); await t("move 60 120"); await m.down(); await col(30,110); await t("down"); await m.up(); await t("up"); await col(30,110);
 await m.dblclick(60,120); await t("click x2");
 await m.click(60,200); await t("click 60 200"); await col(110,190); await col(150,190); await col(300,270); await p.keyboard.type("x"); await col(300,270);
 await m.click(180,200); await t("click 180 200"); await col(110,190);
 await m.move(100,280); await m.down(); await m.move(500,300); await t("drag"); await m.up(); await t("up");
 await m.move(60,360); await t("move"); await col(30,350); await m.down(); await m.up(); await t("click off");
 await m.click(60,120,{button:"right"}); await t("right"); await m.click(60,120,{button:"middle"}); await t("middle");
 await b.close();process.exit(0)})()
