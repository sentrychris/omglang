#!/usr/bin/env python3
"""Makes chains.txt: chains of certificates that are hard to judge.

Each is built after the description of a case of x509-limbo
(https://x509-limbo.com/testcases/), a collection of such cases with the
answer each should get. The certificates are not theirs, they are made
here, byte by byte where a library would refuse to: this file has its own
small writer of DER, and uses the "cryptography" package for keys and
signatures only.

    python3 make.py > chains.txt

A line is NAME ANSWER HOST CERTIFICATE..., the server's own certificate
first; ANSWER is what x509-limbo expects, "good" or "bad". Lines that begin
with "trust" are authorities; each case has names of its own for them. All
is to be looked at at one time, NOW.
"""
import base64
import datetime
import hashlib
import ipaddress

from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import dsa, ec, padding, rsa

NOW = 1_800_000_000  # 15 January 2027, 08:00:00
DAY = 86400

# --- DER ---------------------------------------------------------------------


def der(tag, *parts):
    body = b"".join(parts)
    n = len(body)
    if n < 128:
        return bytes([tag, n]) + body
    size = n.to_bytes((n.bit_length() + 7) // 8, "big")
    return bytes([tag, 128 + len(size)]) + size + body


def seq(*parts):
    return der(0x30, *parts)


def integer(n):
    return der(2, n.to_bytes(n.bit_length() // 8 + 1, "big", signed=True))


def oid(text):
    a = [int(x) for x in text.split(".")]
    out = b""
    for v in [a[0] * 40 + a[1]] + a[2:]:
        part = [v & 127]
        while v > 127:
            v >>= 7
            part.append(128 | (v & 127))
        out += bytes(reversed(part))
    return der(6, out)


def bits(data, unused=0):
    return der(3, bytes([unused]), data)


def when(t):
    d = datetime.datetime.fromtimestamp(t, datetime.timezone.utc)
    if d.year < 2050:
        return der(0x17, d.strftime("%y%m%d%H%M%SZ").encode())
    return der(0x18, d.strftime("%Y%m%d%H%M%SZ").encode())


def name(*parts):
    """A name from strings such as "CN=x"; name() is the empty one."""
    ids = {"CN": "2.5.4.3", "O": "2.5.4.10"}
    out = []
    for p in parts:
        k, v = p.split("=", 1)
        out.append(der(0x31, seq(oid(ids[k]), der(0x0C, v.encode()))))
    return seq(*out)


# --- keys --------------------------------------------------------------------

ECDSA_256 = seq(oid("1.2.840.10045.4.3.2"))
RSA_256 = seq(oid("1.2.840.113549.1.1.11"), der(5))


class Key:
    def __init__(self, key, spki=None, method=None):
        self.key = key
        self.spki = spki or key.public_key().public_bytes(
            serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)
        self.id = hashlib.sha1(self.spki).digest()
        if method:
            self.method = method
        elif isinstance(key, rsa.RSAPrivateKey):
            self.method = RSA_256
        elif isinstance(key, dsa.DSAPrivateKey):
            self.method = seq(oid("2.16.840.1.101.3.4.3.2"))
        else:
            self.method = ECDSA_256

    def sign(self, data):
        if isinstance(self.key, rsa.RSAPrivateKey):
            return self.key.sign(data, padding.PKCS1v15(), hashes.SHA256())
        if isinstance(self.key, dsa.DSAPrivateKey):
            return self.key.sign(data, hashes.SHA256())
        return self.key.sign(data, ec.ECDSA(hashes.SHA256()))


def p256():
    return Key(ec.generate_private_key(ec.SECP256R1()))


class P192:
    """Nobody signs with this curve any more, the package neither."""

    p = 2**192 - 2**64 - 1
    n = 0xFFFFFFFFFFFFFFFFFFFFFFFF99DEF836146BC9B1B4D22831
    g = (0x188DA80EB03090F67CBF20EB43A18800F4FF0AFD82FF1012,
         0x07192B95FFC8DA78631011ED6B24CDD573F977A11E794811)

    def __init__(self):
        self.d = 0x1F2E3D4C5B6A79888796A5B4C3D2E1F00112233445566778
        x, y = self.times(self.d, self.g)
        point = b"\x04" + x.to_bytes(24, "big") + y.to_bytes(24, "big")
        self.spki = seq(seq(oid("1.2.840.10045.2.1"), oid("1.2.840.10045.3.1.1")), bits(point))
        self.id = hashlib.sha1(self.spki).digest()
        self.method = ECDSA_256

    def add(self, a, b):
        if a is None or b is None:
            return a or b
        if a[0] == b[0] and (a[1] + b[1]) % self.p == 0:
            return None
        if a == b:
            m = (3 * a[0] * a[0] - 3) * pow(2 * a[1], -1, self.p)
        else:
            m = (b[1] - a[1]) * pow(b[0] - a[0], -1, self.p)
        x = (m * m - a[0] - b[0]) % self.p
        return x, (m * (a[0] - x) - a[1]) % self.p

    def times(self, k, pt):
        out = None
        while k:
            if k & 1:
                out = self.add(out, pt)
            pt = self.add(pt, pt)
            k >>= 1
        return out

    def sign(self, data):
        e = int.from_bytes(hashlib.sha256(data).digest()[:24], "big")
        k = int.from_bytes(hashlib.sha256(b"k" + data).digest()[:23], "big")
        r = self.times(k, self.g)[0] % self.n
        s = pow(k, -1, self.n) * (e + r * self.d) % self.n
        return seq(integer(r), integer(s))


# --- extensions --------------------------------------------------------------


def ext(id_, value, critical=False):
    return seq(oid(id_), der(1, b"\xff") if critical else b"", der(4, value))


def basic(ca=True, length=None, critical=True):
    return ext("2.5.29.19", seq(der(1, b"\xff") if ca else b"",
                                integer(length) if length is not None else b""), critical)


def usage(*names, critical=True):
    order = ["sign", "commit", "encipher", "data", "agree", "certs", "lists"]
    v = 0
    for n in names:
        v |= 0x80 >> order.index(n)
    return ext("2.5.29.15", bits(bytes([v]), 0 if v & 1 else (v & -v).bit_length() - 1), critical)


SERVER = "1.3.6.1.5.5.7.3.1"
CLIENT = "1.3.6.1.5.5.7.3.2"


def purposes(*ids, critical=False):
    return ext("2.5.29.37", seq(*[oid(i) for i in ids]), critical)


def dns(text):
    return der(0x82, text if isinstance(text, bytes) else text.encode())


def ip(text):
    return der(0x87, ipaddress.ip_address(text).packed)


def net(text):
    n = ipaddress.ip_network(text)
    return der(0x87, n.network_address.packed + n.netmask.packed)


def mail(text):
    return der(0x81, text.encode())


def uri(text):
    return der(0x86, text.encode())


def directory(n):
    return der(0xA4, n)


def other(value):
    return der(0xA0, oid("1.3.6.1.4.1.55738.666.2"), der(0xA0, der(0x0C, value.encode())))


def names(*parts, critical=False):
    return ext("2.5.29.17", seq(*[dns(p) if isinstance(p, str) else p for p in parts]), critical)


def limits(allowed=None, forbidden=None, critical=True):
    def trees(tag, l):
        return b"" if l is None else der(tag, *[seq(dns(x) if isinstance(x, str) else x) for x in l])
    return ext("2.5.29.30", seq(trees(0xA0, allowed), trees(0xA1, forbidden)), critical)


def key_id(k, critical=False):
    return ext("2.5.29.14", der(4, k.id), critical)


def issuer_id(k, critical=False, key=True, more=b""):
    return ext("2.5.29.35", seq(der(0x80, k.id) if key else b"", more), critical)


def unknown():
    return ext("1.3.6.1.4.1.55738.666.1", der(4), True)


# --- certificates ------------------------------------------------------------

serial = 1000


def certificate(subject, key, issuer, by, exts, start=NOW - 30 * DAY, end=NOW + 36500 * DAY,
                number=None, version=2, inside=None):
    """`inside`: the signature method the signed part names, if another."""
    global serial
    serial += 1
    tbs = seq(der(0xA0, integer(version)), integer(serial if number is None else number),
              inside or by.method, issuer, seq(when(start), when(end)), subject, key.spki,
              der(0xA3, seq(*exts)) if exts else b"")
    return seq(tbs, by.method, bits(by.sign(tbs)))


class Authority:
    """`up` is the authority that signs it, itself when there is none."""

    def __init__(self, title, up=None, key=None, subject=None, basics=None, usages=None, skid=None,
                 akid=None, more=(), san=None, **rest):
        self.key = key or p256()
        self.name = name("O=OMG Hard Tests", "CN=" + title) if subject is None else subject
        above = up or self
        exts = [basic() if basics is None else basics,
                usage("certs", "lists") if usages is None else usages,
                key_id(self.key) if skid is None else skid,
                issuer_id(above.key) if akid is None else akid,
                san or b"", *more]
        self.der = certificate(self.name, self.key, above.name, above.key, exts, **rest)


leaf_key = p256()


def server(up, *san, purpose=None, usages=None, akid=None, subject=None, key=None, basics=b"", more=(), sans=None,
           issuer=None, by=None, **rest):
    exts = [sans if sans is not None else names(*(san or ["example.com"])),
            purposes(SERVER) if purpose is None else purpose,
            usage("sign") if usages is None else usages,
            issuer_id(up.key) if akid is None else akid, basics, *more]
    return certificate(name("CN=OMG hard test") if subject is None else subject, key or leaf_key,
                       up.name if issuer is None else issuer, by or up.key, exts, **rest)


# --- the file ----------------------------------------------------------------

out = []
trusted = set()


def text(d):
    return base64.b64encode(d).decode()


def trust(a):
    if a.der not in trusted:
        trusted.add(a.der)
        out.append("trust " + text(a.der))


def case(title, answer, roots, *certs, host="example.com"):
    for r in roots if isinstance(roots, (list, tuple)) else [roots]:
        trust(r)
    out.append(" ".join([title, answer, host] + [text(c.der if isinstance(c, Authority) else c) for c in certs]))


R = Authority("Root")
I = Authority("Issuer", R)

# how a certificate points at the key of its issuer, and at its own
a = Authority("Critical AKI", akid=b"")
a = Authority("Critical AKI", key=a.key, akid=issuer_id(a.key, True))
case("aki::critical-aki", "bad", a, server(a))
case("aki::leaf-missing-aki", "bad", R, server(R, akid=b""))
i = Authority("No AKI", R, akid=b"")
case("aki::intermediate-missing-aki", "bad", R, server(i), i)
a = Authority("Root without AKI", akid=b"")
case("aki::self-signed-root-missing-aki", "good", a, server(a))
a = Authority("Cross-signed without AKI", Authority("Some other root"), akid=b"")
case("aki::cross-signed-root-missing-aki", "bad", a, server(a))
a = Authority("Critical SKI", skid=b"")
a = Authority("Critical SKI", key=a.key, skid=key_id(a.key, True))
case("ski::critical-ski", "bad", a, server(a))
a = Authority("Root without SKI", skid=b"")
case("ski::root-missing-ski", "bad", a, server(a))
i = Authority("No SKI", R, skid=b"")
case("ski::intermediate-missing-ski", "bad", R, server(i), i)
a = Authority("AKI without a key", akid=ext("2.5.29.35", seq()))
case("webpki::aki::root-with-aki-missing-keyidentifier", "bad", a, server(a))
k = p256()
who = der(0xA1, directory(name("CN=Issuer")))
for title, more in [("authoritycertissuer", who), ("authoritycertserialnumber", der(0x82, b"\x05")),
                    ("all-fields", who + der(0x82, b"\x05"))]:
    a = Authority("AKI with " + title, key=k, akid=issuer_id(k, more=more))
    case("webpki::aki::root-with-aki-" + title, "bad", a, server(a))
a = Authority("AKI of another", akid=issuer_id(leaf_key))
case("webpki::aki::root-with-aki-ski-mismatch", "bad", a, server(a))

# what a key may be used for
case("eku::ee-wrong-eku", "bad", R, server(R, purpose=purposes(CLIENT)))
case("eku::ee-without-eku", "good", R, server(R, purpose=b""))
case("eku::ee-eku-empty", "bad", R, server(R, purpose=purposes()))
case("webpki::eku::ee-anyeku", "bad", R, server(R, purpose=purposes("2.5.29.37.0", SERVER)))
case("webpki::eku::ee-critical-eku", "bad", R, server(R, purpose=purposes(SERVER, critical=True)))
a = Authority("Root with EKU", more=[purposes(SERVER)])
case("webpki::eku::root-has-eku", "bad", a, server(a))

# limits to certain names
E = "example.com"


def nc(title, answer, allowed, forbidden, *san, at_root=True, host="example.com", critical=True, **rest):
    a = Authority("Limits " + title, None if at_root else R, more=[limits(allowed, forbidden, critical)])
    case("nc::" + title, answer, a if at_root else R, server(a, *san, **rest), *([] if at_root else [a]), host=host)


nc("permitted-dns-mismatch", "bad", [E], None, "not-example.com", host="not-example.com")
nc("excluded-dns-match", "bad", None, [E], E, at_root=False)
nc("permitted-dns-match", "good", [E], None, E)
nc("webpki::permitted-dns-match-noncritical", "good", [E], None, E, critical=False)
nc("permitted-dns-match-more", "good", [E], None, "foo.bar.example.com", host="foo.bar.example.com")
nc("excluded-dns-match-second", "bad", None, ["not-allowed.example.com"], E, "not-allowed.example.com")
nc("permitted-ip-mismatch", "bad", [net("192.0.2.0/24")], None, ip("192.0.3.1"), host="192.0.3.1")
nc("excluded-ipv4-match", "bad", None, [net("192.0.2.0/24")], ip("192.0.2.1"), host="192.0.2.1")
nc("excluded-ipv6-match", "bad", None, [net("::1/128")], E, ip("::1"))
nc("permitted-ipv4-match", "good", [net("192.0.2.0/24")], None, ip("192.0.2.1"), host="192.0.2.1")
nc("permitted-ipv6-match", "good", [net("::1/128")], None, E, ip("::1"))
foo, not_foo = name("CN=foo"), name("CN=not-foo")
nc("permitted-dn-mismatch", "bad", [directory(foo)], None, E, subject=not_foo)
nc("excluded-dn-match", "bad", None, [directory(foo)], E, directory(foo), subject=name("CN=other"))
nc("permitted-dn-match", "good", [directory(foo)], None, E, directory(foo), subject=foo)
nc("permitted-dn-match-subject-san-mismatch", "bad", [directory(foo)], None, E, directory(foo), subject=not_foo)
nc("excluded-dn-match-sub-mismatch", "bad", None, [directory(foo)], E, directory(not_foo), subject=foo)
a = Authority("Self-issued", more=[limits([E])])
i = Authority("Self-issued", a, san=names("not-example.com"))
case("nc::permitted-self-issued", "good", a, server(i), i)
a = Authority("Self-issued leaf", more=[limits([E])])
i = Authority("Self-issued leaf", a)
case("nc::excluded-self-issued-leaf", "bad", a, server(i, "not-example.com", subject=i.name), i,
     host="not-example.com")
nc("excluded-match-permitted-and-excluded", "bad", [E], [E], E)
nc("permitted-empty-sequence-excluded-nonempty", "bad", [], ["bad.example"], E, at_root=False)
nc("permitted-nonempty-excluded-nonempty", "good", [E], ["bad.example"], E, at_root=False)
nc("permitted-nonempty-excluded-empty-sequence", "bad", [E], [], E, at_root=False)
nc("permitted-different-constraint-type", "good", [net("192.0.2.0/24")], None, E)
nc("excluded-different-constraint-type", "good", None, [net("192.0.2.0/24")], E)
nc("invalid-dnsname-wildcard", "bad", ["*.example.com"], None, "foo.example.com", host="foo.example.com")
nc("invalid-dnsname-leading-period", "bad", [".example.com"], None, "foo.example.com", host="foo.example.com")
nc("invalid-ipv4-address", "bad", [ip("127.0.0.1")], None, ip("127.0.0.1"), host="127.0.0.1")
nc("invalid-ipv6-address", "bad", [ip("::1")], None, E, ip("::1"))
case("nc::not-allowed-in-ee-noncritical", "bad", R, server(R, more=[limits([E], critical=False)]))
case("nc::not-allowed-in-ee-critical", "bad", R, server(R, more=[limits([E])]))
W = "www.example.com"
i = Authority("Outside its own", R, san=names("ca.example.org"), more=[limits([E])])
case("nc::intermediate-san-outside-own-permitted-subtrees", "good", R, server(i, W), i, host=W)
i = Authority("Within its own", R, san=names("ca.example.org"), more=[limits(None, ["example.org"])])
case("nc::intermediate-san-within-own-excluded-subtrees", "good", R, server(i, W), i, host=W)
i = Authority("Upper", R, more=[limits(None, ["ca.example.com"])])
j = Authority("Lower", i, san=names("ca.example.com"), more=[limits([E])])
case("nc::intermediate-with-own-nc-rejected-by-issuer-nc", "bad", R, server(j, W), j, i, host=W)
P, F = "permitted.example.com", "forbidden.example.com"
i = Authority("Forbids and permits", R, more=[limits([P], [F])])
j = Authority("Below it", i, san=names(F))
case("nc::intermediate-with-san-rejected-by-intermediate-nc", "bad", R, server(j, P), j, i, host=P)
a = Authority("Root that forbids and permits", more=[limits([P], [F])])
i = Authority("First below", a)
j = Authority("Second below", i, san=names(F))
case("nc::intermediate-with-san-rejected-by-root-nc", "bad", a, server(j, P), j, i, host=P)
X, Y = "foo.example.com", "bar.example.com"
i = Authority("Wide", R, more=[limits([X, Y])])
j = Authority("Narrow", i, more=[limits([Y])])
case("nc::restrictive-permits-in-intermediates-narrows", "bad", R, server(j, X), j, i, host=X)
i = Authority("Narrow first", R, more=[limits([Y])])
j = Authority("Wide second", i, more=[limits([X, Y])])
case("nc::restrictive-permits-in-intermediates-widens", "bad", R, server(j, X), j, i, host=X)
nc("nc-permits-invalid-dns-san", "bad", [E], None, E, ".example.com", at_root=False)
nc("nc-permits-invalid-ip-san", "bad", [net("192.0.2.0/24")], None, E, net("192.0.2.0/24"), at_root=False)
a = Authority("Forbids Y", R, more=[limits(None, [Y])])
i = Authority("Two issuers", Authority("Nowhere"), san=names(Y))
j = Authority("Two issuers", a, key=i.key)
case("nc::nc-forbids-alternate-chain-ica", "good", R, server(j, X), i, j, a, host=X)
b = Authority("Second root")
i = Authority("Two roots", a, san=names(Y))
j = Authority("Two roots", b, key=i.key, san=names("z.example.com"))
case("nc::nc-forbids-same-chain-ica", "good", [R, b], server(j, X), i, a, j, host=X)
nc("nc-permits-email-domain-rejects-subdomain", "bad", [mail(E)], None, E, mail("foo@sub.example.com"), at_root=False)
nc("nc-permits-email-subdomains-rejects-apex", "bad", [mail("." + E)], None, E, mail("foo@example.com"), at_root=False)
nc("nc-permits-uri-host-rejects-subdomain", "bad", [uri(E)], None, E, uri("https://example.com/"),
   uri("https://sub.example.com/"), at_root=False)
nc("nc-permits-uri-subdomains-rejects-apex", "bad", [uri("." + E)], None, E, uri("https://example.com"), at_root=False)
nc("nc-forbids-othername", "bad", None, [other("x")], E, other("x"), at_root=False)
nc("nc-forbids-othername-noop", "good", None, [other("x")], E, at_root=False)
nc("nc-forbids-dnsname-wildcard-san", "bad", None, [Y], "*.example.com", at_root=False, host="foo.example.com")
nc("cve-2025-61727", "bad", None, [Y], "*.example.com", at_root=False, host=Y)
nc("cve-2025-61727-nc-permits-variant", "bad", [X], None, "*.example.com", at_root=False, host=X)
nc("webpki::nc-permits-dns-san-pattern", "good", [E], None, "*.example.com", at_root=False, host=X)
i = Authority("Null limits", R, more=[ext("2.5.29.30", seq(der(0x80), der(0x81)), True)])
case("webpki::nc::intermediate-permitted-excluded-subtrees-both-null", "bad", R, server(i), i)
nc("webpki::intermediate-permitted-excluded-subtrees-both-empty-sequences", "bad", [], [], E, at_root=False)
i = Authority("Policy", R, more=[ext("2.5.29.36", seq(der(0x80, b"\x00")))])
case("pc::ica-noncritical-pc", "bad", R, server(i), i)

# names of servers
case("san::malformed", "bad", R, server(R, sans=ext("2.5.29.17", b"example.com")))
case("san::noncritical-with-empty-subject", "bad", R, server(R, subject=name()))
case("san::underscore-dns", "bad", R, server(R, "abc_def.example.com"), host="abc_def.example.com")
case("san::ip-in-dns", "bad", R, server(R, "127.0.0.1"), host="127.0.0.1")


def san(title, answer, pattern, host):
    case("webpki::san::" + title, answer, R, server(R, pattern), host=host)


san("exact-dns-san", "good", E, E)
san("exact-localhost-ip-san", "good", ip("127.0.0.1"), "127.0.0.1")
san("mismatch-domain-san", "bad", E, "example2.com")
san("mismatch-subdomain-san", "bad", "abc.example.com", "def.example.com")
san("mismatch-subdomain-apex-san", "bad", E, "abc.example.com")
san("mismatch-apex-subdomain-san", "bad", "abc.example.com", E)
san("public-suffix-wildcard-san", "bad", "*.com", E)
san("public-suffix-multi-label-wildcard-san", "bad", "*.co.uk", "example.co.uk")
san("public-suffix-private-namespace-wildcard-san", "good", "*.s3.amazonaws.com", "example.s3.amazonaws.com")
san("leftmost-wildcard-san", "good", "*.example.com", X)
san("wildcard-embedded-leftmost-san", "bad", "ba*.example.com", "baz.example.com")
san("wildcard-not-in-leftmost-san", "bad", "foo.*.example.com", "foo.bar.example.com")
san("wildcard-match-across-labels-san", "bad", "*.example.com", "foo.bar.example.com")
san("wildcard-embedded-ulabel-san", "bad", "xn--*-1b3c148a.example.com", "xn--bliss-1b3c148a.example.com")
san("unicode-emoji-san", "bad", "\U0001F61C.example.com", "xn--628h.example.com")
case("webpki::san::no-san", "bad", R, server(R, sans=b"", subject=name("CN=example.com")))
case("webpki::san::san-critical-with-nonempty-subject", "bad", R, server(R, sans=names(E, critical=True)))
san("san-wildcard-only", "bad", "*", E)
san("san-wildcard-only-tld", "bad", "*", "com")


def cn(title, common, *sans, host):
    case("webpki::cn::" + title, "bad", R, server(R, *sans, subject=name("CN=" + common)), host=host)


cn("ipv4-hex-mismatch", "0xC0A80001", ip("192.168.0.1"), host="192.168.0.1")
cn("ipv4-leading-zeros-mismatch", "192.168.000.001", ip("192.168.0.1"), host="192.168.0.1")
cn("punycode-not-in-san", "xn--nxasmq6b.com", "xn--n3h.com", host="xn--n3h.com")
cn("utf8-vs-punycode-mismatch", "test-\u6e2c\u8a66.com", "xn--test-3l5fm59l.com", host="xn--test-3l5fm59l.com")
cn("not-in-san", "notinsan.example.com", "valid.example.com", "another.example.com", host="valid.example.com")
cn("case-mismatch", "EXAMPLE.com", E, host=E)

# serial numbers
case("serial::too-long", "bad", R, server(R, number=int.from_bytes(b"\x7f" + bytes(30), "big")))
case("serial::zero", "bad", R, server(R, number=0))
case("serial::negative", "bad", R, server(R, number=-5))

# dates, to the second
a = Authority("Expired root", end=NOW - DAY)
i = Authority("Below the expired root", a)
case("validity::expired-root", "bad", a, server(i), i)
i = Authority("Expired issuer", R, end=NOW - DAY)
case("validity::expired-intermediate", "bad", R, server(i), i)
case("validity::expired-leaf", "bad", R, server(I, end=NOW - DAY), I)
case("validity::notbefore-exact", "good", R, server(I, start=NOW), I)
case("validity::notafter-exact", "good", R, server(I, end=NOW), I)
case("validity::expired-1-second", "bad", R, server(I, end=NOW - 1), I)
case("validity::expired-5-seconds", "bad", R, server(I, end=NOW - 5), I)
case("validity::not-yet-valid-1-second", "bad", R, server(I, start=NOW + 1), I)
case("validity::not-yet-valid-5-seconds", "bad", R, server(I, start=NOW + 5), I)

# the rest of RFC 5280
case("ee-empty-issuer", "bad", R, server(R, issuer=name()))
a = Authority("", subject=name())
case("ca-empty-subject", "bad", a, server(a))
case("unknown-critical-extension-ee", "bad", R, server(R, more=[unknown()]))
a = Authority("Unknown", more=[unknown()])
case("unknown-critical-extension-root", "bad", a, server(a))
case("unknown-critical-extension-unrelated-root", "good", [R, a], server(R))
i = Authority("Unknown issuer", R, more=[unknown()])
case("unknown-critical-extension-unrelated-intermediate", "good", R, server(I), i, I)
case("unknown-critical-extension-intermediate", "bad", R, server(i), i)
a = Authority("Not trusted")
i = Authority("Below the one not trusted", a)
case("chain-untrusted-root", "bad", R, server(i), i, a)
i = Authority("Not an authority", R, basics=basic(False))
case("intermediate-ca-without-ca-bit", "bad", R, server(i), i)
i = Authority("Says nothing", R, basics=b"")
case("intermediate-ca-missing-basic-constraints", "bad", R, server(i), i)
a = Authority("Root that says nothing", basics=b"")
case("root-missing-basic-constraints", "bad", a, server(a))
a = Authority("Root that says it aside", basics=basic(critical=False))
case("root-non-critical-basic-constraints", "bad", a, server(a))
a = Authority("Root that may not", usages=usage("sign"))
case("root-inconsistent-ca-extensions", "bad", a, server(a))
i = Authority("Issuer that may not", R, basics=basic(True, 0), usages=usage("sign"))
case("ica-ku-keycertsign", "bad", R, server(i), i)
case("leaf-ku-keycertsign", "bad", R, server(R, basics=basic(False), usages=usage("sign", "certs")))
aia = seq(seq(oid("1.3.6.1.5.5.7.48.2"), uri("http://example.com/ca.der")))
case("ee-aia", "good", R, server(R, more=[ext("1.3.6.1.5.5.7.1.1", aia)]))
case("ee-critical-aia-invalid", "bad", R, server(R, more=[ext("1.3.6.1.5.5.7.1.1", aia, True)]))
case("webpki::malformed-aia", "bad", R, server(R, more=[ext("1.3.6.1.5.5.7.1.1", b"malformed")]))
case("duplicate-extensions", "bad", R, server(R, more=[names(E)]))
case("no-keyusage", "good", R, server(R, usages=b""))
case("no-basicconstraints", "good", R, server(R))
case("mismatching-signature-algorithm", "bad", R, server(R, inside=seq(oid("1.2.840.10045.4.3.3"))))
i = Authority("Issuer as a server", R, san=names(E), usages=usage("sign", "certs", "lists"))
case("ca-as-leaf", "good", R, i)
i = Authority("Issuer as another server", R, san=names("other.example.com"), usages=usage("sign", "certs", "lists"))
case("ca-as-leaf-wrong-san", "bad", R, i)
a = Authority("Root sent along")
i = Authority("Trusted issuer", a)
case("root-and-intermediate-swapped", "good", i, server(i), a)
case("webpki::v1-cert", "bad", R, server(R, version=1))
case("webpki::ee-basicconstraints-ca", "bad", R, server(R, basics=basic(True)))

# keys nobody should use
curve = seq(integer(1), seq(oid("1.2.840.10045.1.1"), integer(2**256 - 2**224 + 2**192 + 2**96 - 1)),
            seq(der(4, (2**256 - 2**224 + 2**192 + 2**96 - 4).to_bytes(32, "big")),
                der(4, bytes.fromhex("5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b"))),
            der(4, bytes.fromhex("046b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296"
                                 "4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5")),
            integer(0xFFFFFFFF00000000FFFFFFFFFFFFFFFFBCE6FAADA7179E84F3B9CAC2FC632551), integer(1))


def spelled_out():
    k = ec.generate_private_key(ec.SECP256R1())
    point = k.public_key().public_bytes(serialization.Encoding.X962, serialization.PublicFormat.UncompressedPoint)
    return Key(k, seq(seq(oid("1.2.840.10045.2.1"), curve), bits(point)))


a = Authority("Curve spelled out", key=spelled_out())
case("webpki::explicit-curve", "bad", a, server(a, key=spelled_out()))
for title, k in [("p192", P192()), ("dsa", Key(dsa.generate_private_key(3072))),
                 ("weak-rsa", Key(rsa.generate_private_key(65537, 1024))),
                 ("rsa-not-divisible-by-8", Key(rsa.generate_private_key(65537, 2052)))]:
    a = Authority("Root with " + title, key=k)
    case(f"webpki::forbidden-{title}-in-root", "bad", a, server(a))
    case(f"webpki::forbidden-{title}-in-leaf", "bad", R, server(R, key=k))
point = b"\x04" + bytes(31) + b"\x05" + bytes(31) + b"\x07"
broken = Key(ec.generate_private_key(ec.SECP256R1()),
             seq(seq(oid("1.2.840.10045.2.1"), oid("1.2.840.10045.3.1.7")), bits(point)))
i = Authority("Key that is none", R, key=broken)
case("invalid::invalid-issuer-key", "bad", R, server(i), i)

# how many may stand between
Z = {n: Authority(f"Length {n}", R, basics=basic(True, n)) for n in (0, 1, 2)}
for n in Z:
    case(f"pathlen::ee-with-intermediate-pathlen-{n}", "good", R, server(Z[n]), Z[n])
i = Authority("Issuer in the server's place", Z[0], basics=basic(True, 0), san=names(E),
              usages=usage("sign", "certs", "lists"))
case("pathlen::validation-ignores-pathlen-in-leaf", "good", R, i, Z[0])
i = Authority("Second after nought", Z[0], basics=basic(True, 0))
case("pathlen::intermediate-violates-pathlen-0", "bad", R, server(i), i, Z[0])
i = Authority("Two after one", Z[1], basics=basic(True, 2))
case("pathlen::intermediate-pathlen-may-increase", "good", R, server(i), i, Z[1])
i = Authority("Nought after one", Z[1], basics=basic(True, 0))
j = Authority("Nought after nought", i, basics=basic(True, 0))
case("pathlen::intermediate-pathlen-too-long", "bad", R, server(j), j, i, Z[1])
i = Authority("Length 1", Z[1], basics=basic(True, 1))
j = Authority("Below its own successor", i, basics=basic(True, 0))
case("pathlen::self-issued-certs-pathlen", "good", R, server(j), j, i, Z[1])

# many ways up, or none
a = Authority("Newer root")
b = Authority("Older root")
i = Authority("Newer root", b, key=a.key, end=NOW - DAY)
case("pathological::multiple-chains-expired-intermediate", "good", [a, b], server(a), i, b)
k, l = p256(), p256()


class Bare:
    def __init__(self, title, key):
        self.name, self.key = name("O=OMG Hard Tests", "CN=" + title), key


i = Authority("Round 1", Bare("Round 2", l), key=k)
j = Authority("Round 2", i, key=l)
case("pathological::intermediate-cycle-distinct-cas", "bad", R, server(i), i, j)
i = Authority("Round", Bare("Round", l), key=k)
j = Authority("Round", i, key=l)
case("pathological::intermediate-cycle-same-logical-ca", "bad", R, server(i), i, j)
A = Authority("Triangle A")
B = Authority("Triangle B")
C = Authority("Triangle C")
A1 = Authority("Triangle A1", A)
cross = [Authority("Triangle " + t, up, key=k.key) for t, up, k in
         [("A", B, A), ("A", C, A), ("B", A, B), ("B", C, B), ("C", A, C), ("C", B, C)]]
case("cve::cve-2024-0567", "good", A, server(A1), A1, *cross, Authority("Triangle B1", B), Authority("Triangle C1", C))

# 100 in the original
MANY = 30
for title, one_name, one_key in [("distinct-subject-distinct-key", 0, 0), ("same-subject-distinct-key", 1, 0),
                                 ("distinct-subject-same-key", 0, 1), ("same-subject-same-key", 1, 1)]:
    k = p256()
    up, line = None, []
    for n in range(MANY):
        up = Authority(f"{title} {0 if one_name else n}", up, key=k if one_key else None)
        line.insert(0, up)
    case("pathological::pathological-chain-" + title, "bad", R, server(up), *line)

# 2048 of each in the original
MANY = 900
a = Authority("Many limits", more=[limits([f"t{n}.test" for n in range(MANY)] + [E],
                                          [f"x{n}.test" for n in range(MANY)])])
b = Authority("Many limits to names", more=[limits([directory(name(f"CN=t{n}")) for n in range(MANY)],
                                                   [directory(name(f"CN=x{n}")) for n in range(MANY)])])
many = [f"t{n}.test" for n in range(MANY)]
case("pathological::nc-dos-1", "bad", a, server(a, E, *many, subject=name(*["CN=" + n for n in many])))
case("pathological::nc-dos-2", "bad", a, server(a, E, *many))
case("pathological::nc-dos-3", "bad", b, server(b, E, subject=name(*[f"CN=t{n}" for n in range(MANY)])))

print("# Chains of certificates that are hard to judge: README.md. Written by make.py.")
print("\n".join(out))
