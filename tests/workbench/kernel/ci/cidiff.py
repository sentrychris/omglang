# cidiff.py LOG NAME...: what differs in failed checks, from a log of CI (or of a suite here)
import sys,difflib,re
L=[re.sub(r'^\d{4}-\d\d-\d\dT[\d:.]+Z ','',l.rstrip('\n')) for l in open(sys.argv[1],errors='replace')]
for name in sys.argv[2:]:
    i=next((k for k,l in enumerate(L) if '✗ '+name in l),None)
    if i is None: print(name,'not there'); continue
    e=next(k for k in range(i,len(L)) if L[k].lstrip().startswith('expected:'))
    g=next(k for k in range(e,len(L)) if L[k].lstrip().startswith('got:'))
    z=next((k for k in range(g,len(L)) if '##[error]' in L[k] or '✓' in L[k] or '✗' in L[k]),len(L))
    A,B=L[e:g],L[g:z]
    A[0]=A[0].strip()[len('expected:'):].strip(); B[0]=B[0].strip()[len('got:'):].strip()
    print('==',name,len(A),len(B))
    print('\n'.join(list(difflib.unified_diff(A,B,'expected','got',lineterm='',n=1))[:40]))
