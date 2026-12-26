# th.py < strings: for widths 5..150, on which line each element stands (Chromium, then ours); P(l,r) is an element with those edges
import sys,re,subprocess,os
S=[l.strip() for l in sys.stdin if l.strip()]
def html(s):
    s=re.sub(r'\[(\d+),(\d+)',r'<u style="padding:0 \2px 0 \1px">',s).replace(']','</u>')
    return re.sub(r'(?<![\w="])([a-z]{1,4})(?![\w"=:]|-)',lambda m:m[0],s)
def words(s):
    out='';i=0
    for m in re.finditer(r'\[\d+,\d+|\]|#|\s|[a-z]+|\{|\}|~',s):
        t=m[0]
        if t[0]=='[': a,b=t[1:].split(','); out+=f'<u style="padding:0 {b}px 0 {a}px">'
        elif t==']': out+='</u>'
        elif t=='{': out+='<u style="white-space:nowrap">'
        elif t=='}': out+='</u>'
        elif t=='#': out+='<s style="display:inline-block;width:12px;height:3px"></s>'
        elif t==' ': out+=' '
        elif t=='~': out+='<br>'
        else: out+=f'<i>{t}</i>'
    return out
W=range(5,150)
h='<!DOCTYPE html><style>*{margin:0}div{font:10px/20px Liberation Mono}</style>'
for s in S:
    for w in W: h+=f'<div style="width:{w}px">{words(s)}</div>'
    h+=f'<div style="width:min-content" class=m>{words(s)}</div><div style="width:max-content" class=m>{words(s)}</div>'
h+='''<script>onload=()=>{for(const d of document.querySelectorAll('div')){const t=d.getBoundingClientRect();if(d.className){console.log(Math.round(t.width));continue}
let o='';for(const e of d.children){} for(const e of d.querySelectorAll('*')){const r=e.getBoundingClientRect();const a=Math.floor((r.top-t.top)/20),b=Math.floor((r.bottom-t.top)/20);o+=a==b?a:a+'-'+b;o+=' '}console.log(o)}}</script>'''
open('/tmp/w/geo/th.html','w').write(h)
subprocess.run(['bash','both.sh','/tmp/w/geo/th.html'],stdout=subprocess.DEVNULL)
A,B=[open(f).read().strip().split('\n') for f in ('both.a','both.b')]
n=len(W)+2
def runs(L):
    o=[];p=None
    for w,x in zip(W,L):
        if x!=p: o.append(f'{w}:{x.strip()}'); p=x
    return ' | '.join(o)+f' min {L[-2]} max {L[-1]}'
for i,s in enumerate(S):
    a,b=runs(A[i*n:i*n+n]),runs(B[i*n:i*n+n])
    print(s); print('   C',a); print('   =' if a==b else '   O '+b)
