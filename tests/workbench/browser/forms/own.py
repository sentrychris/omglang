import re,collections,sys
full='-a' in sys.argv
a=[l.rstrip('\n') for l in open('/tmp/w/idl/qa.txt')]; b=[l.rstrip('\n') for l in open('/tmp/w/idl/qb.txt')]
A=dict(l.split(' ',1) if ' ' in l else (l,'') for l in a if not l.startswith(' ')); B=dict(l.split(' ',1) if ' ' in l else (l,'') for l in b)
miss=collections.defaultdict(list); more=collections.defaultdict(list); diff=[]
for k in A:
    if k not in B:
        i=re.split('[.#]',k,maxsplit=1); miss[i[0]].append(i[1] if len(i)>1 else '-')
    elif A[k]!=B[k]: diff.append((k,A[k],B[k]))
for k in B:
    if k not in A: i=re.split('[.#]',k,maxsplit=1); more[i[0]].append(i[1] if len(i)>1 else '-')
print('DIFF',len(diff)); 
for d in diff[:60]: print(d)
print('MORE'); 
for k,v in more.items(): print(k,' '.join(v)[:300])
print('MISSING',sum(map(len,miss.values())))
if full:
  for k,v in miss.items(): print(k,len(v),' '.join(v)[:700])
