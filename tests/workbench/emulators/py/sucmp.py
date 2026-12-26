import sys,re
# sucmp.py ITEM [filter]: failures of ours that mGBA does not have, and the other way
def rd(p):
    d={};t=None
    for l in re.findall(rb'[\x20-\x7e]{5,}',open(p,'rb').read()):
        l=l.decode()
        m=re.match(r'(.+?): Got +(\S+) (?:vs|!=) +(\S+): FAIL',l) or re.match(r'()Got +(\S+) (?:vs|!=) +(\S+): FAIL',l)
        if m: d.setdefault((t,m[1]),[]).append((m[2],m[3]))
        elif 'test' in l: t=l.split(': ',1)[-1]
    return d
a,b=rd('/tmp/w/su/%s.sav'%sys.argv[1]),rd('/tmp/w/sr/%s.sav'%sys.argv[1])
f=sys.argv[2] if len(sys.argv)>2 else ''
print('only ours',len(set(a)-set(b)),'only mgba',len(set(b)-set(a)),'both',len(set(a)&set(b)))
for k in a:
    if k not in b and f in str(k): print(k,a[k][:3])
