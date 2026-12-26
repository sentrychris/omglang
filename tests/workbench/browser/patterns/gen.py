# gen.py NAME SEED COUNT MODE: a page with random patterns; the same in both browsers
import sys
name,seed,count,mode=sys.argv[1:5]
open(f'/tmp/w/rx/{name}.html','w').write('''<!doctype html><meta charset=utf-8><script>
let s=0;const SEED=%s,COUNT=%s,MODE='%s';
function rnd(){s|=0;s=s+0x6D2B79F5|0;let t=Math.imul(s^s>>>15,1|s);t=t+Math.imul(t^t>>>7,61|t)^t;return ((t^t>>>14)>>>0)/4294967296}
const R=n=>Math.floor(rnd()*n),P=a=>a[R(a.length)];
let F='',depth=0,groups=0,names=[];
const uni=()=>F.includes('u')||F.includes('v');
const LET=['a','b','c','A','B','k','K','s','S','1','_','-',' ','\\n','ß','é','É','\\u212a','\\u017f','ı','İ','Ω','ω','Ω','ς','σ','Σ','ǆ','ǅ','Ǆ'];
const AST=['😀','𐐀','𐐨','😎','🇩','🇪'];
function ch(){let x=P(rnd()<.6?LET.slice(0,9):LET);if(uni()&&rnd()<.1)x=P(AST);return x}
function lit(){const c=ch(),n=c.codePointAt(0);const r=rnd();
 if(c=='-')return uni()?'-':P(['-','\\\\-']);if(c=='\\n')return P(['\\\\n','\\\\x0a','\\\\cJ','\\\\u000a']);
 if(r<.05&&n<256)return '\\\\x'+n.toString(16).padStart(2,'0');if(r<.1&&n<65536)return '\\\\u'+n.toString(16).padStart(4,'0');if(r<.13&&uni())return '\\\\u{'+n.toString(16)+'}';
 if(r<.15&&n>65535)return '\\\\u'+(0xd800+(n-65536>>10)).toString(16)+'\\\\u'+(0xdc00+(n-65536&1023)).toString(16);return c}
function prop(){return '\\\\'+P(['p','P'])+'{'+P(['L','Lu','Ll','Script=Greek','scx=Latin','ASCII','Any','Alphabetic','N','Emoji','White_Space','Uppercase'])+'}'}
function esc(){const r=rnd();if(uni()&&r<.3)return prop();return '\\\\'+P(['d','D','w','W','s','S'])}
function cls(){if(F.includes('v')&&rnd()<.6)return vcls(0);let o='['+(rnd()<.3?'^':'');const n=R(4);
 for(let i=0;i<n;i++){const r=rnd();if(r<.25)o+=esc();else if(r<.5){let a=ch(),b=ch();if(a=='\\n'||b=='\\n'||a=='-'||b=='-'){o+='\\\\n';continue}if(a.codePointAt(0)>b.codePointAt(0))[a,b]=[b,a];o+=a+'-'+b}else if(r<.55)o+='\\\\b';else o+=lit()}return o+']'}
function vop(d){const r=rnd();if(r<.25&&d<3)return vcls(d+1);if(r<.4){const n=1+R(3),l=[];for(let i=0;i<n;i++){let t='';for(let k=R(4);k>0;k--){const c=ch();t+=c=='-'?'\\\\-':c}l.push(t)}return '\\\\q{'+l.join('|')+'}'}if(r<.55)return esc();if(r<.58)return '\\\\p{'+P(['RGI_Emoji','Emoji_Keycap_Sequence','RGI_Emoji_Flag_Sequence'])+'}';const c=ch();return c=='-'?'\\\\-':c}
function vcls(d){let o='['+(rnd()<.2?'^':'');const k=R(3),n=1+R(3);const sep=['','&&','--'][k];const l=[];for(let i=0;i<n;i++){if(k==0&&rnd()<.3){let a=ch(),b=ch();if(a.codePointAt(0)>b.codePointAt(0))[a,b]=[b,a];if(a!='-'&&b!='-'){l.push(a+'-'+b);continue}}l.push(vop(d))}return o+l.join(sep)+']'}
function quant(){const r=rnd();if(r<.55)return '';let q=P(['*','+','?','{2}','{1,2}','{0,1}','{2,}','{0}','{1,3}','{0,2}']);if(rnd()<.35)q+='?';return q}
function atom(){const r=rnd();
 if(r<.4)return lit();if(r<.46)return '.';if(r<.53)return esc();if(r<.63)return cls();
 if(depth>3)return lit();depth++;let o;
 if(r<.76){groups++;o='('+alt()+')'}else if(r<.82)o='(?:'+alt()+')';else if(r<.85){const n='n'+R(4);names.push(n);groups++;o='(?<'+n+'>'+alt()+')'}
 else if(r<.88)o='('+P(['?=','?!'])+alt()+')';else if(r<.93)o='('+P(['?<=','?<!'])+alt()+')';
 else if(r<.95)o='(?'+P(['i','-i','s','m','im-s','s-i'])+':'+alt()+')';
 else if(r<.98)o='\\\\'+(1+R(groups+1));else o=names.length?'\\\\k<'+P(names)+'>':'x';
 depth--;return o}
function seq(){let o='';const n=rnd()<.05?0:1+R(4);for(let i=0;i<n;i++){const r=rnd();if(r<.05)o+='^';else if(r<.1)o+='$';else if(r<.15)o+=P(['\\\\b','\\\\B']);else{const a=atom();o+=a+(/^\\(\\?(<[=!]|[=!])/.test(a)&&(uni()||a[2]=='<')?'':quant())}}return o}
function alt(){let o=seq();while(rnd()<.2)o+='|'+seq();return o}
const TOK=['a','b','1','0','8','(',')','(?:','(?=','(?!','(?<=','(?<!','(?<a>','(?<b>','[','[^',']','{','}','{1}','{1,2}','{2,1}','{1,','{,1}','*','+','?','*?','|','^','$','.','\\\\','\\\\d','\\\\w','\\\\b','\\\\B','\\\\1','\\\\2','\\\\0','\\\\8','\\\\01','\\\\k<a>','\\\\k','\\\\c','\\\\cA','\\\\c1','\\\\x','\\\\x4','\\\\x41','\\\\u','\\\\u0061','\\\\u{61}','\\\\u{','\\\\p{L}','\\\\p','\\\\p{Foo}','\\\\-','-','&&','--','&','\\\\q{ab|c}','\\\\q','/','\\\\/','=','!','<','>',':','(?i:','(?i-s:','(?-:','(?','\\\\_','_',',','\\\\n','~~'];
function soup(){let o='';for(let n=1+R(7);n>0;n--)o+=P(TOK);return o}
function text(){let o='';for(let n=R(12);n>0;n--){o+=rnd()<.8?P(LET.slice(0,rnd()<.7?9:30)):uni()?P(AST):'b'}return o}
const at=(t,i)=>[...t.slice(0,i)].length;function show(m,t){return m?JSON.stringify([at(t,m.index),[...m].map(x=>x===undefined?0:x),m.groups?Object.entries(m.groups).map(([k,v])=>k+'='+v):0]):'-'}
let i=0;function go(){const t0=Date.now();while(i<COUNT&&Date.now()-t0<200){i++;s=SEED*100003+i*7+R(5);
 F=P(['','','i','i','u','iu','v','iv','m','im','s','ims','mu','isu','dv']);depth=0;groups=0;names=[];const src=MODE=='soup'?soup():alt();
 let out;try{const re=new RegExp(src,F);out='';for(let k=0;k<4;k++){const t=MODE=='soup'&&rnd()<.5?src:text();out+=show(re.exec(t),t);if(k==0)out+=JSON.stringify(t.replace(new RegExp(src,F+'g'),'<$&$1>'));if(k==1)out+=JSON.stringify(t.split(re).slice(0,9));if(k==2&&!(t.codePointAt(0)>65535)){const y=new RegExp(src,F+'gy');y.lastIndex=1;y.test(t);out+=at(t,y.lastIndex)}}}catch(e){out=e.message}
 console.log(i+' /'+src.replace(/\\n/g,'\\\\n')+'/'+F+' '+out)}
if(i<COUNT)setTimeout(go,0);else console.log('end')}
go()</script>'''%(seed,count,mode))
