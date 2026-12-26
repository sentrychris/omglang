import json,re,zlib
s=open('/tmp/w/enc/dl/package/lib/encoding-indexes.js').read()
m=re.search(r'global\["encoding-indexes"\]\s*=\s*',s); body=s[m.end():]
d=json.JSONDecoder().raw_decode(body)[0]
r=json.load(open('/tmp/w/enc/tables.json'))
def one(v): return None if 0xfffd in v else v
for a,b in (('gb18030','gb18030'),('big5','big5'),('euckr','euc-kr'),('sjis','jis0208'),('eucjp','jis0208'),('jis0212','jis0212')):
    t=[one(v) for v in r['two'][a]]; w=d[b]
    diff=[(i,t[i],w[i] if i<len(w) else None) for i in range(len(t)) if (t[i][0] if t[i] and len(t[i])==1 else t[i])!=(w[i] if i<len(w) else None)]
    print(a,len(t),len(w),len(diff),[(i,x and [hex(q) for q in x],y and hex(y)) for i,x,y in diff[:26]])
for k,t in r['single'].items():
    n={'ibm866':'ibm866'}.get(k,k)
    if n not in d: print('none',n); continue
    w=[x if x is not None else 0xfffd for x in d[n]]
    if w!=t: print(k,[(i,t[i],w[i]) for i in range(128) if t[i]!=w[i]])
print(d['gb18030-ranges'][:5],len(d['gb18030-ranges']))
