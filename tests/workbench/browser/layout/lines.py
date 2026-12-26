# makes tests/browser/pages/js/lines.html and want/js-lines.txt
import subprocess,os,re
os.chdir('/tmp/w/geo')
src=open('fixed2.py').read(); top=src.split("top='''")[1].split("'''")[0]; tail=src.split("tail='''")[1].split("'''")[0]
top=top.replace('Where Chromium puts boxes: blocks, floats, boxes placed by position,\n     flex, grid, tables.','Where lines end, in Chromium: words, spaces, elements with edges,\n     boxes in lines, floats.').replace("made up at random by\n     tests/browser/layouts.js. Letters have no size, so that no font\n     matters.","made up at random.\n     Every letter is six pixels wide.").replace('font: 0/0 sans-serif','font: 10px/20px "Liberation Mono"')
assert 'Where lines end' in top and 'six pixels' in top
D='/tmp/w/psl/tests/browser/pages/js/lines.html'; B='/tmp/w/svg/browser'
def f(n): return [l.strip() for l in open(n+'.txt') if l.strip()]
exec(open('th.py').read().split('def words')[1].join(['def words','']) .split('W=range')[0])
hand=[]
for s in [l.strip() for l in open('th1.txt')]+[l.strip() for l in open('th2.txt')]:
    for w in (18,34,45,60,'min-content','max-content'): hand.append(f'<div style="width:{w}{"" if isinstance(w,str) else "px"}">{words(s)}</div>'.replace('<i>','').replace('</i>',''))
hand=list(dict.fromkeys(hand)); hand=hand[::2]
def rnd(seed,n,x):
    t=subprocess.run(['python3','iw.py',str(seed),'400',x],capture_output=True,text=True).stdout.replace(';font-family:Liberation Mono','').split('\n')
    t=[l for l in t if 60<len(l)<420]; t.sort(key=len); return t[::max(1,len(t)//n)][:n]
def big(n): return [x for x in f(n) if 'img' not in x]
parts=[('places to break',hand),('no break beside a float',big('nw')),('a line that is higher than the room',big('zf2')+big('zf')),
 ('narrowest and widest',big('cw')+big('mw')),('how high an element is',big('cu')+big('cu2')+big('cu3')),
 ('words and edges',rnd(301,70,'')),('with boxes and breaks',rnd(302,60,'ab')),('with floats',rnd(303,50,'f'))]
def write(parts):
    s=top
    for t,c in parts: s+=f'<section title="{t}">\n'+'\n'.join(f'<div>{x}</div>' for x in c)+'\n</section>\n'
    open(D,'w').write(s+tail.replace('1500px','400px'))
NODE="const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:900,height:700}});p.on('console',m=>console.log(m.text()));await p.goto('file://"+D+"');await b.close()})()"
def both():
    a=subprocess.Popen(['node','-e',NODE],stdout=subprocess.PIPE,text=True)
    b=subprocess.run([B,'--console','--page-only','--size','900x700','--dump',D],capture_output=True,text=True,env={**os.environ,'OMG_FONTS':'/tmp/w/psl/tools/draw/fonts'}).stdout.split('<html>')[0]
    return a.communicate()[0].strip().split('\n'),b.strip().split('\n')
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
                if go==0 and lost<12: print(t,x[:200]); print('   ',A[i][:120]); print('   ',O[i][:120])
            i+=1
        new.append((t,keep))
    parts=new; print('left out',lost)
    if not lost: open('/tmp/w/psl/tests/browser/want/js-lines.txt','w').write('\n'.join(A)+'\n'); break
print([(t,len(c)) for t,c in parts],sum(len(c) for t,c in parts),os.path.getsize(D))
