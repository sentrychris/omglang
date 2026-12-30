import sys,random,struct,hashlib,hmac
from cryptography.hazmat.primitives.ciphers import Cipher,algorithms as A,modes as M
from cryptography.hazmat.primitives.ciphers.aead import AESGCM,ChaCha20Poly1305
from cryptography.hazmat.primitives.cmac import CMAC
from cryptography.hazmat.primitives.kdf.hkdf import HKDF
from cryptography.hazmat.primitives import hashes
R=random.Random(int(sys.argv[1])); N=int(sys.argv[2])
def b(n):
    k=R.randrange(8)
    if k==0: return b'\xff'*n
    if k==1: return b'\0'*n
    if k==2: return bytes(R.choice([0,255,1,128,127,254]) for _ in range(n))
    return R.randbytes(n)
def size():
    k=R.randrange(12)
    if k<6: return R.randrange(0,70)
    if k<10: return R.choice([63,64,65,127,128,129,191,192,193,255,256,257,383,384,385,511,512,513,1023,1024,1025])+R.randrange(-1,2)
    return R.choice([8191,8192,8193,16384,16385,8192+R.randrange(300)])
def rot(v,c): v&=0xffffffff; return ((v<<c)|(v>>(32-c)))&0xffffffff
def hch(k,n):
    s=list(struct.unpack('<4I',b'expand 32-byte k'))+list(struct.unpack('<8I',k))+list(struct.unpack('<4I',n))
    def q(a,b_,c,d):
        s[a]=(s[a]+s[b_])&0xffffffff; s[d]=rot(s[d]^s[a],16); s[c]=(s[c]+s[d])&0xffffffff; s[b_]=rot(s[b_]^s[c],12)
        s[a]=(s[a]+s[b_])&0xffffffff; s[d]=rot(s[d]^s[a],8); s[c]=(s[c]+s[d])&0xffffffff; s[b_]=rot(s[b_]^s[c],7)
    for _ in range(10):
        q(0,4,8,12);q(1,5,9,13);q(2,6,10,14);q(3,7,11,15);q(0,5,10,15);q(1,6,11,12);q(2,7,8,13);q(3,4,9,14)
    return struct.pack('<8I',*(s[0:4]+s[12:16]))
def enc(c,d): e=c.encryptor(); return e.update(d)+e.finalize()
D=['md5','sha1','sha224','sha256','sha384','sha512']; h=lambda x:x.hex()
for _ in range(N):
    k=R.choice(['gcm','gcm','chacha','xchacha','aes','aes','cmac','hash','hmac','pbkdf2','hkdf'])
    if k in('gcm','chacha','xchacha'):
        key=b(R.choice([16,24,32]) if k=='gcm' else 32); n=b(24 if k=='xchacha' else 12)
        if k=='xchacha' and R.random()<.4: n=b'\xff\xff\xff\xff'+n[4:]
        d=b(size()); e=b(R.choice([0,0,5,16,17,size()]))
        w=(AESGCM(key).encrypt(n,d,e) if k=='gcm' else ChaCha20Poly1305(key).encrypt(n,d,e) if k=='chacha' else ChaCha20Poly1305(hch(key,n[:16])).encrypt(b'\0'*4+n[16:],d,e))
        f=[k,h(key),h(n),h(d),h(e),str(R.randrange(1<<20)),h(w)]
    elif k=='aes':
        m=R.choice(['ecb','ctr','cbc','xts']); key=b(R.choice([16,24,32]))
        if m=='xts':
            key=R.randbytes(R.choice([32,64]))
        iv=b(16); 
        if R.random()<.3: iv=iv[:R.choice([0,4,8,12])].ljust(15,b'\xff')+bytes([R.randrange(240,256)])
        n=size()
        if m!='ctr': n=n//16*16
        if m=='xts' and n==0: n=16
        d=b(n); parts=[]; left=n
        while left>0 and len(parts)<6:
            p=R.randrange(0,left+1); p=p if m=='ctr' else p//16*16; parts.append(p); left-=p
        parts.append(left)
        w=enc(Cipher(A.AES(key),{'ecb':lambda:M.ECB(),'ctr':lambda:M.CTR(iv),'cbc':lambda:M.CBC(iv),'xts':lambda:M.XTS(iv)}[m]()),d)
        f=[k,m,h(key),h(iv),h(d),','.join(map(str,parts)),h(w)]
    elif k=='cmac':
        key=b(R.choice([16,24,32])); d=b(size()); c=CMAC(A.AES(key)); c.update(d); f=[k,h(key),h(d),h(c.finalize())]
    elif k=='hash': m=R.choice(D); d=b(size()); f=[k,m,h(d),str(R.randrange(len(d)+1)),hashlib.new(m,d).hexdigest()]
    elif k=='hmac': m=R.choice(D); key=b(size()%300); d=b(size()); f=[k,m,h(key),h(d),hmac.new(key,d,m).hexdigest()]
    elif k=='pbkdf2':
        m=R.choice(D); p=b(size()%300); s=b(size()%100); t=R.choice([1,2,3,50]); c=R.choice([1,16,20,32,33,64,65,100]); f=[k,m,h(p),h(s),str(t),str(c),hashlib.pbkdf2_hmac(m,p,s,t,c).hex()]
    else:
        m=R.choice(D); s=b(R.randrange(100)); key=b(1+size()%200); i=b(R.randrange(100)); c=R.choice([1,16,20,32,33,64,65,1000])
        H={'md5':hashes.MD5,'sha1':hashes.SHA1,'sha224':hashes.SHA224,'sha256':hashes.SHA256,'sha384':hashes.SHA384,'sha512':hashes.SHA512}[m]()
        f=[k,m,h(s),h(key),h(i),str(c),HKDF(H,c,s,i).derive(key).hex()]
    print('|'.join(f))
