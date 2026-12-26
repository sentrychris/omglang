// gen.js SEED COUNT KIND OUT: HTML in disorder
const fs=require('fs'); let s=+process.argv[2]*7919;const R=n=>{s=(s+0x6D2B79F5)|0;let t=Math.imul(s^s>>>15,1|s);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)%n}; const P=a=>a[R(a.length)];
const kinds={
 look:'a b i font nobr big code em s small strike strong tt u span p div li ul h1 h2 table tr td button address blockquote'.split(' '),
 table:'table tbody thead tfoot tr td th caption colgroup col b a p div form input select option script style template font tr td table hr br span'.split(' '),
 select:'select option optgroup hr input button textarea div p b span table tr td template script datalist keygen a svg img select option optgroup'.split(' '),
 drawn:'svg math mi mo mn ms mtext annotation-xml desc title foreignObject g path p div b span table tr td font mglyph malignmark script style a br ul li mi svg math'.split(' '),
 page:'html head body title meta link base style noscript template script frameset frame noframes p div br b table form ul li dl dt dd pre listing textarea'.split(' '),
 all:'a abbr address applet area article b base big blockquote body br button caption center code col colgroup dd details dialog div dl dt em embed fieldset figcaption figure font footer form frame frameset h1 h2 h3 h6 head header hr html i iframe image img input keygen li link listing main marquee math menu meta nav nobr noembed noframes noscript object ol optgroup option p param plaintext pre ruby rb rt rtc rp s script section select small source span strike strong style sub sup svg table tbody td template textarea tfoot th thead title tr track tt u ul var wbr xmp mi mtext foreignObject desc'.split(' ')};
const names=Object.keys(kinds);
function attrs(){ if(R(6))return ''; return P([' class=x',' id="a b"',' type=hidden',' type=text',' color=red',' encoding="text/html"',' encoding=application/xhtml+xml',' a=1 a=2',' x',' x=',' x="&amp;&lt"',' x=&ampy',' =x',' "',' x=\'<b>\'','/ x',' x/y','  size=1 '])}
function text(){ return P(['x','y ',' ','\n',' z','a b','&amp;','&lt','&notit;','&#x41;','\0','1 < 2','< ','</ >','</>','<!-- c -->','<!-->','<!--a--!>','<!--a','<![CDATA[x]]>','<![CDATA[ ]]>','<?a b?>','<!x>','&nbsp;','\n\n','-->','<!doctype html>','<','&','&#13;','\r\n','<!--a-- >b-->'])}
function one(){ const k=process.argv[4]=='any'?P(names):process.argv[4]; const n=2+R(R(3)?9:22); let o=''; const tags=R(4)?kinds[k]:kinds[P(names)]; const seen=[];
 for(let i=0;i<n;i++){ const r=R(10); if(r<5){const t=P(tags); seen.push(t); o+='<'+(R(20)?t:t.toUpperCase())+attrs()+(R(12)?'':'/')+'>'} else if(r<8){o+='</'+(R(3)&&seen.length?P(seen):P(tags))+(R(20)?'':' x')+'>'} else o+=text(); }
 if(!R(20))o+=P(['<','</','<a','<a x','<!','<!-','<!--','&am','</p','<!--x-','<!--x--','<!--x--!','<?','<?a','<!doctype']);
 return o}
const ctx=['','','','','','div','table','tr','td','tbody','select','svg svg','svg path','svg desc','svg foreignObject','math math','math mi','math annotation-xml','template','caption','colgroup','html','body','head','frameset','option','p','a','form','button','pre','noscript','textarea','title','script','style','plaintext'];
const L=[]; for(let i=0;i<+process.argv[3];i++){ const f=P(ctx); let d=one(); if(!process.argv[6])d=d.replaceAll('\0',''); if(!f&&R(3))d='<!DOCTYPE html>'+d; L.push({d,f,x:'',s:2,n:'seed '+process.argv[2]+' '+i}); }
fs.writeFileSync(process.argv[5],JSON.stringify(L));
