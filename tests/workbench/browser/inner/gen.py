import sys
seed,count,mode=sys.argv[1],sys.argv[2],sys.argv[3]
print('''<!doctype html><meta charset=utf-8><style>.b::before{content:"x"}.c::after{content:" y "}.e::before{content:""}.k::before{content:"x";display:block}</style><body><div id=d></div><script>
const SEED=%s,COUNT=%s,MODE='%s';
let state=0;function rnd(){state=state+0x6D2B79F5|0;let t=Math.imul(state^state>>>15,1|state);t=t+Math.imul(t^t>>>7,61|t)^t;return ((t^t>>>14)>>>0)/4294967296}
const R=n=>Math.floor(rnd()*n),P=a=>a[R(a.length)];
const T=['a','b ',' c',' ','  ','\\n','d\\ne',' f  g ','h\\n\\n i','\\t','j\\u00a0','ß ','\\u200b','x-y','1','\\n\\n','q\\n',''];
const text=()=>P(T)+(rnd()<.3?P(T):'');
const I=['b','i','span','a','em','label','font','x-y','u','q'],B=['div','p','div','h1','ul','li','section','center','blockquote','article','dl','dt','dd','pre'],O=['button','img','input','br','br','wbr','hr','select','textarea','svg','table','table','details','fieldset','script','template','iframe','noscript'];
const D=['inline','block','inline-block','flex','inline-flex','grid','table','inline-table','list-item','flow-root','none','contents','table-cell','table-row','table-row-group','table-caption'];
const S=[()=>'display:'+P(MODE=='tables'?D:D.slice(0,12)),()=>'float:left',()=>'position:'+P(['absolute','fixed','relative','sticky']),()=>'visibility:'+P(['hidden','visible','collapse']),()=>'white-space:'+P(['pre','pre-wrap','pre-line','nowrap','normal','break-spaces']),()=>'text-transform:'+P(['uppercase','lowercase','capitalize','none'])];
function attrs(){let o='';if(rnd()<(MODE=='plain'?0:.4)){const l=[];for(let n=1+R(2);n>0;n--)l.push(P(S)());o+=' style="'+l.join(';')+'"'}if(rnd()<.05)o+=' hidden';if(MODE!='plain'&&rnd()<.08)o+=' class='+P(['b','c','k']);if(rnd()<.05)o+=' lang='+P(['tr','el','nl','en']);return o}
const cell=d=>'<'+P(['td','td','th'])+attrs()+'>'+kids(d+1);
const row=d=>'<tr'+attrs()+'>'+(rnd()<.2?text().replace(/\\S/g,''):'')+Array.from({length:R(4)},()=>cell(d)).join(rnd()<.5?' ':'');
const sec=d=>'<'+P(['tbody','tbody','thead','tfoot'])+attrs()+'>'+Array.from({length:R(4)},()=>row(d)).join('\\n');
function special(d){const t=P(O);if(t=='table')return '<table'+attrs()+'>'+(rnd()<.2?'<caption'+attrs()+'>'+kids(d+1)+'</caption>':'')+(rnd()<.2?'<col>':'')+Array.from({length:1+R(3)},()=>sec(d)).join(' ')+'</table>';
 if(t=='select')return '<select'+attrs()+'>'+P(['','<option> a  b','<option>a<option>b','<optgroup label=l><option>q </optgroup><option>z'])+'</select>';
 if(t=='details')return '<details'+P(['',' open'])+attrs()+'>'+P(['','<summary'+attrs()+'>'+kids(d+1)+'</summary>'])+kids(d+1)+'</details>';
 if(t=='svg')return '<svg'+attrs()+'>'+P(['','<text x=1> a  b </text>','<g><text>q</text><text> </text></g>'])+'</svg>';
 if(t=='textarea')return '<textarea'+attrs()+'>zz</textarea>';if(t=='script')return '<script type=x>1<\\/script>';if(t=='template')return '<template>t</template>';if(t=='iframe')return '<iframe></iframe>';if(t=='noscript')return '<noscript>n</noscript>';
 if(['img','input','br','wbr','hr'].includes(t))return '<'+t+attrs()+'>';return '<'+t+attrs()+'>'+kids(d+1)+'</'+t+'>'}
function kids(d){let o='';for(let n=d>4?1:R(5);n>0;n--){const r=rnd();if(r<.45||d>4)o+=text();else if(r<.7){const t=P(I);o+='<'+t+(t=='q'?attrs().replace(/ class=./,''):attrs())+'>'+kids(d+1)+'</'+t+'>'}else if(r<.87){const t=P(B);o+='<'+t+attrs()+'>'+kids(d+1)+'</'+t+'>'}else if(r<.89)o+='<!-- c -->';else o+=special(d)}return o}
const d=document.getElementById('d');
let i=0;(function go(){const t0=Date.now();while(i<COUNT&&Date.now()-t0<100){i++;state=SEED*100003+i*7;const h=kids(0);d.innerHTML=h;
 const l=[d,...d.querySelectorAll('*')].filter(e=>!['OPTION','OPTGROUP'].includes(e.tagName)&&e.innerText!==undefined&&!e.closest('svg'));
 console.log(i,JSON.stringify(h));l.forEach((e,k)=>console.log('  ',i,k,e.tagName,JSON.stringify(e.innerText)))}
if(i<COUNT)setTimeout(go,0);else console.log('end')})()
</script>'''%(seed,count,mode))
