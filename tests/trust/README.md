# Tests of certificates and keys

[`tests/trust.sh`](../trust.sh) runs these. They test
[`std/tls/trust.omg`](../../std/tls/trust.omg) (whom to believe) and
[`std/tls/identity.omg`](../../std/tls/identity.omg) (who one is), and what is
under them: `chains.omg`, `x509.omg`, `answers.omg`, `keys.omg`, `locked.omg`,
`der.omg`, `pem.omg`, `names.omg` and `reasons.omg`.

- **`certificates_test.omg FOLDER`** has the files and texts that people have, what
  is said about wrong ones, files that are replaced under a running server,
  certificates made for development, and names and addresses. It runs on every
  back end.
- **`chains.txt`** holds 187 chains of certificates out of 6000 that
  **`chains.go`** made by chance, so that each thing that can be wrong is there
  with each answer to it: wrong names, dates, uses and limits, authorities that are
  none, chains in the wrong order, with holes, loops, strangers, two issuers of one name, and
  issuers with certificates from two authorities. **`judge.omg`** prints what is said about each, which
  is in `chains.expected`, or where Go (`crypto/x509`) says something else.
- **`damage.omg`** changes, leaves out, adds and cuts off bytes, at every place and at random, in
  certificates, in answers about them (OCSP) and in keys.
- **`keys.omg`** signs with the keys that `openssl` made, in every form it writes, and
  `openssl` looks at the signatures.
- **`make.py`** made the certificates and answers in
  [`tests/conformance/tls_trust.omg`](../conformance/tls_trust.omg), which are also in `server.pem`,
  `good.der` and `revoked.der`.

More goes through the same code in [`tests/browser.sh`](../browser.sh): 170 chains
that are hard to judge, after those of x509-limbo, and 91 cases of certificates that were
revoked.

## Where others say something else

Of 12,000 chains of servers, 6000 from each of two seeds, Go 1.27 judged 288 in another way, for three
reasons:

- 152 certificates do not let their key sign (`keyUsage` without
  `digitalSignature`). TLS 1.3 needs it (RFC 8446, 4.4.2.2), and Go does not look here.
- 19 are for `*.org` or `*.net`. Nobody owns all names there, so they are refused
  here, as in browsers.
- 117 lead to an authority on the list whose certificate is of version 3 and does not
  say that it is one (no `basicConstraints`), but has a `keyUsage` for signing certificates. OpenSSL takes it as well.

Of 4000 of clients it was 105: 58 and 45 for the first and the last of these, and 2 whose names
are none (`*` and `w*.example.org`), below an issuer with limits: such are refused here.

Of the first 6000, `openssl verify` (3.0.13, with `-partial_chain -auth_level 2 -purpose sslserver`)
judged 724 in another way:

- 212 ask for a name with a dot at the end, which it does not take off.
- 180 are good until this very second, which it takes for too late. RFC 5280 counts that second in.
- 87 have several ways up, of which it tries one.
- 81 have a certificate that is itself on the list, and it goes on to look at those above it.
- 78 have `anyExtendedKeyUsage`, which it does not take for a server.
- 54 do not let their key sign, as above.
- 30 are for `w*.example.org`, or have a server only in the common name. It takes both,
  and browsers and Go take neither.
- 2 lead to an issuer on the list that does not say that it is one and is not signed by itself.
