# pile.py SEED CELLS [SHOW]: random piles of boxes; what is on top at each place, Chromium beside ours; made as small as possible
import random,sys,subprocess,re
import os; D=os.environ.get('DIR','/tmp/w/geo')
R=random.Random(int(sys.argv[1])); N=int(sys.argv[2])
def style(depth):
    s=[]
    p=R.choice(['','','','position:relative','position:relative','position:absolute','position:absolute','float:left','display:flex','display:inline-block','position:sticky'])
    s.append(p)
    if p.startswith('position') and p!='position:sticky' and R.random()<.7: s+=['left:%dpx'%R.choice([-10,0,5,15,25]),'top:%dpx'%R.choice([-10,0,5,15,25])]
    if R.random()<.35: s.append('z-index:%d'%R.choice([-1,-1,0,1,1,2]))
    if R.random()<.18: s.append(R.choice(['overflow:hidden','overflow:hidden','overflow-x:clip','overflow:clip','contain:paint']))
    if R.random()<.2: s.append(R.choice(['opacity:.6','transform:translate(6px,4px)','filter:blur(0)','isolation:isolate','will-change:transform','will-change:opacity','clip-path:inset(4px)','clip-path:polygon(0 0,40px 0,0 40px)','transform:scale(-1,1)','mask-image:linear-gradient(red,red)','perspective:9px','mix-blend-mode:normal','contain:layout','will-change:z-index']))
    if R.random()<.08: s.append(R.choice(['pointer-events:none','pointer-events:auto','visibility:hidden','visibility:visible']))
    if R.random()<.15: s+=['margin-top:%dpx'%R.choice([-10,3]),'margin-left:%dpx'%R.choice([-10,3])]
    s+=['width:%dpx'%R.choice([20,30,45,60]),'height:%dpx'%R.choice([15,30,45,60])]
    return [x for x in s if x]
def node(depth):
    return (style(depth),[node(depth+1) for _ in range(R.choice([0,1,1,2,2,3]))] if depth<4 else [])
def show(t,c=[0],col=True):
    c[0]+=1; return '<div id=i%d style="%s">'%(c[0],';'.join(t[0]))+''.join(show(k,c) for k in t[1])+'</div>'
def cell(ts): return ''.join(show(t,c) for c in [[0]] for t in ts)
def run(cells):
    html='<!DOCTYPE html><style>body{margin:0;font:0/0 a}.c{position:absolute;width:100px;height:100px;overflow:hidden;isolation:isolate}</style>'
    for i,c in enumerate(cells): html+='<div class=c id=c style="left:%dpx;top:%dpx">%s</div>\n'%(i%8*110,i//8*110,cell(c))
    html+='<script>onload=()=>{let i=0;for(const c of document.querySelectorAll(".c")){const o=[];for(let y=2;y<100;y+=7)for(let x=2;x<100;x+=7){const e=document.elementFromPoint(i%8*110+x,(i>>3)*110+y);o.push(e?e.id:"-")}console.log(i+": "+o.join(" "));i++}}</script>'
    html=html.replace('elementFromPoint(i%8*110+x,(i>>3)*110+y)','elementFromPoint(i%8*110+x,(i>>3)*110+y-scrollY)').replace('const o=[];','const o=[];scrollTo(0,(i>>3)*110);')
    open(D+'/pile.html','w').write(html)
    subprocess.run(['bash','/tmp/w/geo/both.sh',D+'/pile.html'],stdout=subprocess.DEVNULL)
    a=open(D+'/both.a').read().split('\n'); b=open(D+'/both.b').read().split('\n')
    if len(b)<len(cells): print('OURS FAILED',b[:3]); sys.exit()
    return [a[i]!=b[i] for i in range(len(cells))]
def smaller(ts):
    out=[]
    def walk(kids,put):
        for i,(st,ks) in enumerate(kids):
            out.append(put(kids[:i]+kids[i+1:]))
            if ks: out.append(put(kids[:i]+ks+kids[i+1:]))
            for j in range(len(st)): out.append(put(kids[:i]+[(st[:j]+st[j+1:],ks)]+kids[i+1:]))
            walk(ks,lambda new,i=i,st=st: put(kids[:i]+[(st,new)]+kids[i+1:]))
    walk(ts,lambda x:x)
    return out
cells=[[node(1) for _ in range(R.choice([2,3,3]))] for _ in range(N)]
bad=[c for c,d in zip(cells,run(cells)) if d]
print(len(bad),'of',N,'differ')
bad.sort(key=lambda c:len(cell(c)))
for c in bad[:int(sys.argv[3]) if len(sys.argv)>3 else 3]:
    while True:
        more=smaller(c)[:240]
        if not more: break
        ok=[m for m,d in zip(more,run(more)) if d]
        if not ok: break
        c=min(ok,key=lambda m:len(cell(m)))
    run([c]); print(cell(c))
    a=open(D+'/both.a').read().split(' ')[1:]; b=open(D+'/both.b').read().split(' ')[1:]
    print('   ',sorted({(k%14*7+2,k//14*7+2,x.strip(),y.strip()) for k,(x,y) in enumerate(zip(a,b)) if x!=y})[:3])
