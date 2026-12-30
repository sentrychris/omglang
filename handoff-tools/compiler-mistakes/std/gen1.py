import random,json,sys,base64,hashlib,hmac,zlib,math,csv,io,urllib.parse as U,posixpath,statistics,re
R=random.Random(int(sys.argv[1])); N=int(sys.argv[2]); out=[]
def ok(m,f,a,w,t=False):
    d={'m':m,'f':f,'a':a,'w':w}
    if t: d['t']=1
    out.append(json.dumps(d,ensure_ascii=R.random()<.5))
def er(m,f,a,e): out.append(json.dumps({'m':m,'f':f,'a':a,'e':e},ensure_ascii=False))
AL=['a','b','ab','A','Z','z','0','9',' ','\t','\n','\r','é','€','😀','\0','"',"'",',',';','\\','/','.','-','_','%','+','&','=','?','#',':','@','[',']','ß','\x7f','\x0b','\x85','\u2028']
def s(n=8,al=AL): return ''.join(R.choice(al) for _ in range(R.randrange(n)))
WS=' \t\n\r'
for _ in range(N):
    x=s(12); y=s(3); z=s(3); k=R.randrange(-2,6)
    ok('str','trim',[x],x.strip(WS)); ok('str','trim_left',[x],x.lstrip(WS)); ok('str','trim_right',[x],x.rstrip(WS))
    x2=s(14,['a','b','ab',',',',,']); y2=R.choice(['a','ab',',',',,','b,','aa','bab'])
    for p,q in((x,y),(x2,y2)):
        ok('str','split',[p,q],p.split(q) if q else list(p)); ok('str','count',[p,q],p.count(q)); ok('str','replace',[p,q,z,k],p.replace(q,z,k) if q else None) if q else None
        if q: ok('str','replace_all',[p,q,z],p.replace(q,z))
        ok('str','last_index_of',[p,q],p.rfind(q)); ok('str','index_of',[p,q],p.find(q)); ok('str','contains',[p,q],q in p); ok('str','starts_with',[p,q],p.startswith(q)); ok('str','ends_with',[p,q],p.endswith(q))
    ok('str','split_lines',[x],[l for l in re.split('\r\n|\n|\r',x)][:None if x and x[-1] not in '\r\n' else -1])
    ok('str','repeat',[x,k],x*max(k,0)); ok('str','reverse',[x],x[::-1]); ok('str','chars',[x],list(x))
    up=lambda t:''.join(c.upper() if c.isascii() else c for c in t); lo=lambda t:''.join(c.lower() if c.isascii() else c for c in t)
    ok('str','to_upper',[x],up(x)); ok('str','to_lower',[x],lo(x)); ok('str','capitalize',[x],up(x[:1])+lo(x[1:]))
    w=R.randrange(0,18); ch=R.choice(['*','é',' ']); ok('str','pad_left',[x,w,ch],x.rjust(w,ch)); ok('str','pad_right',[x,w,ch],x.ljust(w,ch))
    d=max(w-len(x),0); ok('str','center',[x,w,ch],ch*(d//2)+x+ch*(d-d//2))
    # lists
    xs=[R.choice([R.randrange(-5,6),R.randrange(-9**18,9**18),R.uniform(-3,3)]) for _ in range(R.randrange(0,40))]
    ok('list','sort',[xs],sorted(xs)); ok('heap','heap_sort',[xs],sorted(xs)); k2=R.randrange(-1,12)
    ok('heap','nlargest',[xs,k2],sorted(xs,reverse=True)[:max(k2,0)]); ok('heap','nsmallest',[xs,k2],sorted(xs)[:max(k2,0)])
    ws=[s(4) for _ in range(R.randrange(12))]; ok('list','sort',[ws],sorted(ws)); ok('list','reverse',[xs],xs[::-1])
    un=[]; [un.append(v) for v in ws if v not in un]; ok('list','unique',[ws],un)
    a,b,c=R.randrange(-20,20),R.randrange(-20,20),R.choice([-3,-1,1,2,7]); ok('list','range',[a,b,c],list(range(a,b,c)))
    ok('list','take',[xs,k],xs[:max(k,0)]); ok('list','drop',[xs,k],xs[max(k,0):]); 
    if k>0: ok('list','chunk',[xs,k],[xs[i:i+k] for i in range(0,len(xs),k)])
    si=sorted(set(R.randrange(30) for _ in range(12))); t=R.randrange(30); ok('list','binary_search',[si,t],si.index(t) if t in si else -1)
    # math
    p,q=R.choice([R.randrange(-100,100),R.randrange(-2**62,2**62)]),R.randrange(-1000,1000)
    ok('math','gcd',[p,q],math.gcd(p,q)); l=math.lcm(p,q); (ok('math','lcm',[p,q],l) if l<2**63 else er('math','lcm',[p,q],'ValueError'))
    pn=R.choice([R.randrange(0,200),R.randrange(0,10**7)]); ok('math','is_prime',[pn],pn>1 and all(pn%i for i in range(2,int(pn**.5)+1)))
    f=R.choice([R.uniform(-1,1),R.uniform(-30,30),R.uniform(-1e-5,1e-5),10**R.uniform(-300,300)]); g=R.uniform(-5,5)
    ok('math','atan',[f],math.atan(f),1); ok('math','atan2',[f,g],math.atan2(f,g),1)
    if abs(f)<=1: ok('math','asin',[f],math.asin(f),1); ok('math','acos',[f],math.acos(f),1)
    if f<700: ok('math','exp',[f],math.exp(f),1)
    if f>0: ok('math','log2',[f],math.log2(f),1); ok('math','log10',[f],math.log10(f),1)
    ok('math','hypot',[f,g],math.hypot(f,g),1)
    fs=[R.uniform(-9,9) for _ in range(R.randrange(1,9))]; ok('math','median',[fs],statistics.median(fs),1); ok('math','mean',[fs],statistics.fmean(fs)) if 0 else None
    # bytes, crypto
    raw=x.encode(); bl=[R.randrange(256) for _ in range(R.choice([0,1,2,3,54,55,56,57,63,64,65,119,128,200]))]; bb=bytes(bl)
    ok('bytes','to_hex',[bl],bb.hex()); ok('bytes','to_hex',[x],raw.hex()); ok('bytes','from_hex',[bb.hex().upper() if k>1 else bb.hex()],bl); ok('bytes','base64_encode',[bl],base64.b64encode(bb).decode())
    e6=base64.b64encode(bb).decode(); ok('bytes','base64_decode',[e6],bl)
    if e6:
        i=R.randrange(len(e6)); m6=e6[:i]+R.choice('=*A \n')+e6[i+R.randrange(2):]; cl=re.sub('[ \t\r\n]','',m6)
        good=re.fullmatch('(?:[A-Za-z0-9+/]{4})*(?:[A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?',cl)
        if good: ok('bytes','base64_decode',[m6],list(base64.b64decode(cl)))
        else: er('bytes','base64_decode',[m6],'ValueError')
    ok('crypto','sha256_hex',[bl],hashlib.sha256(bb).hexdigest()); ok('crypto','hmac_sha256_hex',[bl,x],hmac.new(bb,raw,'sha256').hexdigest()); ok('crypto','crc32',[bl],zlib.crc32(bb))
    h=0xcbf29ce484222325
    for v in bb: h=((h^v)*0x100000001b3)%2**64
    ok('crypto','fnv1a_64',[bl],h-2**64 if h>=2**63 else h)
    nd=bl[2:4]; st=R.randrange(-5,8); ok('bytes','find',[bl,nd,st],bb.find(bytes(nd),st if st>=0 else max(len(bb)+st,0)))
    # url
    ok('url','encode_component',[x],U.quote(x,safe="-._~")); ok('url','decode_component',[U.quote(x,safe="+")],x)
    prs=[(s(4),s(4)) for _ in range(R.randrange(4))]; ok('url','parse_query_pairs',[U.urlencode(prs)],prs)
    # csv
    rows=[[s(6) for _ in range(R.randrange(1,5))] for _ in range(R.randrange(4))]
    rows=[r for r in rows if r!=['']]
    for dl in ',',';','\t':
        o=io.StringIO(); csv.writer(o,delimiter=dl,quoting=R.choice([csv.QUOTE_MINIMAL,csv.QUOTE_ALL])).writerows(rows); ok('csv','parse_with_delim',[o.getvalue(),dl],rows)
    # path (posix)
    pp=''.join(R.choice(['a','b.c','.','..','/','//','.x','x.']) for _ in range(R.randrange(7))); pq=''.join(R.choice(['a','.','..','/']) for _ in range(R.randrange(5)))
    norm=lambda t:re.sub('^//','/',posixpath.normpath(t)); ok('path','normalize',[pp],norm(pp))
    if pp or pq: ok('path','join',[pp,pq],norm(posixpath.join(pp,pq)))
    b=posixpath.basename(pp.rstrip('/')); ok('path','basename',[pp],b)
print('\n'.join(out))
