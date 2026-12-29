#!/usr/bin/env python3
"""Makes the signed documents and the files with keys in tests/pdf/signed.

    python3 tests/pdf/make_signed.py tests/pdf/signed

It wants pyHanko, cryptography and the program openssl. All people, keys and
authorities in these files are made up here, and good for nothing else. The
passwords are "whale" for ada and old, and "Grüße 鯨" for eve.
"""
import hashlib, io, logging, os, re, subprocess, sys, tempfile

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import padding
from cryptography.hazmat.primitives.serialization import load_pem_private_key
from pyhanko.keys import load_cert_from_pemder, load_private_key_from_pemder
from pyhanko.pdf_utils import generic
from pyhanko.pdf_utils.incremental_writer import IncrementalPdfFileWriter
from pyhanko.sign import signers, timestamps
from pyhanko.sign.fields import MDPPerm, SigFieldSpec, SigSeedSubFilter, append_signature_field
from pyhanko_certvalidator import ValidationContext
from pyhanko_certvalidator.registry import SimpleCertificateStore

logging.disable(logging.CRITICAL)
OUT = os.path.abspath(sys.argv[1])
DAYS = '18250'
os.chdir(tempfile.mkdtemp())


def run(*args):
    return subprocess.run(args, check=True, capture_output=True).stdout


def ssl(*args):
    return run('openssl', *args)


# --- an authority, one that it vouches for, two people and a clock

def authority(name, called, up):
    open(name + '.ext', 'w').write('basicConstraints=critical,CA:TRUE\nkeyUsage=critical,keyCertSign,cRLSign\nsubjectKeyIdentifier=hash\n')
    ssl('req', '-newkey', 'rsa:2048', '-nodes', '-keyout', name + '.key', '-out', name + '.csr', '-subj', '/C=AT/O=Example Trust/CN=' + called)
    sign = ['-CA', up + '.pem', '-CAkey', up + '.key', '-CAcreateserial'] if up else ['-signkey', name + '.key']
    ssl('x509', '-req', '-in', name + '.csr', *sign, '-days', DAYS, '-extfile', name + '.ext', '-out', name + '.pem')


def person(name, called, use, *key):
    open(name + '.ext', 'w').write('keyUsage=critical,digitalSignature,nonRepudiation\nextendedKeyUsage=' + use + '\nsubjectKeyIdentifier=hash\n')
    ssl('req', '-newkey', *key, '-nodes', '-keyout', name + '.key', '-out', name + '.csr', '-utf8', '-subj', f'/C=AT/O=Büro/CN={called}/emailAddress={name}@example.org')
    ssl('x509', '-req', '-in', name + '.csr', '-CA', 'mid.pem', '-CAkey', 'mid.key', '-CAcreateserial', '-days', DAYS, '-extfile', name + '.ext', '-out', name + '.pem')


authority('root', 'Example Root', '')
authority('mid', 'Example People', 'root')
person('ada', 'Ada Lovelace', 'emailProtection', 'rsa:2048')
person('eve', 'Ève Жук', 'emailProtection', 'ec', '-pkeyopt', 'ec_paramgen_curve:P-384')
person('clock', 'Example Clock', 'critical,timeStamping', 'rsa:2048')
open('chain.pem', 'w').write(open('mid.pem').read() + open('root.pem').read())
export = ['pkcs12', '-export', '-certfile', 'chain.pem']
ssl(*export, '-inkey', 'ada.key', '-in', 'ada.pem', '-passout', 'pass:whale', '-name', 'Ada', '-out', 'ada.p12')
ssl(*export, '-legacy', '-inkey', 'ada.key', '-in', 'ada.pem', '-passout', 'pass:whale', '-name', 'Ada', '-out', 'old.p12')
ssl(*export, '-inkey', 'eve.key', '-in', 'eve.pem', '-passout', 'pass:Grüße 鯨', '-name', 'Eve', '-out', 'eve.p12')
ssl('x509', '-in', 'root.pem', '-outform', 'DER', '-out', 'root.der')
for name in ['ada.p12', 'old.p12', 'eve.p12', 'root.der']:
    open(os.path.join(OUT, name), 'wb').write(open(name, 'rb').read())


# --- the document

def plain():
    text = b'BT /F 12 Tf 20 250 Td (Whales are singing) Tj ET'
    objects = [b'<< /Type /Catalog /Pages 2 0 R >>', b'<< /Type /Pages /Count 1 /Kids [3 0 R] >>',
               b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 300] /Contents 4 0 R /Resources << /Font << /F 5 0 R >> >> >>',
               b'<< /Length %d >>\nstream\n%s\nendstream' % (len(text), text), b'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>']
    out, where = b'%PDF-1.7\n', []
    for i, o in enumerate(objects):
        where.append(len(out))
        out += b'%d 0 obj\n%s\nendobj\n' % (i + 1, o)
    table = b''.join(b'%010d 00000 n \n' % w for w in where)
    return out + b'xref\n0 %d\n0000000000 65535 f \n%strailer\n<< /Size %d /Root 1 0 R /ID [<%s> <%s>] >>\nstartxref\n%d\n%%%%EOF\n' % (
        len(where) + 1, table, len(where) + 1, b'0' * 32, b'0' * 32, len(out))


def cert(name): return load_cert_from_pemder(name + '.pem')


def others():
    s = SimpleCertificateStore()
    s.register(cert('mid'))
    s.register(cert('root'))
    return s


def signer(name, pss=False):
    return signers.SimpleSigner(signing_cert=cert(name), signing_key=load_private_key_from_pemder(name + '.key', None), cert_registry=others(), prefer_pss=pss)


clock = timestamps.DummyTimeStamper(tsa_cert=cert('clock'), tsa_key=load_private_key_from_pemder('clock.key', None), certs_to_embed=others())


def sign(b, who, name, stamp=None, box=None, room=7000, **more):
    w = IncrementalPdfFileWriter(io.BytesIO(b))
    if box:
        append_signature_field(w, SigFieldSpec(name, box=box))
    out = io.BytesIO()
    meta = signers.PdfSignatureMetadata(field_name=name, md_algorithm=more.pop('md', 'sha256'), **more)
    signers.PdfSigner(meta, signer=who, timestamper=stamp).sign_pdf(w, output=out, bytes_reserved=room * 2)
    return out.getvalue()


def note(b):
    w = IncrementalPdfFileWriter(io.BytesIO(b))
    page = w.root['/Pages']['/Kids'][0]
    N = generic.pdf_name
    a = generic.DictionaryObject({N('/Type'): N('/Annot'), N('/Subtype'): N('/Text'), N('/Contents'): generic.pdf_string('hello'),
                                  N('/Rect'): generic.ArrayObject(map(generic.NumberObject, [10, 10, 30, 30]))})
    ref = w.add_object(a)
    if '/Annots' in page:
        page['/Annots'].append(ref)
        w.update_container(page['/Annots'])
    else:
        page['/Annots'] = generic.ArrayObject([ref])
        w.update_container(page)
    out = io.BytesIO()
    w.write(out)
    return out.getvalue()


def save(name, b):
    open(os.path.join(OUT, name + '.pdf'), 'wb').write(b)


ada, eve = signer('ada'), signer('eve')
one = sign(plain(), ada, 'A', reason='Because')
save('rsa', one)
save('pss', sign(plain(), signer('ada', True), 'A', md='sha384'))
save('stamp', sign(plain(), eve, 'A', stamp=clock, room=11000, subfilter=SigSeedSubFilter.PADES))
save('two', sign(note(one), eve, 'B', box=(20, 50, 120, 90), room=6000))
for p in [MDPPerm.NO_CHANGES, MDPPerm.FILL_FORMS]:
    b = sign(plain(), ada, 'A', certify=True, docmdp_permissions=p)
    save(f'certified-{p.value}', b if p.value == 1 else sign(b, eve, 'B', room=6000))
out = io.BytesIO()
signers.PdfTimeStamper(clock).timestamp_pdf(IncrementalPdfFileWriter(io.BytesIO(plain())), 'sha256', ValidationContext(trust_roots=[cert('root')]), output=out)
save('clock', out.getvalue())


# --- the two old ways, which pyHanko does not write

def swap(b, old, new):
    assert b.count(old) == 1 and len(new) <= len(old)
    return b.replace(old, new + b' ' * (len(old) - len(new)))


def parts(b):
    _, n, c, size = map(int, re.search(rb'/ByteRange ?\[ ?(\d+) (\d+) (\d+) (\d+) *\]', b).groups())
    return n, c, b[:n] + b[c:c + size]


def fill(b, sig):
    n, c, _ = parts(b)
    text = sig.hex().encode()
    return b[:n + 1] + text + b'0' * (c - n - 2 - len(text)) + b[c - 1:]


draft = sign(plain(), ada, 'A', reason='x' * 3000)
b = swap(draft, b'/adbe.pkcs7.detached', b'/adbe.pkcs7.sha1')
b = swap(b, re.search(rb'/Reason ?\(x+\)', b).group(0), b'')
open('sum', 'wb').write(hashlib.sha1(parts(b)[2]).digest())
save('sha1', fill(b, ssl('smime', '-sign', '-binary', '-nodetach', '-md', 'sha256', '-inkey', 'ada.key', '-signer', 'ada.pem', '-certfile', 'chain.pem', '-outform', 'DER', '-in', 'sum')))
b = swap(draft, b'/adbe.pkcs7.detached', b'/adbe.x509.rsa_sha1')
der = x509.load_pem_x509_certificate(open('ada.pem', 'rb').read()).public_bytes(serialization.Encoding.DER)
b = swap(b, re.search(rb'/Reason ?\(x+\)', b).group(0), b'/Cert <' + der.hex().encode() + b'>')
sig = load_pem_private_key(open('ada.key', 'rb').read(), None).sign(parts(b)[2], padding.PKCS1v15(), hashes.SHA1())
save('rsa-sha1', fill(b, b'\x04\x82' + len(sig).to_bytes(2, 'big') + sig))
