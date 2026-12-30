import sys
def rd(p):
    d={};k=None
    for l in open(p):
        l=l.rstrip()
        if l.startswith('=='): k=l; d[k]=[]
        else: d.setdefault(k,[]).append(l.strip().replace('tick  ','t'))
    return d
a=rd(sys.argv[1]);b=rd(sys.argv[2])
f=lambda v:' '.join('[%s]'%x if x[:1]!='t' or x[1]=='h' else x for x in v)
for k in a:
    if a[k]!=b.get(k): print(k,'\n  N',f(a[k]),'\n  O',f(b.get(k,[])))
print(len(a))
