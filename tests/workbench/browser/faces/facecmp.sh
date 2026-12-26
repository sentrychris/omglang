cd /tmp/w/idl; bash tool/two.sh /tmp/w/psl/tests/browser/pages/js/faces.html 0; python3 - <<'P'
import re
a=[l for l in open('/tmp/w/idl/qa.txt')]; b=[l for l in open('/tmp/w/idl/qb.txt')]
A=[l for l in a if re.match(r'\w+( <[^>]*>)? \w+ \w+(,|$)',l)]; B={l.split(' ')[0]:l for l in b}
print(len(A)); open('/tmp/w/idl/want.txt','w').writelines(A)
for l in A:
    m=B.get(l.split(' ')[0])
    if m is None: print('none',l[:80]); continue
    x=l.strip().split(', '); y=m.strip().split(', ')
    d=[(p,q) for p,q in zip(x,y) if p!=q]
    if d: print(l.split(' ')[0],[p.split(' ')[-2] for p,q in d])
P
