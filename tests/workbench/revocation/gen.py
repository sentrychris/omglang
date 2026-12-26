# makes tests/browser/revoked.txt and want/revoked.txt
import base64,datetime,random,sys
from cryptography import x509
from cryptography.x509 import ocsp
from cryptography.x509.oid import *
from cryptography.hazmat.primitives import hashes,serialization
from cryptography.hazmat.primitives.asymmetric import ec,rsa,padding
D=datetime.datetime; U=datetime.timezone.utc
NOW=D.fromtimestamp(1_800_000_000,U); day=datetime.timedelta(days=1)
B=D(2026,12,25,tzinfo=U); E=D(2126,12,1,tzinfo=U)
b64=lambda b: base64.b64encode(b).decode()
def name(cn): return x509.Name([x509.NameAttribute(NameOID.ORGANIZATION_NAME,'OMG tests'),x509.NameAttribute(NameOID.COMMON_NAME,cn)])
out=[];want=[]; serial=[1000]
key=lambda: ec.generate_private_key(ec.SECP256R1())
def cert(cn,by,k,ca=False,urls=(),sign=True,serialno=None,staple=False,eku=None,until=E,subject=None,crl_sign=True,usage=None,crit=None):
    serial[0]+=1
    b=x509.CertificateBuilder().subject_name(subject or name(cn)).issuer_name(by[0].subject if by else name(cn)).public_key(k.public_key()).serial_number(serialno or serial[0]).not_valid_before(B).not_valid_after(until)
    if ca: b=b.add_extension(x509.BasicConstraints(True,None),True).add_extension(x509.KeyUsage(False,False,False,False,False,True,crl_sign,False,False),True)
    else:
        if usage!=False: b=b.add_extension(x509.SubjectAlternativeName([x509.DNSName('bank.test')]),False)
    if urls: b=b.add_extension(x509.CRLDistributionPoints([x509.DistributionPoint([x509.UniformResourceIdentifier(u)],None,None,None) for u in urls]),False)
    if staple: b=b.add_extension(x509.TLSFeature([x509.TLSFeatureType.status_request]),False)
    if eku: b=b.add_extension(x509.ExtendedKeyUsage(eku),False)
    if crit: b=b.add_extension(x509.UnrecognizedExtension(ObjectIdentifier('1.2.3.4'),b'\x05\x00'),True)
    c=b.sign(by[1] if by else k,hashes.SHA256()); return (c,k)
der=lambda c: c[0].public_bytes(serialization.Encoding.DER)
defs={}
def define(kind,n,b):
    assert n not in defs; defs[n]=b; out.append(f'{kind} {n} {b64(b)}')
def note(t): out.append('# '+t)
A='http://lists.test/a.crl'; Z='http://lists.test/z.crl'; RL='http://lists.test/root.crl'
root=cert('OMG Revoking Root',None,key(),ca=True); iss=cert('OMG Revoking Issuer',root,key(),ca=True,urls=[RL])
nolist=cert('OMG Issuer Without Lists',root,key(),ca=True,crl_sign=False)
rk=rsa.generate_private_key(65537,2048); riss=cert('OMG RSA Issuer',root,rk,ca=True)
other=cert('OMG Revoking Issuer',root,key(),ca=True)   # the same name, another key
renamed=cert('OMG Renamed Issuer',root,iss[1],ca=True)   # the same key, another name
leaf=cert('bank.test',iss,key(),urls=[A]); big=cert('bank.test',iss,key(),urls=[A],serialno=0xF1<<120|77); two=cert('bank.test',iss,key(),urls=['ldap://lists.test/a',A,Z])
plain=cert('bank.test',iss,key()); must=cert('bank.test',iss,key(),staple=True)
nl=cert('bank.test',nolist,key(),urls=[A]); rl=cert('bank.test',riss,key(),urls=[A])
define('trust','root',der(root))
for n,c in dict(issuer=iss,issuerWithoutLists=nolist,rsaIssuer=riss,leaf=leaf,bigNumber=big,twoAddresses=two,noAddress=plain,must=must,byWithoutLists=nl,byRsa=rl).items(): define('cert',n,der(c))
REV=D(2027,1,5,12,0,0,tzinfo=U)
def crl(by,serials=(),frm=NOW-day,to=NOW+6*day,exts=(),entry=(),signer=None,h=hashes.SHA256(),pad=None):
    b=x509.CertificateRevocationListBuilder().issuer_name(by[0].subject).last_update(frm).next_update(to)
    for s in serials:
        r=x509.RevokedCertificateBuilder().serial_number(s).revocation_date(REV)
        for e,c in entry: r=r.add_extension(e,c)
        b=b.add_revoked_certificate(r.build())
    for e,c in exts: b=b.add_extension(e,c)
    kw={'rsa_padding':pad} if pad else {}
    return b.sign((signer or by)[1],h,**kw).public_bytes(serialization.Encoding.DER)
def idp(url=None,**k):
    a=dict(only_contains_user_certs=False,only_contains_ca_certs=False,only_some_reasons=None,indirect_crl=False,only_contains_attribute_certs=False); a.update(k)
    return (x509.IssuingDistributionPoint([x509.UniformResourceIdentifier(url)] if url else None,None,**a),True)
L=leaf[0].serial_number; many=[5,300,70000]; num=(x509.CRLNumber(7),False)
some=frozenset([x509.ReasonFlags.key_compromise])
def case(n,chain,ans,lists,verdict,word='case'):
    out.append(f'{word} {n} {",".join(chain)} {ans or "-"} '+' '.join(f'{u}={l}' for u,l in lists)); out[-1]=out[-1].rstrip(); want.append(f'{n}: {verdict}')
C=['leaf','issuer']
def g(n,rootn='not known'): return f'bank.test: {n}; OMG Revoking Issuer: {rootn}'
RV='its certificate (bank.test) was revoked by OMG Revoking Issuer on 5 January 2027'
def lst(n,b,verdict,chain=C,url=A,more=()):
    define('list',n,b); case('list-'+n,chain,None,[(url,n)]+list(more),verdict)
clean=crl(iss,many,exts=[num,idp(A,only_contains_user_certs=True)])
lst('without-it',clean,g('not on the list of 3'))
lst('with-it',crl(iss,many+[L]),RV)
lst('empty',crl(iss),g('not on the list of 0'))
lst('about-its-piece',crl(iss,many+[L],exts=[num,idp(A,only_contains_user_certs=True)]),RV)
lst('with-reasons',crl(iss,[4,L],entry=[(x509.CRLReason(x509.ReasonFlags.key_compromise),False)]),RV)
lst('with-a-big-number',crl(iss,[77,0xF1<<120|77]),RV,chain=['bigNumber','issuer'])
lst('with-a-number-that-only-ends-alike',crl(iss,[1<<64|L,L<<8]),g('not on the list of 2'))
def unsure():
    o=lambda n: bytes.fromhex('06082a8648ce3d0403')+bytes([n]); d=crl(iss,[L]); t=x509.load_der_x509_crl(d).tbs_certlist_bytes; n=t.replace(o(2),o(3)); assert n!=t
    alg=b'\x30\x0a'+o(2); sg=iss[1].sign(n,ec.ECDSA(hashes.SHA256())); body=n+alg+b'\x03'+bytes([len(sg)+1,0])+sg
    m=len(body).to_bytes(2,'big').lstrip(b'\0'); return b'\x30'+bytes([0x80+len(m)])+m+body
for n,b in dict([
 ('of-another-piece',crl(iss,many,exts=[idp(Z)])),
 ('about-authorities-only',crl(iss,many,exts=[idp(A,only_contains_ca_certs=True)])),
 ('about-attributes',crl(iss,[L],exts=[idp(A,only_contains_attribute_certs=True)])),
 ('for-some-reasons',crl(iss,[L],exts=[idp(A,only_some_reasons=some)])),
 ('that-speaks-for-others',crl(iss,[L],exts=[idp(A,indirect_crl=True)])),
 ('of-changes-only',crl(iss,[L],exts=[(x509.DeltaCRLIndicator(3),True)])),
 ('with-a-condition-in-an-entry',crl(iss,[4,L],entry=[(x509.CertificateIssuer([x509.DirectoryName(name('Somebody'))]),True)])),
 ('out-of-date',crl(iss,[L],frm=NOW-9*day,to=NOW-day)),
 ('from-the-future',crl(iss,[L],frm=NOW+day)),
 ('of-somebody-else',crl(root,[L])),
 ('under-another-name',crl(renamed,[L])),
 ('that-is-not-sure-how-it-is-signed',unsure()),
 ('signed-by-somebody-else',crl(iss,[L],signer=other)),
]).items(): lst(n,b,g('not known'))
x=bytearray(crl(iss,many)); i=bytes(x).index(b'\x02\x02\x01\x2c')+3; x[i]^=1; lst('altered',bytes(x),g('not known'))
x=crl(iss,[L]); lst('cut-short',x[:-9],g('not known')); lst('with-more-behind-it',x+b'\0',g('not known'))
lst('by-one-who-may-not',crl(nolist,[nl[0].serial_number]),'bank.test: not known; OMG Issuer Without Lists: not known',chain=['byWithoutLists','issuerWithoutLists'])
R='its certificate (bank.test) was revoked by OMG RSA Issuer on 5 January 2027'
lst('signed-with-RSA',crl(riss,[rl[0].serial_number],h=hashes.SHA384()),R,chain=['byRsa','rsaIssuer'])
lst('signed-with-PSS',crl(riss,[rl[0].serial_number],pad=padding.PSS(padding.MGF1(hashes.SHA256()),32)),R,chain=['byRsa','rsaIssuer'])
def sha1():
    o=lambda n: bytes.fromhex('06092a864886f70d0101')+bytes([n]); d=crl(riss,[rl[0].serial_number]).replace(o(11),o(5)); t=x509.load_der_x509_crl(d).tbs_certlist_bytes
    return d[:-256]+rk.sign(t,padding.PKCS1v15(),hashes.SHA1())
lst('signed-with-SHA-1',sha1(),'bank.test: not known; OMG RSA Issuer: not known',chain=['byRsa','rsaIssuer'])
case('no-list-to-be-had',C,None,[],g('not known'))
case('no-address-of-a-list',['noAddress','issuer'],None,[],g('not known'))
case('the-second-address-will-do',['twoAddresses','issuer'],None,[(Z,'with-it2')],RV.replace('x','x')); define('list','with-it2',crl(iss,[two[0].serial_number]))
out[-1],out[-2]=out[-2],out[-1]
define('list','of-the-root',crl(root,[iss[0].serial_number]))
case('issuer-revoked',C,None,[(A,'without-it'),(RL,'of-the-root')],'its certificate (OMG Revoking Issuer) was revoked by OMG Revoking Root on 5 January 2027')
define('list','of-the-root-without-it',crl(root,[3],exts=[idp(RL,only_contains_ca_certs=True)]))
case('both-looked-up',C,None,[(A,'without-it'),(RL,'of-the-root-without-it')],g('not on the list of 3','not on the list of 1'))
define('list','of-the-root-about-servers',crl(root,[iss[0].serial_number],exts=[idp(RL,only_contains_user_certs=True)]))
case('issuer-on-a-list-about-servers',C,None,[(A,'without-it'),(RL,'of-the-root-about-servers')],g('not on the list of 3'))
# what is kept from one time to the next
RV2=RV
case('kept-list',C,None,[(A,'with-it')],RV); case('kept-list-needs-no-line',C,None,[],RV,'then+3600')
define('list','older-without-it',crl(iss,frm=NOW-3*day,to=NOW+6*day)); define('list','newer-without-it',crl(iss,frm=NOW+day/2,to=NOW+6*day))
case('kept-list-is-not-traded-for-an-older-one',C,None,[(A,'older-without-it')],RV,'then+86400')
case('kept-list-is-traded-for-a-newer-one',C,None,[(A,'newer-without-it')],g('not on the list of 0'),'then+601')
case('list-that-could-not-be-had',C,None,[],g('not known')); case('is-not-asked-for-again-at-once',C,None,[(A,'with-it')],g('not known'),'then+599'); case('but-after-ten-minutes',C,None,[(A,'with-it')],RV,'then+1')
case('first-address-has-an-old-list',['twoAddresses','issuer'],None,[(A,'without-it')],g('not on the list of 3')); case('and-the-second-a-newer-one',['twoAddresses','issuer'],None,[(Z,'with-it2')],RV,'then+90000')
case('a-list-from-the-day-before-will-do',C,None,[(A,'without-it')],g('not on the list of 3')); case('when-there-is-no-newer-one',C,None,[],g('not on the list of 3'),'then+90000')
# dates of entries that are odd
def redate(new):
    d=crl(iss,[L]); t=x509.load_der_x509_crl(d).tbs_certlist_bytes; n=t.replace(b'270105120000Z',new); assert n!=t and len(new)==13
    alg=b'\x30\x0a'+bytes.fromhex('06082a8648ce3d040302'); sg=iss[1].sign(n,ec.ECDSA(hashes.SHA256())); body=n+alg+b'\x03'+bytes([len(sg)+1,0])+sg
    m=len(body).to_bytes(2,'big').lstrip(b'\0'); return b'\x30'+bytes([0x80+len(m)])+m+body
lst('with-it-since-1970',redate(b'700101000000Z'),RV.replace('5 January 2027','1 January 1970'))
lst('with-it-since-no-date',redate(b'2701051200+01'),RV.split(' on ')[0])
# two ways up: the same issuer has certificates from two authorities
root2=cert('OMG Second Root',None,key(),ca=True); define('trust','root2',der(root2))
iss2=cert('OMG Revoking Issuer',root2,iss[1],ca=True); define('cert','issuerBySecond',der(iss2))
case('issuer-revoked-by-one-of-two',['leaf','issuer','issuerBySecond'],None,[(A,'without-it'),(RL,'of-the-root')],g('not on the list of 3'))
case('issuer-remembered-as-revoked',C,None,[(A,'without-it'),(RL,'of-the-root')],'its certificate (OMG Revoking Issuer) was revoked by OMG Revoking Root on 5 January 2027','then+60')
# certificates that say more about lists than is understood, and insist
point=lambda **k: x509.DistributionPoint(**{**dict(full_name=[x509.UniformResourceIdentifier(A)],relative_name=None,reasons=None,crl_issuer=None),**k})
def insists(n,e,verdict,crit=True):
    serial[0]+=1; k=key()
    b=x509.CertificateBuilder().subject_name(name('bank.test')).issuer_name(iss[0].subject).public_key(k.public_key()).serial_number(serial[0]).not_valid_before(B).not_valid_after(E).add_extension(x509.SubjectAlternativeName([x509.DNSName('bank.test')]),False).add_extension(e,crit)
    define('cert',n,b.sign(iss[1],hashes.SHA256()).public_bytes(serialization.Encoding.DER)); case(n,[n,'issuer'],None,[(A,'without-it')],verdict)
UK='its certificate sets a condition this browser does not know'
insists('insists-on-a-list',x509.CRLDistributionPoints([point()]),g('not on the list of 3'))
insists('insists-on-a-list-for-some-reasons',x509.CRLDistributionPoints([point(),point(reasons=some)]),UK)
insists('names-a-list-for-some-reasons',x509.CRLDistributionPoints([point(reasons=some)]),g('not known'),False)
insists('insists-on-a-list-by-others',x509.CRLDistributionPoints([point(crl_issuer=[x509.DirectoryName(name('Somebody'))])]),UK)
insists('insists-on-a-feature-of-TLS',x509.TLSFeature([x509.TLSFeatureType.status_request_v2]),UK)
insists('names-a-feature-of-TLS',x509.TLSFeature([x509.TLSFeatureType.status_request_v2]),g('not known'),False)
# --- answers
S=ocsp.OCSPCertStatus
def ans(c,by,status=S.GOOD,frm=NOW-day/24,to=NOW+6*day,signer=None,alg=hashes.SHA1(),certs=None,h=hashes.SHA256(),ext=None):
    b=ocsp.OCSPResponseBuilder().add_response(cert=c[0],issuer=by[0],algorithm=alg,cert_status=status,this_update=frm,next_update=to,revocation_time=REV if status==S.REVOKED else None,revocation_reason=x509.ReasonFlags.key_compromise if status==S.REVOKED else None)
    s=signer or by; b=b.responder_id(ocsp.OCSPResponderEncoding.HASH if signer else ocsp.OCSPResponderEncoding.NAME,s[0])
    if certs: b=b.certificates([q[0] for q in certs])
    if ext: b=b.add_extension(*ext)
    return b.sign(s[1],h).public_bytes(serialization.Encoding.DER)
OK='good by the answer the server sent'
def an(n,b,verdict,chain=C): define('answer','says-'+n,b); case('answer-'+n,chain,'says-'+n,[],verdict)
OS=ExtendedKeyUsageOID.OCSP_SIGNING
helper=cert('OMG Answers',iss,key(),eku=[OS],usage=False); late=cert('OMG Answers',iss,key(),eku=[OS],usage=False,until=NOW-day)
nohelp=cert('OMG Answers',iss,key(),eku=[ExtendedKeyUsageOID.SERVER_AUTH],usage=False); foreign=cert('OMG Answers',other,key(),eku=[OS],usage=False)
oddh=cert('OMG Answers',iss,key(),eku=[OS],usage=False,crit=True)
an('good',ans(leaf,iss),g(OK)); an('good-by-SHA-256',ans(leaf,iss,alg=hashes.SHA256()),g(OK)); an('revoked',ans(leaf,iss,S.REVOKED),RV)
def oddly():
    d=ans(rl,riss,S.REVOKED); t=ocsp.load_der_ocsp_response(d).tbs_response_bytes; n=t.replace(b'20270105120000Z',b'20270105120000+'); assert n!=t and t in d and len(ocsp.load_der_ocsp_response(d).signature)==256
    return d.replace(t,n)[:-256]+rk.sign(n,padding.PKCS1v15(),hashes.SHA256())
an('revoked-since-no-date',oddly(),R.split(' on ')[0],chain=['byRsa','rsaIssuer'])
an('unknown',ans(leaf,iss,S.UNKNOWN),g('not known')); an('out-of-date',ans(leaf,iss,frm=NOW-9*day,to=NOW-day),g('not known')); an('from-the-future',ans(leaf,iss,frm=NOW+day),g('not known'))
an('without-an-end',ans(leaf,iss,to=None),g('not known'))
an('about-another',ans(big,iss),g('not known')); an('of-the-issuers-namesake',ans(leaf,other),g('not known')); an('about-the-same-number-of-the-namesake',ans(leaf,other,signer=iss),g('not known')); an('about-the-same-number-of-the-renamed',ans(cert('bank.test',renamed,key(),serialno=L),renamed),g('not known')); an('signed-by-the-namesake',ans(leaf,iss,signer=other),g('not known'))
an('by-a-helper',ans(leaf,iss,signer=helper,certs=[helper]),g(OK)); an('revoked-by-a-helper',ans(leaf,iss,S.REVOKED,signer=helper,certs=[nohelp,helper]),RV)
an('by-a-helper-not-named',ans(leaf,iss,signer=helper),g('not known')); an('by-a-helper-that-ran-out',ans(leaf,iss,signer=late,certs=[late]),g('not known'))
an('by-one-who-is-no-helper',ans(leaf,iss,signer=nohelp,certs=[nohelp]),g('not known')); an('by-a-helper-of-somebody-else',ans(leaf,iss,signer=foreign,certs=[foreign]),g('not known'))
an('by-a-helper-with-a-condition',ans(leaf,iss,signer=oddh,certs=[oddh]),g('not known')); an('by-the-certificate-itself',ans(leaf,iss,signer=leaf,certs=[leaf]),g('not known'))
an('with-a-nonce',ans(leaf,iss,ext=(x509.OCSPNonce(b'12345678'),False)),g(OK)); an('with-a-condition',ans(leaf,iss,ext=(x509.OCSPNonce(b'12345678'),True)),g('not known'))
x=bytearray(ans(leaf,iss)); i=bytes(x).index(b'\x0a\x01\0')+2; x[i]=2; an('that-says-it-failed',bytes(x),g('not known'))
x=bytearray(ans(leaf,iss)); i=bytes(x).index(b'\x80\x00\x18'); x[i]=0x82; an('altered',bytes(x),g('not known'))
an('try-later',ocsp.OCSPResponseBuilder.build_unsuccessful(ocsp.OCSPResponseStatus.TRY_LATER).public_bytes(serialization.Encoding.DER),g('not known'))
x=ans(leaf,iss); an('cut-short',x[:-5],g('not known'))
case('answer-of-no-use-and-a-list',C,'says-try-later',[(A,'with-it')],RV)
case('good-answer-saves-the-list',C,'says-good',[(A,'with-it')],g(OK))
case('a-list-that-knows-better',C,None,[(A,'with-it')],RV); case('is-heard-although-the-answer-is-good',C,'says-good',[],RV,'then+60')
an('from-the-day-before',ans(leaf,iss,frm=NOW-30*day/24),g(OK)); case('a-list-knows-better-than-an-old-answer',C,'says-from-the-day-before',[(A,'with-it')],RV)
case('a-list-agrees-with-an-old-answer',C,'says-from-the-day-before',[(A,'without-it')],g('not on the list of 3'))
MS='its certificate promises proof that it was not revoked, and the server sent none'
an('for-one-that-must',ans(must,iss),g(OK),chain=['must','issuer']); an('unknown-for-one-that-must',ans(must,iss,S.UNKNOWN),MS,chain=['must','issuer']); case('none-for-one-that-must',['must','issuer'],None,[],MS)
head='''# Certificates, lists of revoked ones and answers about them, all in DER and
# base64, and the cases made of them: `case NAME CHAIN ANSWER ADDRESS=LIST...`
# with "-" for no answer; "then+N" goes on N seconds
# after the case before it, with what the browser kept. README.md says how they were made, want/revoked.txt
# has the verdicts.'''
open('/tmp/w/rev/tests/browser/revoked.txt','w').write(head+'\n'+'\n'.join(out)+'\n'); open('/tmp/w/rev/tests/browser/want/revoked.txt','w').write('\n'.join(want)+'\n')
print(len(want),'cases',len(out),'lines',sum(map(len,out)))
