# what differs between two answers, shortly: dif.py [LINES]
import sys,difflib
a=open('/tmp/w/rx/'+sys.argv[1]+'.a').read().split('\n'); b=open('/tmp/w/rx/'+sys.argv[1]+'.b').read().split('\n')
n=0; mx=int(sys.argv[2]) if len(sys.argv)>2 else 25
for op,i,j,k,l in difflib.SequenceMatcher(None,a,b,autojunk=False).get_opcodes():
    if op=='equal': continue
    for x in range(max(j-i,l-k)):
        p=a[i+x] if i+x<j else None; q=b[k+x] if k+x<l else None; n+=1
        if n>mx: continue
        if p is None or q is None: print(('C- ' if q is None else 'O+ ')+(p or q or '')[:160]); continue
        s=0
        while s<min(len(p),len(q)) and p[s]==q[s]: s+=1
        s=max(0,s-12); print(p[:28],'@',s,'\n   C:',p[s:s+110],'\n   O:',q[s:s+110])
print(n,'lines differ of',len(a)-1)
