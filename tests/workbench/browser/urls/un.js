// un.js SEED COUNT: the page ug.html run by Node's own URL
const fs=require('fs');const src=fs.readFileSync('/tmp/w/urls/ug.html','utf8').match(/<script>([\s\S]*)<\/script>/)[1];
globalThis.location={hash:'#'+process.argv[2]+','+process.argv[3]};const out=[];
const con={log:x=>out.push(x)};new Function('console',src)(con);fs.writeFileSync('/tmp/w/idl/qa.txt',out.join('\n')+'\n');
