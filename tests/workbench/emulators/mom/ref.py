
import subprocess,sys
from concurrent.futures import ThreadPoolExecutor
from itertools import groupby
L=[l.rstrip('\n') for l in open('/tmp/w/mom/whole.txt')]
def exp(r):
    o=[]
    for x in r.split():
        a,_,n=x.partition('*'); o+=[a]*int(n or 1)
    return o
def rle(o): return ' '.join(k if n==1 else f'{k}*{n}' for k,n in ((k,len(list(g))) for k,g in groupby(o)))
np=sum('A picture' in l for l in L); nr=len(L)-np
def one(i):
    name,_,r=L[i].rpartition(': ')
    if i<nr:
        got=subprocess.run(['/tmp/w/mom/refmom',f'/tmp/w/mom/r/row{i}.gb',str(len(exp(r)))],capture_output=True,text=True).stdout.strip(); g=rle(got.split())
    else: g=subprocess.run(['/tmp/w/mom/refmom',f'/tmp/w/mom/r/picture{i-nr}.gb','0',f'/tmp/w/mom/r/ref{i-nr}.ppm'],capture_output=True,text=True).stdout.strip()
    return i,name,r,g
same=0
with ThreadPoolExecutor(4) as ex:
    for i,name,r,g in ex.map(one,range(len(L))):
        if r==g: same+=1
        else: print(f'{i} {name}\n  ours {r}\n  ref  {g}')
print(same,'of',len(L),'the same')
