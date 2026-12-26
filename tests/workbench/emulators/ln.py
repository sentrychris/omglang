import sys,re,collections
# ln.py GAME SRC LO HI N: self cost by C source line, frames 200..230
g,src,lo,hi,n=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),int(sys.argv[5])
def rd(p):
    d=collections.Counter(); cur=0; skip=False; files={}; f=None
    for l in open(p):
        l=l.rstrip("\n")
        if l.startswith("calls="): skip=True; continue
        m=re.match(r"(fl|fi|fe)=\((\d+)\)(?: (.*))?$",l)
        if m:
            if m[3]: files[m[2]]=m[3]
            f=files.get(m[2],""); continue
        if re.match(r"cfn|cfi|cfl|cob|ob|fn",l):
            m=re.match(r"(?:cfi|cfl)=\((\d+)\) (.*)$",l)
            if m: files[m[1]]=m[2]
            continue
        m=re.match(r"([+\-*]?)(\d*) (\d+)$",l)
        if m:
            if m[1]=="+": cur+=int(m[2])
            elif m[1]=="-": cur-=int(m[2])
            elif m[1]=="*": pass
            else: cur=int(m[2])
            if skip: skip=False; continue
            if f and f.endswith(src): d[cur]+=int(m[3])
    return d
a,b=rd("/tmp/w/ln.%s.a"%g),rd("/tmp/w/ln.%s.b"%g)
d={k:(b[k]-a[k])/30 for k in b if lo<=k<=hi}
L=open("/tmp/w/"+src,errors="replace").read().split("\n")
print("sum %.2fM"%(sum(d.values())/1e6))
if n<0:
    for k in sorted(d):
        if d[k]>-n: print("%8.0f %6d %s"%(d[k],k,L[k-1].strip()[:170]))
else:
    for k,v in sorted(d.items(),key=lambda x:-x[1])[:n]: print("%8.0f %6d %s"%(v,k,L[k-1].strip()[:170]))
