# pages without a doctype made up at random: old.py SEED COUNT [SHOW]; each is a page of its own
import sys,os,random,re,subprocess
seed,count=int(sys.argv[1]),int(sys.argv[2]); show_n=int(sys.argv[3]) if len(sys.argv)>3 else 8
sys.argv=['x','0','0']
exec(open('cut.py').read().replace('\nmain()\n','\n'))
DOC=os.environ.get('DOC','')
PIC='data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7'
R=random.Random(seed)
def st(p,*opts):
    s=[o for o in opts if R.random()<p]; return ' style="'+';'.join(R.choice(o) if isinstance(o,list) else o for o in s)+'"' if s else ''
H=['height:50%','height:100%','height:30','height:auto','height:20px','min-height:50%','height:0']
M=['margin:10px 0','margin-top:5px','margin:0','margin-bottom:12px','margin:-4px 0','margin:7']
EDGE=['border:1px solid','padding:3px','padding-top:2px','padding-bottom:4','border-bottom:2px solid']
L=['line-height:30px','line-height:8px','line-height:1','font-size:20px','font-size:5px','vertical-align:top','vertical-align:middle','vertical-align:5px']
def inline(d):
    o=''
    for _ in range(R.randint(1,3)):
        k=R.random()
        if k<.3: o+=R.choice(['ab','c ','d e',' ',' f'])
        elif k<.5: o+=f'<img src="{PIC}" width={R.choice([10,30])} height={R.choice([5,25])}{st(.2,L)}>'
        elif k<.7 and d>0: o+=f'<{(t:=R.choice(["span","b","font","a"]))}{st(.4,L,["border:1px solid","padding:2px","margin:0 3px"])}>{inline(d-1) if R.random()<.95 else "x"}</{t}>'
        elif k<.8: o+='<br>'
        elif k<.9: o+=f'<div style="display:inline-block;width:20px;{R.choice(["height:10px","height:50%",""])}">{R.choice(["","x"])}</div>'
        else: o+=' '
    return o
def block(d):
    k=R.random()
    if k<.25 or d==0: return f'<{(t:=R.choice(["p","div","h3","div","blockquote","pre"]))}{st(.3,H,M,EDGE,L)}>{inline(1) if R.random()<.8 else ""}</{t}>'
    if k<.45: return f'<div{st(.3,H,M,EDGE,["overflow:hidden","float:left","display:flow-root","display:flex"])}>{blocks(d-1)}</div>'
    if k<.6: return f'<ul{st(.25,H,M,EDGE)}>'+''.join(f'<li{st(.2,H,M,L,["list-style-position:inside","list-style:none"])}>{inline(1) if R.random()<.7 else blocks(d-1)}</li>' for _ in range(R.randint(1,2)))+'</ul>'
    if k<.9:
        at=R.choice(['',' border=1',' cellpadding=0',' width=100',' height=80',' width="50%"'])
        cell=lambda: f'<{(t:=R.choice(["td","td","th"]))}{R.choice(["","",""," width=30"," nowrap"," nowrap width=60"," height=40"," valign=top"])}{st(.15,H,L)}>{blocks(d-1) if R.random()<.6 else inline(1)}</{t}>'
        return f'<table cellspacing=0{at}{st(.1,H,M)}>'+''.join('<tr>'+''.join(cell() for _ in range(R.randint(1,3)))+'</tr>' for _ in range(R.randint(1,2)))+'</table>'
    if k<.95: return f'<form{st(.2,M)}>{inline(1)}</form>'
    return inline(1)
def blocks(d): return R.choice(["","","ab"," "])+''.join(block(d) for _ in range(R.randint(1,2)))
HEADS=DOC+'<html><head><style>body,table{font-family:"Liberation Mono"}body{font-size:10px;line-height:20px}'
TAILS='''<script>const o=[];for(const e of document.querySelectorAll('html,body,body *')){if(e.tagName=='SCRIPT'||e.tagName=='BR')continue;const r=e.getBoundingClientRect();o.push([r.x,r.y,r.width,r.height].map(v=>Math.round(v*10)/10).join(','))}console.log('# 0 '+o.join(' '))</script>'''
def body(): return R.choice(['','','body{margin:0}','body{padding:0 0 5px}','body{border:1px solid}','html{padding:3px}','body{margin:20px 0}','body{height:50%}','html{height:50%}'])+'</style></head><body>'+R.choice(['','\n'])+blocks(2)
def pages(cs,base):
    for i,c in enumerate(cs): open(f'p/{base+i}.html','w').write(HEADS+c+TAILS)
    n=len(cs); step=(n+2)//3
    js=[subprocess.Popen(['node','many.js',str(base+a),str(base+min(n,a+step)-1)],env=dict(os.environ,NODE_PATH=NP)) for a in range(0,n,step)]
    subprocess.run(f"seq {base} {base+n-1} | xargs -P3 -I@ sh -c '{B} --console --page-only --size 900x700 --dump p/@.html 2>&1 | grep -a \"^# \" > p/@.our'",shell=True)
    for j in js: j.wait()
    g=lambda i,x: (open(f'p/{base+i}.{x}').read().split('\n') or [''])[0]
    return [(g(i,'chr'),g(i,'our')) for i in range(n)]
def off(p): return differ(p[0]+' x' if not p[0] else p[0],p[1])
def shrink(c):
    hd,bd=c.split('<body>',1); css=hd.split('</style>')[0]
    for _ in range(12):
        cs=[(css,x) for x in cands(parse(bd))]+([('',bd)] if css else [])
        cs=[x for x in cs if not re.search(r'<table[^>]*>([^<]|<(?!t[rdhbf]|/t))|<tr[^>]*>([^<]|<(?!t[dh]|/t))',x[1])][:40]
        if not cs: break
        r=pages([a+'</style></head><body>'+b for a,b in cs],9000+BASE)
        ok=[x for x,p in zip(cs,r) if off(p)]
        if not ok: break
        css,bd=min(ok,key=lambda x:len(x[0])+len(x[1]))
    c=css+'</style></head><body>'+bd
    return c,pages([c],9000+BASE)[0]
BASE=seed%10*100
if __name__=='__main__':
    cs=[body() for _ in range(count)]
    r=pages(cs,8000+BASE)
    bad=[c for c,p in zip(cs,r) if off(p)]
    print(len(bad),'of',count,'differ')
    import time; T0=time.time()
    for c in sorted(bad,key=len)[:show_n]:
        if time.time()-T0>35: break
        m,p=shrink(c); print(m.replace(PIC,'PIC').replace('</style></head><body>',' | ')); print('   chromium',p[0][4:]); print('   ours    ',p[1][4:])
