# console output of FILE in Chromium and in ours, side by side as a diff
cd ${DIR:-/tmp/w/geo}; export NODE_PATH=$(npm root -g)
node -e "const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:900,height:700}});p.on('console',m=>console.log(m.text()));p.on('pageerror',m=>console.log(m.message));await p.goto('file://'+process.argv[1]);await b.close()})()" $1 > both.a
/tmp/w/svg/browser --console --page-only --size 900x700 --dump $1 2>&1 | sed '/<html>/,$d' > both.b
diff both.a both.b && echo same
