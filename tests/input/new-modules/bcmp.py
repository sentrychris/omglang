import json,sys,base64,struct,collections,re
c=collections.Counter()
for a,b in zip(open(sys.argv[1]),open(sys.argv[2])):
    kind,s,m=json.loads(a); got=json.loads(b)
    try:
        if kind=='b64d': want=base64.b64decode(re.sub('[ \t\r\n]','',s).encode(),validate=True).hex()
        elif kind=='hexd':
            if not re.fullmatch('([0-9a-fA-F]{2})*',s): raise ValueError
            want=s.lower()
        elif kind=='enc':
            b=bytes.fromhex(s); n=bytes.fromhex(m[0]); x=bytes.fromhex(m[2])
            if not x: raise ValueError
            want=[base64.b64encode(b).decode(),s,b.find(n,m[1]),bytes(v^x[i%len(x)] for i,v in enumerate(b)).hex()]
        else:
            b=bytes.fromhex(s)
            if m<0 or m+8>len(b): raise IndexError
            w=b[m:m+8]; want=[int.from_bytes(w[:2],'little'),int.from_bytes(w[:2],'big'),int.from_bytes(w[:4],'little'),int.from_bytes(w[:4],'big'),str(struct.unpack('<q',w)[0]),str(struct.unpack('>q',w)[0]),True,True]
    except ValueError: want='E ValueError'
    except IndexError: want='E IndexError'
    c[kind]+=1
    if want!=got: c['DIFF '+kind]+=1; print(kind,repr(s),m,want,got) if c['DIFF '+kind]<5 else 0
print(dict(c))
