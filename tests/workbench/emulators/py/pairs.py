import glob,collections,re,sys
nm={}
for l in open('/tmp/w/newcpu.omg'):
    m=re.match(r'        (?:if|\} elif) (op == .*?) \{\s*(?:# (.*))?',l)
    if m:
        for k in re.findall(r'op == (\d+)',m[1]): nm[int(k)]=(m[2] or '').strip()[:22]
C=['EQ','NE','CS','CC','MI','PL','VS','VC','HI','LS','GE','LT','GT','LE']
for k in range(14): nm[16+k]='B'+C[k]; nm[112+k]='IF '+C[k]
P=collections.Counter(); S=collections.Counter(); n=0
for f in glob.glob('/tmp/w/st2/out/*.txt'):
    c=collections.Counter()
    for l in open(f):
        p=l.split()
        if len(p)==3 and p[0]=='P': c[int(p[1])]=int(p[2])
    t=sum(c.values())
    if not t: continue
    n+=1
    for k,v in c.items(): P[k]+=v/t; S[k&127]+=v/t
print(n)
print('single',' '.join('%s:%.1f'%(nm.get(k,k),100*v/n) for k,v in S.most_common(50)))
for k,v in P.most_common(int(sys.argv[1])): print('%.2f %s + %s'%(100*v/n,nm.get(k>>7),nm.get(k&127)))
