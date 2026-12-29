# The certificates in tests/conformance/tls_trust.omg: an authority and a server below it, both
# with keys of P-256, from 2026 to 2046, and an answer that the server's was revoked. Needs
# Python's "cryptography".
#
#     python3 tests/trust/make.py          prints them as PEM
import base64, datetime, ipaddress
from cryptography import x509
from cryptography.x509 import ocsp
from cryptography.x509.oid import NameOID, ExtendedKeyUsageOID
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec

sha = hashes.SHA256()
begin, end = datetime.datetime(2026, 1, 1), datetime.datetime(2046, 1, 1)
name = lambda s: x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, s)])

def certificate(subject, issuer, key, by, extensions):
    b = (x509.CertificateBuilder().subject_name(name(subject)).issuer_name(name(issuer)).public_key(key.public_key())
         .serial_number(x509.random_serial_number()).not_valid_before(begin).not_valid_after(end))
    for one, critical in extensions:
        b = b.add_extension(one, critical)
    return b.sign(by, sha)

usage = lambda **on: x509.KeyUsage(**{k: on.get(k, False) for k in (
    "digital_signature", "content_commitment", "key_encipherment", "data_encipherment", "key_agreement",
    "key_cert_sign", "crl_sign", "encipher_only", "decipher_only")})
root_key, own_key = ec.generate_private_key(ec.SECP256R1()), ec.generate_private_key(ec.SECP256R1())
root = certificate("Test Authority", "Test Authority", root_key, root_key, [
    (x509.BasicConstraints(True, None), True), (usage(key_cert_sign=True), True)])
own = certificate("a server", "Test Authority", own_key, root_key, [
    (x509.SubjectAlternativeName([x509.DNSName("example.org"), x509.DNSName("*.example.org"),
                                  x509.IPAddress(ipaddress.ip_address("10.1.2.3")), x509.IPAddress(ipaddress.ip_address("2001:db8::1"))]), False),
    (usage(digital_signature=True), True), (x509.ExtendedKeyUsage([ExtendedKeyUsageOID.SERVER_AUTH]), False)])
pem = serialization.Encoding.PEM
print(root.public_bytes(pem).decode() + own.public_bytes(pem).decode() + own_key.private_bytes(
    pem, serialization.PrivateFormat.PKCS8, serialization.NoEncryption()).decode())
for status in (ocsp.OCSPCertStatus.GOOD, ocsp.OCSPCertStatus.REVOKED):
    revoked = status == ocsp.OCSPCertStatus.REVOKED
    answer = (ocsp.OCSPResponseBuilder().add_response(
        cert=own, issuer=root, algorithm=hashes.SHA1(), cert_status=status, this_update=datetime.datetime(2026, 2, 1),
        next_update=datetime.datetime(2046, 1, 1), revocation_time=datetime.datetime(2026, 1, 20) if revoked else None, revocation_reason=None)
        .responder_id(ocsp.OCSPResponderEncoding.HASH, root).sign(root_key, sha))
    print(status.name, base64.b64encode(answer.public_bytes(serialization.Encoding.DER)).decode())
