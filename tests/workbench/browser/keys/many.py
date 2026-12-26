import random, subprocess, sys
from cryptography.hazmat.primitives.asymmetric import rsa, ec, padding as P, utils
from cryptography.hazmat.primitives import hashes as h, serialization as S
H={"sha1":h.SHA1,"sha256":h.SHA256,"sha384":h.SHA384,"sha512":h.SHA512}; R=random.Random(int(sys.argv[1])); L=[]
rb=lambda n: bytes(R.getrandbits(8) for _ in range(n)); x=lambda b:b.hex() or "-"
der=lambda k:x(k.private_bytes(S.Encoding.DER,S.PrivateFormat.PKCS8,S.NoEncryption()))
for i in range(12):
    k=rsa.generate_private_key(R.choice([3,65537]),R.choice([1024,1032,1536,2048]))
    for j in range(6):
        a=R.choice(list(H)); m=rb(R.randrange(100)); L.append(["old",der(k),a,x(m),x(k.sign(m,P.PKCS1v15(),H[a]()))])
        n=(k.key_size+7)//8; sl=R.choice([0,1,20,32,n-2-H[a].digest_size if n-2-H[a].digest_size>0 else 0]); 
        if k.key_size%8==1: sl=0
        try: L.append(["pss",der(k),a,x(m),x(k.sign(m,P.PSS(P.MGF1(H[a]()),sl),H[a]())),str(sl)])
        except ValueError: pass
        room=n-2*H[a].digest_size-2
        if room>=0: t=rb(R.choice([0,1,room])); l=rb(R.choice([0,7])); L.append(["oaep",der(k),a,x(t),x(k.public_key().encrypt(t,P.OAEP(P.MGF1(H[a]()),H[a](),l or None))),x(l)])
for c in [ec.SECP256R1(),ec.SECP384R1(),ec.SECP521R1()]:
    for i in range(25):
        k=ec.generate_private_key(c); o=ec.generate_private_key(c); a=R.choice(list(H)); m=rb(40); n=(c.key_size+7)//8; r,s=utils.decode_dss_signature(k.sign(m,ec.ECDSA(H[a]())))
        L.append(["ecdsa",der(k),a,x(m),x(r.to_bytes(n,"big")+s.to_bytes(n,"big"))])
        pt=o.public_key().public_bytes(S.Encoding.X962,R.choice([S.PublicFormat.UncompressedPoint,S.PublicFormat.CompressedPoint])); L.append(["ecdh",der(k),x(pt),"-",x(k.exchange(ec.ECDH(),o.public_key()))])
open(sys.argv[2],"w").write("\n".join(" ".join(z) for z in L)+"\n"); print(len(L))
