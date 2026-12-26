import pickle,json,hashlib,base64,datetime,random,sys
from cryptography import x509
R=random.Random(3)
certs=pickle.load(open('/tmp/w/ct/certs.pkl','rb')); r=json.load(open('/tmp/w/ct/fetched.json'))
now=datetime.datetime.now(datetime.timezone.utc)
b64=lambda b: base64.b64encode(b).decode()
crls={}; lines=[]
for u,n,t in r:
    if n:
        f='/tmp/w/ct/crl/'+hashlib.sha256(u.encode()).hexdigest()[:16]; crls[u]=x509.load_der_x509_crl(open(f,'rb').read()); lines.append(f'file {u} {f}')
want=[]
for i,ch in enumerate(certs):
    if len(ch)<2: continue
    c=x509.load_der_x509_certificate(ch[0]); by=x509.load_der_x509_certificate(ch[1])
    urls=[]
    try:
        for p in c.extensions.get_extension_for_class(x509.CRLDistributionPoints).value: urls+=[n.value for n in p.full_name]
    except x509.ExtensionNotFound: pass
    w='not known'
    for u in urls:
        l=crls.get(u)
        if l is None or not l.is_signature_valid(by.public_key()) or l.next_update_utc<now or l.issuer!=c.issuer: w+=' '+str(l and l.next_update_utc)+str(l and l.is_signature_valid(by.public_key())); continue
        e=l.get_revoked_certificate_by_serial_number(c.serial_number)
        w='revoked' if e else f'not on the list of {len(l)}'
    want.append(f'{i} {w} must=false urls={len(urls)}'); lines.append(f'cert {i} {b64(ch[0])} {b64(ch[1])}')
open('/tmp/w/ct/real.txt','w').write('\n'.join(lines)); open('/tmp/w/ct/real.want','w').write('\n'.join(want)+'\n')
