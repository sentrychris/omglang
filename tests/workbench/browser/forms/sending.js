const {chromium}=require('playwright');
(async()=>{ const b=await chromium.launch(); const p=await b.newPage({viewport:{width:1000,height:700}});
 await p.goto('file:///tmp/w/psl/tests/browser/pages/js/sending.html');
 const t=async()=>{await p.waitForTimeout(60);console.log(await p.title())};
 const c=async(x,y)=>{await p.mouse.click(x,y);await t()};
 await c(70,355); await p.keyboard.type('Ada'); await c(70,355);
 await c(70,70); await p.keyboard.type('me@'); await c(70,355); await p.keyboard.type('omg.test'); await c(70,110); await p.keyboard.type('four'); await c(70,150); await p.keyboard.type('zz'); await c(70,190); await p.keyboard.type('zz'); await c(70,230); await c(25,230); await c(70,310); await c(70,310);
 await p.mouse.click(70,30); await p.keyboard.type('!'); await p.keyboard.press('Enter'); await t(); await c(290,350); await c(170,355); 
 await p.mouse.move(70,230); await p.mouse.down(); await p.mouse.move(70,270); await p.mouse.up(); await t();
 await b.close();process.exit(0)})()
