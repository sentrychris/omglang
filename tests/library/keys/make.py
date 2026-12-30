#!/usr/bin/env python3
# Makes known.json, the keys and signatures for keys_test.omg, with openssl and Python's `cryptography`
# (pip install cryptography). They are only for this test: everybody can read their secrets.
#
#     python3 tests/library/keys/make.py > tests/library/keys/known.json
import base64, datetime, json, subprocess, sys
from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization as s
from cryptography.hazmat.primitives.asymmetric import ec, ed25519, padding, rsa, x25519
from cryptography.hazmat.primitives.asymmetric.utils import decode_dss_signature
from cryptography.x509.oid import NameOID

MESSAGE = 'Zwölf Boxkämpfer\n'.encode()
PASSWORD = 'öffne dich'.encode()
CURVES = {'p256': (ec.SECP256R1(), 32, 'P-256'), 'p384': (ec.SECP384R1(), 48, 'P-384'), 'p521': (ec.SECP521R1(), 66, 'P-521')}
HASHES = {'sha256': hashes.SHA256(), 'sha384': hashes.SHA384(), 'sha512': hashes.SHA512()}
u = lambda b: base64.urlsafe_b64encode(b).rstrip(b'=').decode()
n = lambda i, size=None: u(i.to_bytes(size or (i.bit_length() + 7) // 8, 'big'))
none = s.NoEncryption()

def openssl(*args, given=b''):
    return subprocess.run(['openssl', *args], input=given, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=True).stdout.decode()

def secret_pem(key, form=s.PrivateFormat.PKCS8, lock=none): return key.private_bytes(s.Encoding.PEM, form, lock).decode()

def known(kind, key):
    public = key.public_key()
    out = {'kind': kind, 'secret': secret_pem(key), 'public': public.public_bytes(s.Encoding.PEM, s.PublicFormat.SubjectPublicKeyInfo).decode(),
           'locked': secret_pem(key, lock=s.BestAvailableEncryption(PASSWORD)), 'signatures': []}
    # As `openssl pkcs8` writes them: 2,048 turns, and other ciphers and hashes on request.
    out['locked_too'] = [openssl('pkcs8', '-topk8', '-v2', cipher, '-v2prf', prf, '-passout', 'pass:' + PASSWORD.decode(), given=out['secret'].encode())
                         for cipher, prf in [('aes-256-cbc', 'hmacWithSHA256'), ('aes-128-cbc', 'hmacWithSHA1'), ('aes-192-cbc', 'hmacWithSHA512')]][:3 if kind == 'p256' else 1]
    signed = lambda signature, **options: out['signatures'].append([u(signature), options])
    if kind == 'rsa':
        p, q = key.private_numbers(), public.public_numbers()
        out['jwk'] = {'kty': 'RSA', 'n': n(q.n), 'e': n(q.e), 'd': n(p.d), 'p': n(p.p), 'q': n(p.q), 'dp': n(p.dmp1), 'dq': n(p.dmq1), 'qi': n(p.iqmp)}
        out['older'] = secret_pem(key, s.PrivateFormat.TraditionalOpenSSL)
        out['older_public'] = public.public_bytes(s.Encoding.PEM, s.PublicFormat.PKCS1).decode()
        for name, h in HASHES.items():
            signed(key.sign(MESSAGE, padding.PKCS1v15(), h), padding='pkcs1', hash=name)
            signed(key.sign(MESSAGE, padding.PSS(padding.MGF1(h), h.digest_size), h), padding='pss', hash=name)
            signed(key.sign(MESSAGE, padding.PSS(padding.MGF1(h), 0), h), padding='pss', hash=name, salt_size=0)
    elif kind in CURVES:
        curve, size, name = CURVES[kind]
        q = public.public_numbers()
        out['jwk'] = {'kty': 'EC', 'crv': name, 'x': n(q.x, size), 'y': n(q.y, size), 'd': n(key.private_numbers().private_value, size)}
        out['older'] = secret_pem(key, s.PrivateFormat.TraditionalOpenSSL)
        for name, h in HASHES.items():
            der = key.sign(MESSAGE, ec.ECDSA(h))
            signed(der, hash=name)
            signed(b''.join(i.to_bytes(size, 'big') for i in decode_dss_signature(der)), hash=name, form='plain')
        other = ec.generate_private_key(curve)
        out['agree'] = [other.public_key().public_bytes(s.Encoding.PEM, s.PublicFormat.SubjectPublicKeyInfo).decode(), u(key.exchange(ec.ECDH(), other.public_key()))]
        point = public.public_bytes(s.Encoding.X962, s.PublicFormat.CompressedPoint)
        out['compressed'] = u(point)
    else:
        raw = key.private_bytes(s.Encoding.Raw, s.PrivateFormat.Raw, none)
        out['jwk'] = {'kty': 'OKP', 'crv': 'Ed25519' if kind == 'ed25519' else 'X25519', 'x': u(public.public_bytes(s.Encoding.Raw, s.PublicFormat.Raw)), 'd': u(raw)}
        if kind == 'ed25519': signed(key.sign(MESSAGE))
        else:
            other = x25519.X25519PrivateKey.generate()
            out['agree'] = [other.public_key().public_bytes(s.Encoding.PEM, s.PublicFormat.SubjectPublicKeyInfo).decode(), u(key.exchange(other.public_key()))]
    if kind != 'x25519':
        name = x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, 'a test of OMG')])
        long_ago = datetime.datetime(2001, 1, 1)
        out['certificate'] = (x509.CertificateBuilder().subject_name(name).issuer_name(name).public_key(public).serial_number(7).not_valid_before(long_ago)
            .not_valid_after(long_ago + datetime.timedelta(days=1)).sign(key, None if kind == 'ed25519' else hashes.SHA256()).public_bytes(s.Encoding.PEM).decode())
    return out

keys = [known('rsa', rsa.generate_private_key(65537, 2048)), known('ed25519', ed25519.Ed25519PrivateKey.generate()), known('x25519', x25519.X25519PrivateKey.generate())]
keys += [known(kind, ec.generate_private_key(CURVES[kind][0])) for kind in CURVES]

pss = openssl('genpkey', '-algorithm', 'RSA-PSS', '-pkeyopt', 'rsa_keygen_bits:2048')
refused = {
    'RSA with 1024 bits': openssl('genrsa', '1024'),
    'a curve that is not known': openssl('genpkey', '-algorithm', 'EC', '-pkeyopt', 'ec_paramgen_curve:secp256k1'),
    'a curve with its numbers': openssl('genpkey', '-algorithm', 'EC', '-pkeyopt', 'ec_paramgen_curve:P-256', '-pkeyopt', 'ec_param_enc:explicit'),
    'Ed448': openssl('genpkey', '-algorithm', 'ED448'),
    'the old way to lock': openssl('ec', '-aes128', '-passout', 'pass:abc', given=keys[3]['secret'].encode()),
}
refused_public = {name: openssl('pkey', '-pubout', given=pem.encode()) for name, pem in refused.items() if 'lock' not in name}
refused_public['a compressed point'] = openssl('ec', '-pubout', '-conv_form', 'compressed', given=keys[3]['secret'].encode())
json.dump({'message': u(MESSAGE), 'password': PASSWORD.decode(), 'keys': keys, 'pss': [pss, openssl('pkey', '-pubout', given=pss.encode())],
           'refused': refused, 'refused_public': refused_public}, sys.stdout, indent=1, ensure_ascii=False)
print()
