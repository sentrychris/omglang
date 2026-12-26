// node cmp.js SEED COUNT : writes dec.in dec.want enc.in enc.want
const {chromium}=require('playwright');const fs=require('fs');const http=require('http');
const [seed,count]=process.argv.slice(2).map(Number);
let s=(seed*2654435761)>>>0||1;const rnd=n=>{s^=s<<13;s>>>=0;s^=s>>>17;s^=s<<5;s>>>=0;return s%n};
const names=JSON.parse(fs.readFileSync('/tmp/w/enc/labels.json')).map(x=>x[0]).filter(x=>x!='replacement');
const multi=['UTF-8','UTF-16LE','UTF-16BE','GBK','gb18030','Big5','EUC-JP','ISO-2022-JP','Shift_JIS','EUC-KR'];
function bytes(n){const len=1+rnd(14);const out=[];
 while(out.length<len){const k=rnd(10);
  if(n=='ISO-2022-JP'&&k<5){const e=[[0x28,0x42],[0x28,0x4a],[0x28,0x49],[0x24,0x40],[0x24,0x42],[0x24],[0x28],[0x24,0x43]][rnd(8)];out.push(0x1b,...e);if(rnd(3))for(let i=rnd(4);i>=0;i--)out.push(0x21+rnd(0x5e))}
  else if(n=='ISO-2022-JP'&&k<8)out.push(rnd(0x80));
  else if(n=='UTF-8'&&k<6){const c=[rnd(0x800),rnd(0x10000),0x10000+rnd(0x100000),0xD7FF+rnd(3),0x10FFFF][rnd(5)];let b=[...Buffer.from(String.fromCodePoint(c))];if(!rnd(3))b=b.slice(0,rnd(b.length)+1);if(!rnd(4))b[rnd(b.length)]=rnd(256);out.push(...b)}
  else if(n.startsWith('UTF-16')&&k<6){const hi=[0xd8+rnd(8),rnd(256),0xfe,0xff][rnd(4)],lo=rnd(256);out.push(...(n.endsWith('LE')?[lo,hi]:[hi,lo]))}
  else if(/gb/i.test(n)&&k<4)out.push(0x81+rnd(0x7e),0x30+rnd(10),0x81+rnd(0x7e),0x30+rnd(10));
  else if(/gb/i.test(n)&&k<5)out.push([0x81,0x82,0x83,0x84,0x90,0xe3][rnd(6)],0x30+rnd(10),0x81+rnd(0x7e),0x30+rnd(10));
  else if(k<7)out.push(0x81+rnd(0x7e),[0x40+rnd(0xbf),0xa1+rnd(0x5e)][rnd(2)]);
  else if(k<8)out.push(0x8e+rnd(2),0xa1+rnd(0x5e),0xa1+rnd(0x5e));
  else if(k<9)out.push(rnd(256));else out.push(rnd(128))}
 if(!rnd(12)&&/UTF/.test(n))out.unshift(...[[0xef,0xbb,0xbf],[0xff,0xfe],[0xfe,0xff],[0xef,0xbb]][rnd(4)]);
 return out}
const dec=[];for(let i=0;i<count;i++){const n=rnd(4)?multi[rnd(multi.length)]:names[rnd(names.length)];const b=bytes(n);let cuts=[];if(rnd(2)){let left=b.length;while(left>0&&cuts.length<5){const c=rnd(Math.min(left,5)+1);cuts.push(c);left-=c}}dec.push([n,b,cuts])}
const hex=a=>Buffer.from(a).toString('hex');
(async()=>{
 const srv=http.createServer((q,r)=>{r.setHeader('Content-Type','text/html; charset='+decodeURIComponent(q.url.slice(1)));const n=decodeURIComponent(q.url.slice(1));let t=Buffer.from('<a id=a></a>');if(/^utf-16/i.test(n)){t=Buffer.from('<a id=a></a>','utf16le');if(/be$/i.test(n))t.swap16()}r.end(t)});await new Promise(r=>srv.listen(0,'127.0.0.1',r));
 const b=await chromium.launch();const p=await b.newPage();
 await p.goto('http://127.0.0.1:'+srv.address().port+'/utf-8');
 const w=await p.evaluate(dec=>dec.map(([n,b,c])=>{const d=new TextDecoder(n);let o='',at=0;for(const k of c){o+=d.decode(new Uint8Array(b.slice(at,at+k)),{stream:true});at+=k}o+=d.decode(new Uint8Array(b.slice(at)));let bad=false;try{new TextDecoder(n,{fatal:true}).decode(new Uint8Array(b))}catch(e){bad=true}return [o,bad]}),dec);
 fs.writeFileSync('dec.in',dec.map(([n,b,c])=>[n,hex(b),c.join(',')].join('\t')).join('\n')+'\n');
 fs.writeFileSync('dec.want',w.map(([o,bad])=>hex(Buffer.from(o))+'\t'+bad).join('\n')+'\n');
 const enc=[],want=[];
 for(const n of names){
  await p.goto('http://127.0.0.1:'+srv.address().port+'/'+n);
  let list=[];
  if(seed==0){for(let c=0x80;c<0x10000;c++)if(c<0xd800||c>0xdfff)list.push(String.fromCharCode(c));for(let i=0;i<40;i++)list.push(String.fromCodePoint(0x10000+rnd(0x100000)))}
  const pool=[...'aB\\~¥‾−'];
  for(let i=0;i<60;i++){let t='';for(let k=rnd(8);k>=0;k--){const z=rnd(8);t+=z<3?pool[rnd(pool.length)]:z<4?String.fromCharCode(0xff61+rnd(63)):z<5?String.fromCharCode(0x3041+rnd(80)):z<6?String.fromCharCode(0x4e00+rnd(0x5000)):z<7?String.fromCharCode(0xac00+rnd(0x2b00)):String.fromCharCode(0x80+rnd(0x500))}list.push(t)}
  const r=await p.evaluate(l=>[document.characterSet,l.map(t=>{a.href='?'+t;return a.search})],list);
  if(r[0]!=n)console.log('charset',n,r[0]);
  list.forEach((t,i)=>{enc.push(n+'\t'+hex(Buffer.from(t)));const q=r[1][i].slice(1).replace(/%26%23(\d+)%3B/g,'&#$1;');const o=[];for(let k=0;k<q.length;k++)if(q[k]=='%'){o.push(parseInt(q.substr(k+1,2),16));k+=2}else o.push(q.charCodeAt(k));want.push(hex(o))});
 }
 fs.writeFileSync('enc.in',enc.join('\n')+'\n');fs.writeFileSync('enc.want',want.join('\n')+'\n');
 await b.close();srv.close();process.exit(0)})();
