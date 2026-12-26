const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const b=await chromium.launch();const fs_=process.argv.slice(2);const c=await b.newContext();
const one=async()=>{let f;while(f=fs_.pop()){const p=await c.newPage();let o='';let end;const done=new Promise(r=>{end=r;setTimeout(r,3000)});p.on('console',m=>{const t=m.text();if(t=='END')end();else o+=t+'\n'});p.on('pageerror',e=>{o+='Uncaught '+e+'\n';end()});
await p.goto('about:blank');await p.addScriptTag({content:fs.readFileSync(f,'utf8')});await done;fs.writeFileSync(f.replace(/^p?(.*)\.js$/,'a$1.txt'),o);await p.close()}};
await Promise.all([one(),one(),one(),one()]);await b.close()})();
