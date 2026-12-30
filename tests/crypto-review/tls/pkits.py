import glob,os,base64,sys
from cryptography import x509
from cryptography.hazmat.primitives.serialization import Encoding
D=sys.argv.pop(1).rstrip('/')+'/'     # the folder PKITS_data/certs of the package cryptography_vectors
ders={}
for f in sorted(glob.glob(D+'*.crt')):
    ders[os.path.basename(f)[:-4]]=open(f,'rb').read()
import warnings; warnings.filterwarnings('ignore')
certs={}
bad=[]
for n,d in ders.items():
    try:
        c=x509.load_der_x509_certificate(d); certs[n]=(c.subject.public_bytes(),c.issuer.public_bytes(),d)
    except Exception as e: bad.append((n,str(e)[:80]))
print(len(certs),'read, not read:',bad,file=sys.stderr)
ta=[d for n,(s,i,d) in certs.items() if n=='TrustAnchorRootCertificate'][0]
import unicodedata
def norm(s): return bytes(b for b in s.lower() if b!=32)
by={}
for n,(s,i,d) in certs.items(): by.setdefault(norm(s),[]).append((n,i,d))
b=lambda d:base64.b64encode(d).decode()
out=[]
for n,(s,i,d) in sorted(certs.items()):
    if 'EE' not in n and not n.startswith(('Valid','Invalid')) : continue
    if 'CA' in n and not ('EE' in n): continue
    if n.endswith(('CACert','CRLCert')): continue
    chain=[d]; todo=[i]; seen=set()
    while todo:
        x=norm(todo.pop(0))
        if x in seen: continue
        seen.add(x)
        for m,j,e in by.get(x,[]):
            if m=='TrustAnchorRootCertificate' or m.endswith('EE'): continue
            if e not in chain: chain.append(e); todo.append(j)
    out.append('%s||x|%s|%s|%s'%(n,b(ta),','.join(map(b,chain)),'good' if n.startswith('Valid') else 'bad'))
open('pkits.txt','w').write('\n'.join(out)+'\n')
print(len(out),file=sys.stderr)
