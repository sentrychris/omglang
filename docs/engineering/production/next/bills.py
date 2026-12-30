import csv,sys
from decimal import Decimal as D, ROUND_HALF_UP as H, ROUND_DOWN
R={'full':D('0.19'),'less':D('0.07')}; c=D('0.01'); T=[D(0),D(0),0]
out=open(sys.argv[2],'w')
def share(a,w):
    s=sum(w); 
    if not s: return [D(0)]*len(w)
    p=[(a*x/s).quantize(c,ROUND_DOWN) for x in w]; rest=int((a-sum(p))/c)
    o=sorted(range(len(w)),key=lambda i:(-(a*w[i]/s-p[i]),i))
    for i in o[:rest]: p[i]+=c
    return p
def close(b,L):
    if not L: return
    n={'full':D(0),'less':D(0)}; s=sum(p*a for p,a,_ in L)
    d=(s*D('0.03')).quantize(c,H) if s>=100 else D(0)
    for (p,a,r),q in zip(L,share(d,[p*a for p,a,_ in L])): n[r]+=p*a-q
    t=(n['full']*R['full']).quantize(c,H)+(n['less']*R['less']).quantize(c,H); al=n['full']+n['less']
    T[0]+=al;T[1]+=t;T[2]+=1; out.write(f"{b},{al:.2f},{t:.2f},{al+t:.2f}\n")
b='';L=[]
for r in csv.DictReader(open(sys.argv[1])):
    if r['order']!=b: close(b,L); b=r['order']; L=[]
    L.append((D(r['price']),int(r['amount']),r['rate']))
close(b,L); print(f"{T[2]} bills, net {T[0]:,.2f}, tax {T[1]:,.2f}")
