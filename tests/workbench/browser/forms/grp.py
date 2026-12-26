import re,collections,sys
a=open('/tmp/w/idl/qa.txt').read().split('\n'); b=open('/tmp/w/idl/qb.txt').read().split('\n')
key=lambda l: re.match(r'(\S+ (?:none|\[[^\]]*\]|set (?:"[^"]*"|\S+)))',l)
A={};B={}
for d,x in((A,a),(B,b)):
    for l in x:
        m=key(l)
        if m: d[m.group(1)]=l[len(m.group(1)):]
        elif l: d[l]=''
g=collections.OrderedDict()
skip=re.compile(sys.argv[2]) if len(sys.argv)>2 else None
for k in list(A)+[k for k in B if k not in A]:
    if A.get(k)!=B.get(k):
        p=k.split(' ')[0]
        if skip and skip.search(p): continue
        g.setdefault(p,[]).append((k[len(p):],A.get(k),B.get(k)))
print(len(g),'properties differ')
for p,l in list(g.items())[:int(sys.argv[1]) if len(sys.argv)>1 else 40]:
    print('##',p,len(l))
    for k,x,y in l[:3]:
        if k.strip().startswith('[') and x and y:
            # show the single values that differ
            xs=re.findall(r'"[^"]*"|\{[^}]*\}|\S+',x); ys=re.findall(r'"[^"]*"|\{[^}]*\}|\S+',y)
            vals=['', 'abc', 'AUTO', '5', '-5', '0', '5.5', ' 7abc', '99999999999', '/p q', 'true', 'false', 'LTR', 'Text', 'plaintext-only', 'Eager', 'lazy', 'High', 'POST', 'Dialog', 'anonymous', 'use-credentials', 'no-referrer', 'origin', 'multipart/form-data', 'reset', 'Submit', 'date', 'off', 'on', 'no', 'done', 'metadata', 'none', '//x.y/?q#h', 'mailto:a@b', 'http://a b/', 'a  b', '65535', '1001', '3000000000']
            print('  ',k,[(vals[i] if i<len(vals) else i,xs[i],ys[i]) for i in range(min(len(xs),len(ys))) if xs[i]!=ys[i]][:6])
        else: print('  ',k,'|',(x or 'NONE')[:90],'|',(y or 'NONE')[:90])
