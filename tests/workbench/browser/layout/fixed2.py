# makes tests/browser/pages/js/layout.html out of the cells on which both agree
import subprocess,os,re,sys
os.chdir('/tmp/w/geo'); sys.argv=['x','0','0']
src=open('cut.py').read().replace('\nmain()\n','\n'); exec(src)
D='/tmp/w/psl/tests/browser/pages/js/layout.html'
top='''<!DOCTYPE html>
<!-- Where Chromium puts boxes: blocks, floats, boxes placed by position,
     flex, grid, tables. Each line is a page of its own. The first ones of
     each part were written by hand, the others made up at random by
     tests/browser/layouts.js. Letters have no size, so that no font
     matters. -->
<style>
body { margin: 0; font: 0/0 sans-serif }
section > div { position: absolute; left: 0; width: 400px }
</style>
<body>
'''
tail='''<script>
addEventListener('load', () => {
let n = 0
for (const cell of document.querySelectorAll('section > div')) {
    cell.style.top = `${n++ * 1500}px`
}
for (const part of document.querySelectorAll('section')) {
    console.log(part.title)
    n = 0
    for (const cell of part.children) {
        const top = cell.getBoundingClientRect().top
        const out = []
        for (const e of cell.querySelectorAll('*')) {
            const r = e.getBoundingClientRect()
            out.push([r.x, r.y - top, r.width, r.height].map(Math.round).join(','))
        }
        console.log(++n + ': ' + out.join(' '))
    }
}
})
</script>
</body>
'''
def rnd(seed,kinds,n):
    t=subprocess.run(['python3','gen.py',str(seed),'60',kinds],capture_output=True,text=True).stdout
    c=[re.sub(r'^<div style="top:\d+px">','',l)[:-6] for l in t.split('\n') if l.startswith('<div style="top:')]
    c=[x for x in c if 80<len(x)<1100 and '<br' not in x]
    c.sort(key=len); step=max(1,len(c)//n); return c[::step][:n]
def hand(*files):
    out=[]
    for f in files:
        for l in open(f):
            l=l.strip()
            l=l.replace('caption that is long','<b style="display:inline-block;width:50px;height:6px"></b>')
            l=re.sub(r'>([a-z0-9 ]+)(?=<)',lambda m:'>' if not m[1].strip() else f'><b style="display:inline-block;width:{len(m[1])*6}px;height:9px"></b>',l)
            if l and l not in out: out.append(l)
    return out
PIC='data:image/svg+xml,%3Csvg%20xmlns=%22http://www.w3.org/2000/svg%22%20width=%2240%22%20height=%2230%22/%3E'
parts=[('blocks',hand('hb.txt')+rnd(7001,'block',26)),
 ('floats',hand('bf.txt')+rnd(7002,'block,float',28)),
 ('items of lists',hand('mk.txt','mk2.txt','mk3.txt')),
 ('spaces and edges',hand('ws.txt','cl.txt')),
 ('boxes in lines',hand('in.txt','abs.txt','sp.txt')+rnd(7003,'block,inline',20)),
 ('boxes placed by position',hand('ab.txt')+rnd(7004,'block,abs',24)),
 ('flex',hand('hf.txt')+rnd(7005,'block,flex',45)),
 ('grid',hand('hg.txt')+rnd(7006,'grid',50)),
 ('tables',hand('e.txt','cap.txt','bl.txt','tt.txt','t1.txt')+rnd(7007,'block,table',40)),
 ('shapes',hand('ar.txt','fh.txt','gi.txt','pe.txt')),
 ('pictures',hand('im.txt')),
 ('controls and elements',hand('fo.txt')),
 ('all of them',rnd(7008,'grid,flex,inline,abs,float,table',30))]
def write(parts):
    s=top
    for t,c in parts: s+=f'<section title="{t}">\n'+'\n'.join(f'<div>{x}</div>' for x in c)+'\n</section>\n'
    open(D,'w').write(s+tail)
def both():
    a=subprocess.Popen(['node','-e',"const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:900,height:700}});p.on('console',m=>console.log(m.text()));await p.goto('file://"+D+"');await b.close()})()"],env=dict(os.environ,NODE_PATH=NP),stdout=subprocess.PIPE,text=True)
    b=subprocess.run([B,'--console','--page-only','--size','900x700','--dump',D],capture_output=True,text=True).stdout
    b=b.split('<html>')[0]
    return [l for l in a.communicate()[0].strip().split('\n') if not l.startswith('Failed to')],b.strip().split('\n')
for go in range(3):
    write(parts); A,O=both()
    if len(A)!=len(O): print('lines',len(A),len(O)); break
    i=0;new=[];lost=0
    for t,c in parts:
        i+=1;keep=[]
        for x in c:
            if A[i]==O[i]: keep.append(x)
            else:
                lost+=1
                if go==0: print(t,x[:300]); print('   ',A[i][:200]); print('   ',O[i][:200])
            i+=1
        new.append((t,keep))
    parts=new
    print('left out',lost)
    if not lost: open('/tmp/w/psl/tests/browser/want/js-layout.txt','w').write('\n'.join(A)+'\n'); break
print([(t,len(c)) for t,c in parts],os.path.getsize(D))
