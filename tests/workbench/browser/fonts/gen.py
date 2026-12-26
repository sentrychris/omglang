# gen.py SEED COUNT: a page with random @font-face rules, prints how wide and high each text is
import random,sys,base64
R=random.Random(int(sys.argv[1])); n=int(sys.argv[2])
F={f'w{k}':0 for k in range(4,16)}; F.update(greek=0,cyr=0,tall=0,var=0)
used=set()
def data(k): used.add(k); return f'@@{k}@@'
W=['100','200','300','400','500','600','700','800','900','normal','bold','350','450','550','650','1000','1']
WS=['1 50','100','200 300','350','','400','normal','500 550','600','700','bold','900 750','1000']
SS=['','','','normal','italic','oblique','oblique 20deg 40deg','oblique 5deg 10deg','oblique -10deg','oblique -30deg -20deg','italic']
TS=['','','','normal','condensed','60% 50%','90%','110% 130%','ultra-expanded','semi-condensed']
def weight(): v=R.choice(WS); return v and 'font-weight:'+v+';'
def style(): v=R.choice(SS); return v and 'font-style:'+v+';'
def stretch(): v=R.choice(TS); return v and 'font-stretch:'+v+';'
T=['normal','condensed','expanded','semi-condensed','ultra-expanded','75%','110%','90%','50%','200%','130%']
U=['U+0-7F','U+61-7A','U+20-60, U+C0-FF','U+E?','U+370-3FF','u+400-4ff','U+61','U+62-64,U+E9','U+0-10FFFF','U+20','U+??']
def urange():
    r=R.random(); return '' if r<.6 else 'unicode-range:'+R.choice(U)+';'
def srcs():
    k=R.choice(['w%d'%R.randrange(4,16)]*8+['greek','cyr','tall','var'])
    r=R.random(); s=f'url({data(k)})'
    if r<.7: return s
    return R.choice([f'url({data(k)}) format("truetype")',f'url(nix.eot) format("embedded-opentype"), {s}',f'url(data:font/ttf,nonsense), {s}',f'local("No Such Font"), {s}',f'local("Liberation Serif"), {s}',f'{s} format(woff2)',f'{s} format("svg"), url({data("w7")})', f'{s} format("truetype-variations")',f'url(data:,x)'])
def extra():
    r=R.random()
    if r<.8: return ''
    return R.choice(['size-adjust:150%;','size-adjust:50%;','ascent-override:120%;','descent-override:60%;','line-gap-override:50%;','ascent-override:100%;descent-override:0%;line-gap-override:0%;','size-adjust:-5%;','font-display:swap;','font-variation-settings:"wght" 700;'])
css=[];body=[]
for i in range(n):
    for j in range(R.choice([1,1,2,3,4,6])):
        parts=[f'font-family:{R.choice([f"F{i}",f"f{i}",chr(39)+f"F{i}"+chr(39)])};',f'src:{srcs()};',weight(),style(),stretch(),urange(),extra()]
        R.shuffle(parts); css.append('@font-face{'+''.join(parts)+'}')
    for j in range(4):
        fam=[f'F{i}']
        if R.random()<.3: fam.append(f'F{R.randrange(n)}')
        if R.random()<.3: fam.insert(0,R.choice(['NoSuch','"Liberation Mono"']))
        fam.append(R.choice(['"Liberation Mono"']))
        st='font-family:'+','.join(fam)+';'
        if R.random()<.7: st+='font-weight:'+R.choice(W)+';'
        if R.random()<.4: st+='font-style:'+R.choice(['italic','oblique','normal','italic','oblique 10deg','oblique 25deg','oblique -10deg'] )+';'
        if R.random()<.3: st+='font-stretch:'+R.choice(T)+';'
        st+='font-size:%dpx;'%R.choice([20,20,20,10,40,30])
        if R.random()<.1: st+='font-variation-settings:'+R.choice(['"wght" 800','"wdth" 200','"wght" 100, "wdth" 150','"none" 3'])+';'
        if R.random()<.1: st+='line-height:'+R.choice(['30px','1.5','1'])+';'
        t=''.join(R.choice(['a','b','é','α','я',' ','Z']) for k in range(R.choice([1,1,2,5]))).strip() or 'a'
        body.append(f"<div><span style='{st}'>{t}</span></div>")
import re
c='\n'.join(css)
for k in used: c=c.replace(f'@@{k}@@','data:font/ttf;base64,'+base64.b64encode(open(f'/tmp/w/ft/f/{k}.ttf','rb').read()).decode())
print('<!DOCTYPE html><meta charset=utf-8><style>body{margin:0;font:20px/normal Liberation Mono}div{white-space:nowrap}\n'+c+'\n</style>\n'+'\n'.join(body)+'''
<script>
function show(){ var out=[]; document.querySelectorAll("span").forEach((s,i)=>out.push(i+" "+Math.round(s.getBoundingClientRect().width)+" "+s.offsetHeight+" "+s.parentNode.offsetHeight)); console.log(out.join("\\n")) }
onload=()=>document.fonts.ready.then(()=>setTimeout(show,60))
</script>''')
