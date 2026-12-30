import hashlib,hmac,sys,zlib
b=n=0
def u(x): return bytes.fromhex(x)
for l in sys.stdin:
    w=l.rstrip('\n').split(' '); n+=1; ok=True
    if w[0]=='H': ok=hashlib.new(w[1],u(w[2])).hexdigest()==w[3]
    elif w[0]=='M': ok=hmac.new(u(w[2]),u(w[3]),w[1]).hexdigest()==w[4]
    elif w[0]=='P': ok=hashlib.pbkdf2_hmac(w[1],u(w[2]),u(w[3]),int(w[4]),int(w[5])).hex()==w[6]
    elif w[0]=='K':
        prk=hmac.new(u(w[2]),u(w[3]),w[1]).digest(); t=o=b''; i=1
        while len(o)<int(w[4]): t=hmac.new(prk,t+u(w[2])[:9]+bytes([i]),w[1]).digest(); o+=t; i+=1
        ok=o[:int(w[4])].hex()==w[5]
    elif w[0]=='C':
        a=u(w[1]); h=0xcbf29ce484222325
        for c in a: h=((h^c)*0x100000001b3)&(2**64-1)
        ok=zlib.crc32(a)==int(w[2])==int(w[3]) and w[4]=='true' and int(w[6])%2**64==h
    else: print(l[:200])
    if not ok:
        b+=1
        if b<5: print(l[:300])
print(n,b)
