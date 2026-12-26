import sys,re
def rd(f):
    d={}
    for l in open(f):
        p=l.rstrip('\n').split('|')
        if len(p)>=4: d[p[0]]=(p[1],set(p[2].split(','))-{''},set(p[3].split(','))-{''})
    return d
a=rd('/tmp/w/idl/qa.txt'); b=rd('/tmp/w/idl/qb.txt')
for n in sorted(a):
    if n not in b: continue
    m=sorted(a[n][1]-b[n][1]); s=sorted(a[n][2]-b[n][2]); par='' if a[n][0]==b[n][0] else f' (from {a[n][0]}, not {b[n][0]})'
    if m or s or par: print(n+par+':',' '.join(m), ('; static '+' '.join(s)) if s else '')
