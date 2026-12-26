import json,urllib.request,base64,random,struct,concurrent.futures as cf,datetime,collections,pickle
from cryptography import x509
from cryptography.x509.oid import *
R=random.Random(7)
logs=['https://ct.cloudflare.com/logs/nimbus2027/','https://ct.cloudflare.com/logs/nimbus2026/','https://sphinx.ct.digicert.com/2027h1/','https://elephant2027h1.ct.sectigo.com/','https://tiger2027h1.ct.sectigo.com/','https://ct.googleapis.com/logs/us1/argon2027h1/']
def get(u): return json.load(urllib.request.urlopen(u,timeout=20))
def ents(a):
    l,s=a
    try: return get(f'{l}ct/v1/get-entries?start={s}&end={s+7}')['entries']
    except Exception as e: return []
jobs=[]
for l in logs:
    try: n=get(l+'ct/v1/get-sth')['tree_size']
    except Exception as e: print(l,e); continue
    jobs+=[(l,n-1-R.randrange(1,min(n-10,40_000_000))) for _ in range(40)]
certs=[]
with cf.ThreadPoolExecutor(12) as ex:
    for es in ex.map(ents,jobs):
        for e in es:
            li=base64.b64decode(e['leaf_input']); xd=base64.b64decode(e['extra_data'])
            t=struct.unpack('>H',li[10:12])[0]
            def v24(b,o): n=int.from_bytes(b[o:o+3],'big'); return b[o+3:o+3+n],o+3+n
            if t==0: der,_=v24(li,12); chain,_=v24(xd,0)
            else: continue   # a precertificate has no real signature of its own
            ch=[];o=0
            while o<len(chain): c,o=v24(chain,o); ch.append(c)
            certs.append([der]+ch)
pickle.dump(certs,open('certs.pkl','wb')); print(len(certs),'final certificates')
st=collections.Counter(); urls=collections.Counter(); iss=collections.Counter()
for ch in certs:
    try: c=x509.load_der_x509_certificate(ch[0])
    except Exception: st['bad']+=1; continue
    days=(c.not_valid_after_utc-c.not_valid_before_utc).total_seconds()/86400
    def ext(k):
        try: return c.extensions.get_extension_for_class(k).value
        except Exception: return None
    cdp=ext(x509.CRLDistributionPoints); aia=ext(x509.AuthorityInformationAccess); tf=ext(x509.TLSFeature)
    oc=bool(aia and any(a.access_method==AuthorityInformationAccessOID.OCSP for a in aia))
    st[('crl' if cdp else '-', 'ocsp' if oc else '-', 'short' if days<=10 else 'long')]+=1
    if tf: st['must-staple']+=1
    o=c.issuer.get_attributes_for_oid(NameOID.ORGANIZATION_NAME); iss[(o[0].value if o else '?')]+=1
    if cdp:
        st['points %d'%len(cdp)]+=1
        for p in cdp:
            for n in (p.full_name or []): urls[n.value]+=1
for k,v in st.most_common(): print(v,k)
print(iss.most_common(15)); print(len(urls)); json.dump(list(urls),open('urls.json','w'))
