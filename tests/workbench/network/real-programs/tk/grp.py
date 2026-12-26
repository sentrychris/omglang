# grp.py TAG FILE [FILE2]: lines joined with their indented ones; with two files, where they differ
import sys,difflib
def grp(f,n):
    out=[]
    for l in open(f):
        l=l.rstrip()[n:]
        if l.startswith('  ') and out: out[-1]+=' |'+l[1:]
        else: out.append(l)
    return out
n=len(sys.argv[1])+1
a=grp(sys.argv[2],n)
if len(sys.argv)<4:
    print('\n'.join(a)); sys.exit()
b=grp(sys.argv[3],n)
import itertools
d=0; sec=''
for l in difflib.unified_diff(a,b,lineterm='',n=0):
    if l.startswith('@@') or l.startswith('---') or l.startswith('+++'): continue
    print(l); d+=1
print(len(a),len(b),'differ',d)
