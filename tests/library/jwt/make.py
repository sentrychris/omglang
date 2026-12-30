#!/usr/bin/env python3
# Makes known.json, tokens for jwt_test.omg, with PyJWT (pip install pyjwt cryptography) and from the texts of the
# standards:
#
#     python3 tests/library/jwt/make.py rfc7515.txt > tests/library/jwt/known.json
#
# The keys are those of ../keys/known.json and of the standard. Everybody can read them.
import json, os, re, sys
import jwt
from cryptography.hazmat.primitives.serialization import load_pem_private_key

here = os.path.dirname(os.path.abspath(__file__))
keys = {k['kind']: k for k in json.load(open(here + '/../keys/known.json', encoding='utf-8'))['keys']}
claims = {'sub': 'ada', 'aud': 'shop', 'iss': 'https://login.example.com', 'exp': 4102444800, 'nbf': 1000000000.5, 'name': 'Ada ä ☕', 'roles': ['a', 'b'], 'deep': {'n': None, 't': True}}
secret = 'a secret of 64 bytes, which is what the largest of the three wants'
made = []
for name in ['HS256', 'HS384', 'HS512', 'RS256', 'RS384', 'RS512', 'PS256', 'PS384', 'PS512', 'ES256', 'ES384', 'ES512', 'EdDSA']:
    kind = {'HS': 'hmac', 'RS': 'rsa', 'PS': 'rsa', 'Ed': 'ed25519'}.get(name[:2]) or {'ES256': 'p256', 'ES384': 'p384', 'ES512': 'p521'}[name]
    key = secret if kind == 'hmac' else load_pem_private_key(keys[kind]['secret'].encode(), None)
    made.append({'algorithm': name, 'kind': kind, 'token': jwt.encode(claims, key, name, headers={'kid': kind})})

# RFC 7515, A.1 to A.3, without the ends of pages.
text = re.sub(r'\n+[^\n]*\[Page \d+\]\n\f\nRFC[^\n]*\n+', '\n', open(sys.argv[1]).read())
standard = []
for begin, end, name in [('A.1.1.  Encoding', 'A.1.2.', 'HS256'), ('A.2.1.  Encoding', 'A.2.2.', 'RS256'), ('A.3.1.  Encoding', 'A.3.2.', 'ES256')]:
    part = text[text.rindex(begin):]
    part = part[:part.index(end)]
    key = json.loads(re.sub(r'\s+', '', re.search(r'\{"kty".*?\}', part, re.S).group(0)))
    blocks = [re.sub(r'\s+', '', b) for b in re.findall(r'\n((?:     [A-Za-z0-9_\-.]+\n(?:\s*\n)?)+)', part)]
    standard.append({'algorithm': name, 'jwk': key, 'token': [b for b in blocks if b.count('.') == 2][-1]})
json.dump({'claims': claims, 'secret': secret, 'made': made, 'standard': standard}, sys.stdout, indent=1, ensure_ascii=False)
print()
