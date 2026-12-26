# makes questions for ciphers.omg with Python's cryptography, answers beside them
import os, random, json, hashlib, hmac
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms as A, modes as M
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives import padding, keywrap
from cryptography.hazmat.primitives.kdf.hkdf import HKDF
from cryptography.hazmat.primitives import hashes
R=random.Random(5); rb=lambda n: bytes(R.getrandbits(8) for _ in range(n)); h=lambda b:b.hex() or "-"
out=[]
HS={"sha1":hashes.SHA1(),"sha256":hashes.SHA256(),"sha384":hashes.SHA384(),"sha512":hashes.SHA512()}
for i in range(400):
    key=rb(R.choice([16,24,32])); iv=rb(16); t=rb(R.choice([0,1,15,16,17,31,32,33,R.randrange(200)]))
    p=padding.PKCS7(128).padder(); e=Cipher(A.AES(key),M.CBC(iv)).encryptor(); out.append(["cbc",h(key),h(iv),h(t),h(e.update(p.update(t)+p.finalize())+e.finalize())])
    c=iv if i%2 else b"\xff"*15+bytes([R.randrange(240,256)]); e=Cipher(A.AES(key),M.CTR(c)).encryptor(); out.append(["ctr",h(key),h(c),h(t),h(e.update(t)+e.finalize())])
    n=rb(R.choice([12,12,8,13,16,17,60])); a=rb(R.choice([0,5,16,40])); tl=R.choice([12,13,14,15,16])
    c=n if i%3 else b"\xff"*16
    e=Cipher(A.AES(key),M.GCM(c)).encryptor(); e.authenticate_additional_data(a); x=e.update(t)+e.finalize(); out.append(["gcm",h(key),h(c),h(a),h(t),str(tl),h(x+e.tag[:tl])])
    s=rb(8*R.randrange(2,9)); out.append(["kw",h(key),h(s),h(keywrap.aes_key_wrap(key,s))])
    f=R.choice(list(HS)); k=rb(R.choice([0,1,20,63,64,65,127,128,129,200])); out.append(["hmac",f,h(k),h(t),hmac.new(k,t,f).hexdigest()])
    n=R.choice([1,20,32,33,64,100,200]); out.append(["pbkdf2",f,h(k),h(iv),str(R.choice([1,2,3,50])),str(n)]); q=out[-1]; q.append(hashlib.pbkdf2_hmac(f,k,iv,int(q[4]),n).hex())
    out.append(["hkdf",f,h(k),h(a),h(t),str(n),HKDF(HS[f],n,a or None,t).derive(k).hex()])
open("/tmp/w/sub/ct.txt","w").write("\n".join(" ".join(x) for x in out)+"\n"); print(len(out))
