// src.js SEED: what page SEED of shadows-wild.html is made of
const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage();p.on('console',m=>console.log(m.text()));
let t=require('fs').readFileSync('/tmp/w/psl/tests/browser/pages/js/shadows-wild.html','utf8');t=t.replace('room.setHTMLUnsafe(host(0) + nodes(0, false) + host(0));','{const x=host(0) + nodes(0, false) + host(0);room.setHTMLUnsafe(x);console.log("PAGE "+page.textContent+"\\nROOM "+x)}').replace(/const text = (sheet|nodes|declarations)\(([^)]*)\);/g,(m)=>m+'console.log("TEXT "+text);');
require('fs').writeFileSync('/tmp/w/shd/src.html',t);await p.goto('file:///tmp/w/shd/src.html#'+process.argv[2]);await p.waitForTimeout(600);await b.close()})()
