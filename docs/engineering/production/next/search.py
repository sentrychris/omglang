import sys,time,math,heapq,re
t=time.time(); index={}; sizes=[]
W=re.compile(r'[a-z0-9\u0080-\U0010ffff]+')
words=lambda s: W.findall(s.lower())
for line in open(sys.argv[1]):
    c={}; w=words(line.rstrip('\n'))
    for x in w: c[x]=c.get(x,0)+1
    for x,n in c.items(): index.setdefault(x,[]).extend((len(sizes),n))
    sizes.append(len(w))
total=sum(sizes); avg=total/len(sizes); print(f"{len(sizes)} texts, {len(index)} words, {total} in all"); b=time.time()
def find(q,most):
    score={}
    for w in words(q):
        l=index.get(w)
        if not l: continue
        many=len(l)//2; weight=math.log(1+(len(sizes)-many+.5)/(many+.5))
        for i in range(many):
            d=l[2*i]; n=float(l[2*i+1]); s=weight*n*2.2/(n+1.2*(.25+.75*sizes[d]/avg)); score[d]=score.get(d,0.0)+s if d in score else s
    return heapq.nlargest(most,[(s,d) for d,s in score.items()])
print('check',sum(d for q in open(sys.argv[2]).read().splitlines() for s,d in find(q,10))); print(f"index {(b-t)*1000:.0f} ms, search {(time.time()-b)*1000:.0f} ms",file=sys.stderr)
