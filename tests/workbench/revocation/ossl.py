import base64,subprocess,os,re
from cryptography import x509
from cryptography.hazmat.primitives.serialization import Encoding
T='/tmp/w/ct/o/'; os.makedirs(T,exist_ok=True); d={}; want={}
for l in open('/tmp/w/rev/tests/browser/want/revoked.txt'): k,v=l.rstrip('\n').split(': ',1); want[k]=v
def pem(b,k): return f'-----BEGIN {k}-----\n'+base64.encodebytes(b).decode()+f'-----END {k}-----\n'
for l in open('/tmp/w/rev/tests/browser/revoked.txt'):
    p=l.split()
    if p[0]=='#': continue
    if p[0]!='case': d[p[1]]=base64.b64decode(p[2]); continue
    ch=p[2].split(',')
    open(T+'root','w').write(pem(d['root'],'CERTIFICATE')); open(T+'leaf','w').write(pem(d[ch[0]],'CERTIFICATE')); open(T+'iss','w').write(pem(d[ch[1]],'CERTIFICATE'))
    if p[3]=='-':
        c=['openssl','verify','-CAfile',T+'root','-untrusted',T+'iss','-attime','1800000000','-crl_check','-extended_crl']
        for q in p[4:]:
            f=T+'crl'+str(len(c)); open(f,'w').write(pem(d[q.split('=')[1]],'X509 CRL')); c+=['-CRLfile',f]
    else:
        open(T+'resp','wb').write(d[p[3]])
        c=['openssl','ocsp','-respin',T+'resp','-issuer',T+'iss','-cert',T+'leaf','-CAfile',T+'root','-verify_other',T+'iss','-no_nonce','-attime','1800000000','-status_age','1000000000']
        c=['openssl','ocsp','-respin',T+'resp','-issuer',T+'iss','-cert',T+'leaf','-CAfile',T+'root','-verify_other',T+'iss','-no_nonce','-attime','1800000000','-no-CApath']
    r=subprocess.run(c+([T+'leaf'] if c[1]=='verify' else []),capture_output=True,text=True)
    t=(r.stdout+r.stderr).replace(T,''); t=re.sub(r'[0-9A-F]{16}:|\s+',' ',t).strip()
    m=re.findall(r'error \d+ at \d depth lookup: [^:]*?(?= O = | error|$)',t) if c[1]=='verify' else None
    print(f"{p[1]:45} {want[p[1]][:62]:62} | {(m and '; '.join(m)[:140]) or t[:170]}")
