import sys,subprocess,os,re
import numpy as np
from PIL import Image,ImageDraw
# first.py OUT SEED GAME... : the first run of at least 3 pictures that mGBA never shows, with the closest picture of mGBA
out,seed=sys.argv[1:3]; rows=[]
txt={l.split(' ',1)[0]:l for l in open('/tmp/w/ga/nn_.txt')}
def job(g):
    m=[(int(a),int(b)) for a,b in re.findall(r' (\d+)-(\d+)\(',txt[g])]
    r=[x for x in m if x[1]-x[0]>=2 and x[0]>9] or m
    return g,r[0]
from concurrent.futures import ThreadPoolExecutor
def run(g):
    g,(s,e)=job(g); f=min(s+1,e); n=f+14
    subprocess.run(['bash','one.sh',seed,str(n),g])
    A=np.memmap(f'/dev/shm/k/{g}.a',dtype='<u2').reshape(-1,160,240); B=np.memmap(f'/dev/shm/k/{g}.b',dtype='<u2').reshape(-1,160,240)
    un=lambda a:np.stack([(a&31)<<3,(a>>5&31)<<3,(a>>10&31)<<3],2).astype(np.uint8)
    best=None
    for k in sorted(range(-12,13),key=abs):
        if 0<=f+k<len(B):
            d=(np.abs(un(A[f]).astype(int)-un(B[f+k])).max(2)>8)
            if best is None or d.sum()<best[0]: best=(d.sum(),k,d)
    a,b=un(A[f]),un(B[f+best[1]]); e_=np.where(best[2][...,None],255,a//4).astype(np.uint8)
    os.remove(f'/dev/shm/k/{g}.a'); os.remove(f'/dev/shm/k/{g}.b')
    im=Image.fromarray(np.concatenate([a,b,e_],1)); ImageDraw.Draw(im).text((482,1),f'{g[:24]} {f}{best[1]:+d}',fill=(255,255,0))
    return g,f,best[0],best[1],np.array(im)
with ThreadPoolExecutor(3) as ex: res=list(ex.map(run,sys.argv[3:]))
for r in res: print(*r[:4])
h=(len(res)+1)//2; w=Image.new('RGB',(1440,160*h))
for i,r in enumerate(res): w.paste(Image.fromarray(r[4]),(720*(i%2),160*(i//2)))
w.save(out)
