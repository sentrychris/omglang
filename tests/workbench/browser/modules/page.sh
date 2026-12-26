export NODE_PATH=$(npm root -g); cd /tmp/w/mod; U=http://127.0.0.1:8770
node -e "const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage();p.on('console',m=>console.log(m.text()));p.on('pageerror',e=>console.log('Uncaught '+e.message));await p.goto('$U/$1');await p.waitForTimeout(${2:-3000});await b.close()})()" > pa.txt &
env -u http_proxy -u HTTP_PROXY /tmp/w/svg/browser --console --dump --wait ${2:-3000} $U/$1 2>&1 | sed '/^<html>/,$d' | grep -v '^    at ' > pb.txt; wait; diff pa.txt pb.txt | head -${3:-30}; wc -l < pa.txt
