import os,glob,subprocess,re,sys,collections
R='/tmp/roms/gbbundle'; O=os.environ.get('GBT_OUT','/tmp/w/gb')+'/out'; os.makedirs(O,exist_ok=True)
B=sys.argv[1]
jobs=[]
def add(path,frames,dmg,kind,png=None,keys=''):
    k=len(jobs); jobs.append(dict(path=path,frames=frames,dmg=dmg,kind=kind,png=png,keys=keys,ppm=f'{O}/{k}.ppm' if png else ''))
def shot(d,rom,png,f,dmg,kind,keys=''):
    if os.path.exists(R+'/'+d+'/'+png): add(R+'/'+d+'/'+rom,f,dmg,kind,R+'/'+d+'/'+png,keys)
for p in sorted(glob.glob(R+'/mooneye-test-suite/**/*.gb',recursive=True)):
    n=os.path.basename(p)
    if 'manual-only' in p or 'utils' in p or 'madness' in p: continue
    if re.search(r'-(dmg0|mgb|sgb|sgb2|S|cgb0|A)\.gb$',n) : continue     # other models only
    cgb=bool(re.search(r'-(cgb\w*|C)\.gb$',n)) or '/misc/' in p
    if not cgb: add(p,900,1,'mooneye-dmg')
    if (cgb or not re.search(r'-(dmg\w*|G|GS|S|sgb|dmgABC\w*)\.gb$',n)) and not re.search('cgb0',n): add(p,900,2,'mooneye-cgb')
for p in sorted(glob.glob(R+'/same-suite/**/*.gb*',recursive=True)): add(p,300,0,'same-suite')
for p in sorted(glob.glob(R+'/gbmicrotest/*.gb')): add(p,30,1,'gbmicrotest')
for p in sorted(glob.glob(R+'/age-test-roms/**/*.gb',recursive=True)):
    n=os.path.basename(p)[:-3]
    if 'ncm' in n: continue
    d=os.path.relpath(os.path.dirname(p),R)
    sh=[x for x in glob.glob(p[:-3]+'*.png')]
    if sh:
        for x in sh:
            m=os.path.basename(x)
            if 'ncm' in m: continue
            if 'dmg' in m: shot(d,n+'.gb',m,60,1,'age-shot')
            elif 'cgb' in m and 'cgbE' not in m and 'cgbDE' not in m: shot(d,n+'.gb',m,60,0,'age-shot')
        continue
    if 'dmgC' in n: add(p,300,1,'age-dmg')
    if 'cgb' in n and 'cgbE' not in n: add(p,300,0,'age-cgb')
def b(n,f): add(R+'/blargg/'+n,f,0,'blargg')
for d,f in (('cpu_instrs/individual',2000),('mem_timing/individual',300),('mem_timing-2/rom_singles',400),('dmg_sound/rom_singles',1500),('cgb_sound/rom_singles',1500),('oam_bug/rom_singles',1500)):
    for p in sorted(glob.glob(R+'/blargg/'+d+'/*.gb')): add(p,f,1 if 'dmg_' in d or 'oam_' in d else 0,'blargg-'+d.split('/')[0])
for n,f in (('halt_bug.gb',300),('instr_timing/instr_timing.gb',300),('interrupt_time/interrupt_time.gb',300)):
    if os.path.exists(R+'/blargg/'+n): b(n,f)
shot('dmg-acid2','dmg-acid2.gb','dmg-acid2-dmg.png',60,1,'acid'); shot('cgb-acid2','cgb-acid2.gbc','cgb-acid2.png',60,0,'acid'); shot('cgb-acid-hell','cgb-acid-hell.gbc','cgb-acid-hell.png',60,0,'acid')
for p in sorted(glob.glob(R+'/mealybug-tearoom-tests/ppu/*.gb')):
    n=os.path.basename(p)[:-3]
    shot('mealybug-tearoom-tests/ppu',n+'.gb',n+'_dmg_blob.png',60,1,'mealybug-dmg')
    if open(p,'rb').read(0x144)[0x143]&0x80: shot('mealybug-tearoom-tests/ppu',n+'.gb',n+'_cgb_c.png',60,0,'mealybug-cgb')
shot('mbc3-tester','mbc3-tester.gb','mbc3-tester-dmg.png',200,1,'mbc3')
for k,(t,f) in enumerate((('basic-tests',1100),('range-tests',800),('sub-second-writes',1900))): shot('rtc3test','rtc3test.gb','rtc3test-%s-dmg.png'%t,f,1,'rtc3','D'*k+'A')
shot('bully','bully.gb','bully.png',200,1,'bully'); shot('strikethrough','strikethrough.gb','strikethrough-dmg.png',60,1,'strikethrough')
for t in ('lycscx','lycscy'): shot('scribbltests/'+t,t+'.gb',t+'-cgb-dmg.png',60,1,'scribbltests')
for p in glob.glob(R+'/turtle-tests/*/*.gb'): n=os.path.basename(p)[:-3]; d=os.path.relpath(os.path.dirname(p),R); shot(d,n+'.gb',n+'.png',60,1,'turtle')
shot('little-things-gb','firstwhite.gb','firstwhite-dmg-cgb.png',60,1,'little'); shot('little-things-gb','tellinglys.gb','tellinglys-dmg.png',60,1,'little')
src=open('/tmp/w/refs/gamb/test/testrunner.cpp').read()
rows=[l for l in src[src.index('#define O 0x000000'):src.index('#undef O')].split('\n') if re.match(r'^\t\t[_O],',l)]
FONT=[[sum((c=='O')<<(7-i) for i,c in enumerate(re.findall('[_O]',rows[d*8+y])[:8])) for y in range(8)] for d in range(16)]
for p in sorted(glob.glob(R+'/gambatte/**/*.gb*',recursive=True)):
    n=re.sub(r'\.gbc?$','',os.path.basename(p)); hdr=open(p,'rb').read(0x144)[0x143]&0x80
    for hw,dm in (('dmg08',1),('cgb04c',2)):
        kind='gambatte-'+hw[:3]
        if hw=='cgb04c' and not hdr: kind='gambatte-gb-on-cgb'
        png=[x for x in (p[:p.rindex('.')]+t+'.png' for t in ('_'+hw,'_dmg08_cgb04c','_cgb04c_dmg08')) if os.path.exists(x)]
        m=re.search(r'(?:_|^)(?:dmg08_|cgb04c_)*'+hw+r'_(?:cgb04c_)?out(audio[01]|[0-9A-F]+)',n) or re.search(hw+r'\w*?_out(audio[01]|[0-9A-F]+)',n)
        if re.search('x'+hw,n) or re.search(hw+r'_xout',n): continue
        if m: add(p,16,dm,kind); jobs[-1]['ppm']='tiles'; jobs[-1]['want']=m.group(1)
        elif png: add(p,16,dm,kind,png[0]); jobs[-1]['gam']=1
sel=sys.argv[2] if len(sys.argv)>2 else ''
if sel: jobs=[j for j in jobs if re.search(sel,j['kind']+' '+j['path'])]
N=4; ps=[]
for i in range(N):
    fn=f'{O}/list{i}'
    open(fn,'w').write(''.join(f"{j['path']};{j['frames']};{j['dmg']};{j['ppm']};{j['keys']}\n" for j in jobs[i::N]))
    ps.append(subprocess.Popen([B,fn],stdout=subprocess.PIPE,text=True,errors='replace'))
res=[None]*len(jobs)
for i,p in enumerate(ps):
    out=p.communicate()[0].splitlines()
    for k,l in enumerate(out):
        if i+k*N<len(jobs): res[i+k*N]=l.split(';',5)
    if len(out)!=len(jobs[i::N]): print('RUNNER STOPPED EARLY, part',i,len(out),'of',len(jobs[i::N]))
from PIL import Image
import numpy as np
def same(ppm,png,gam=None):
    a=np.asarray(Image.open(ppm).convert('RGB')).astype(int); b=np.asarray(Image.open(png).convert('RGB')).astype(int)
    if a.shape!=b.shape: return -1
    if gam and not ((b[...,0]==b[...,1]).all() and (b[...,2]==b[...,1]).all()):
        r,g,bl=a[...,0]>>3,a[...,1]>>3,a[...,2]>>3
        a=np.stack([(r*13+g*2+bl)>>1,(g*3+bl)<<1,(r*3+g*2+bl*11)>>1],2)
    if len({tuple(x) for x in b.reshape(-1,3)[::7]})<=4 and (b[...,0]==b[...,1]).all():   # greys: compare shades by rank
        g=lambda m:np.searchsorted(sorted(set((m.sum(2)).ravel())),m.sum(2)) if len(set(m.sum(2).ravel()))==len(set(b.sum(2).ravel())) else m.sum(2)//200
        return (g(a)==g(b)).mean()*100
    return ((np.abs(a-b).max(2))<=8).mean()*100
T=collections.OrderedDict(); F=[]; OK=[]
for j,r in zip(jobs,res):
    ok=None;why=''
    if r is None: ok=False; why='no result'
    elif 'want' in j:
        v=[int(x) for x in r[5].split(',')]
        if j['want'].startswith('audio'): ok=(v[128]>200)==(j['want'][-1]=='1'); why='want '+j['want']+' swing %d'%v[128]
        else:
            got=''.join('%X'%FONT.index(v[t*8:t*8+8]) if v[t*8:t*8+8] in FONT else '.' for t in range(16))
            ok=got.startswith(j['want']); why='want '+j['want']+' got '+got.rstrip('.')
    elif j['png']:
        q=same(j['ppm'],j['png'],j.get('gam')); ok=q>=99.99; why='%.1f%%'%q
    elif j['kind']=='gbmicrotest': ok=r[2]=='1'; why='ff82='+r[2]
    elif j['kind'].startswith('blargg'):
        t=r[3]+' '+r[4]; ok='Passed' in t or r[4].startswith('[0]'); why=t[-90:]
    else: ok=r[1]=='pass'; why=r[1]
    a=T.setdefault(j['kind'],[0,0]); a[0]+=ok; a[1]+=1
    OK.append(ok)
    if not ok: F.append((j['kind'],os.path.relpath(j['path'],R),why))
print('  '.join(f'{k} {a}/{b}' for k,(a,b) in T.items()))
if os.path.exists((os.environ.get('GBT_OUT','/tmp/w/gb')+'/pass.txt')) and not sel:
    old=set(open((os.environ.get('GBT_OUT','/tmp/w/gb')+'/pass.txt')).read().split('\n')); now={j['kind']+' '+j['path'] for j,r in zip(jobs,OK) if r}
    lost=sorted(old-now-{''}); print('gained',len(now-old),'lost',len(lost)); open('/tmp/w/gb/lost.txt','w').write('\n'.join(lost))
if not sel: open((os.environ.get('GBT_OUT','/tmp/w/gb')+'/pass.txt'),'w').write('\n'.join(j['kind']+' '+j['path'] for j,r in zip(jobs,OK) if r)); print('all',sum(a for a,b in T.values()),'/',sum(b for a,b in T.values()))
open(os.environ.get('GBT_OUT','/tmp/w/gb')+'/fails.txt','w').write('\n'.join('%s  %s  %s'%f for f in F))
