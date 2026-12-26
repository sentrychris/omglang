from cryptography.hazmat.primitives.serialization import load_der_private_key as L
from cryptography.hazmat.primitives.asymmetric import ec, padding as P, utils
from cryptography.hazmat.primitives import hashes as h
D='/tmp/w/sub/'; r=lambda f: open(D+f,'rb').read(); m=b"some text"
for c in ["p256","p384","p521"]:
    k=L(r(c+".der"),None); s=r(c+".sig"); n=len(s)//2
    k.public_key().verify(utils.encode_dss_signature(int.from_bytes(s[:n],'big'),int.from_bytes(s[n:],'big')),m,ec.ECDSA(h.SHA256())); print(c,"ok",k.key_size)
for b in [1024,2048]:
    k=L(r(f"r{b}.der"),None); k.public_key().verify(r(f"r{b}.sig_"),m,P.PKCS1v15(),h.SHA256()); k.public_key().verify(r(f"r{b}.pss"),m,P.PSS(P.MGF1(h.SHA384()),20),h.SHA384())
    print(b,"ok",k.decrypt(r(f"r{b}.hid"),P.OAEP(P.MGF1(h.SHA1()),h.SHA1(),m)))
