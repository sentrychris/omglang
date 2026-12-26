# few and small films that notice every mistake that any film notices: greedy, then many tries with a random weight
import os,random,time,shutil,subprocess,sys
sets=[]; where={}
turned=set((a,b,d) for a,b,c,d in (l.rstrip("\n").split("\t") for l in open("/tmp/vpx/v9/work/mut4.txt")) if c in("turned","time"))
for name,folder in (("mut2","short2"),("mut3","short3")):
    for l in open(f"/tmp/vpx/v9/work/{name}.txt"):
        l=l.rstrip("\n").split("\t")
        if l[2] in("NOBODY","NOBUILD"): continue
        if (l[0],l[1],l[3]) in turned: continue
        s=frozenset(l[2].split()); sets.append(s)
        for f in s: where[f]=f"/tmp/vpx/v9/{folder}/{f}"
S={f:os.path.getsize(p) for f,p in where.items()}
sets=[s for s in set(sets)]; sets=[s for s in sets if not any(t<s for t in sets)]
print(len(sets),"smallest sets of films")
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
while time.time()-t<20:
    x=go(R,R.choice([.1,.5,1.5]))
    if x[0]<best[0]: best=x
c=sorted(best[1],key=lambda f:S[f]); print(len(c),"films",sum(S[f] for f in c),"bytes",*c)
out="/tmp/w/vpx/tests/video/vp9"
for f in os.listdir(out):
    if f.endswith(".ivf"): os.remove(f"{out}/{f}")
for i,f in enumerate(c): shutil.copy(where[f],f"{out}/{i+1}.ivf")
