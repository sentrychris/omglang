import os,random,time,shutil,sys
P="/tmp/hevc/pick/"; sets=[]; where={}
for name,folder in (("m1.txt","all"),("m2.txt","new"),("m3.txt","new"),("m4.txt","new")):
    for l in open(P+name):
        l=l.rstrip("\n").split("\t")
        if name=="m2.txt" and int(l[0])>=8475: continue
        if l[3].split()[0] in("NOBODY","NOBUILD","TIME"): continue
        s=frozenset(l[3].split()); sets.append(s)
        for f in s: where[f]=P+folder+"/"+f
S={f:os.path.getsize(p) for f,p in where.items()}
print(len(sets),"mistakes that somebody notices")
sets=set(sets); one=sorted(sets,key=len); keep=[]
for s in one:
    if not any(t<s for t in keep): keep.append(s)
sets=keep; print(len(sets),"smallest sets of films", sum(len(s)==1 for s in sets),"with one film")
def go(R,noise):
    w={f:(S[f]+300)*R.uniform(1,1+noise) for f in S}
    left=sets[:]; chosen=[]
    while left:
        n={}
        for s in left:
            for f in s: n[f]=n.get(f,0)+1/len(s)
        best=max(n,key=lambda f:n[f]/w[f]); chosen.append(best); left=[s for s in left if best not in s]
    for f in sorted(chosen,key=lambda f:-S[f]):
        rest=set(chosen)-{f}
        if all(s&rest for s in sets): chosen.remove(f)
    return sum(S[f]+300 for f in chosen),chosen
R=random.Random(1); best=go(R,0); t=time.time()
while time.time()-t<40:
    x=go(R,R.choice([.1,.5,1.5]))
    if x[0]<best[0]: best=x
c=sorted(best[1],key=lambda f:S[f]); print(len(c),"films",sum(S[f] for f in c),"bytes",*c)
open(P+"chosen.txt","w").write("\n".join(where[f] for f in c)+"\n")
