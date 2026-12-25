# Chains that are hard to judge

`chains.txt` holds 170 chains of certificates, each made to be got wrong:
an authority that is none, a limit that is written badly, two authorities
that vouch for each other, a date that is off by one second.
`check.omg hard chains.txt` says what the browser makes of each, and
`../want/hard.txt` is what it must say.

## Where they come from

[x509-limbo](https://x509-limbo.com/testcases/) (Apache License 2.0) is a
collection of such cases. Its pages say in words what each case is, what
answer it should get, and what some twenty programs and libraries
answer. `make.py` builds a chain after each description, under the same
name (`rfc5280::` in front of a name is left out). None of the
certificates is copied from there.

Whether a chain is what its description says was checked with two programs
whose answers are published there: `openssl verify` (3.0.13, with
`-x509_strict -auth_level 2`) and version 51.0.1 of the Python package
`cryptography`. Wherever one of them has a published answer it gave the
same one here, on 25 December 2026, with one exception:
`wildcard-embedded-leftmost-san` passes `openssl verify`, which has no
switch for the option that turns names such as `ba*.example.com` off.

Four cases are smaller than the original: chains of 30 certificates that
lead nowhere, where it has 100. The three with thousands of names and
limits have 900 of each, where it has 2,048.

Left out: lists of revoked certificates, certificates for people and for
clients, ML-DSA keys, chains of real sites, a limit on the length of a chain
that the caller sets, and what is only described by its bytes.

`make.py` makes new keys each time, so a new `chains.txt` differs in every
line; the answers must not.

## Where the browser differs

It accepts the 39 good ones. It refuses 94 of the 131 bad ones. The other
37 are marked `NOT AS EXPECTED` in `../want/hard.txt`. They break rules for
those who issue certificates, and it accepts them on purpose, because none
lets anybody pass for a server that no authority vouched for:

| Cases | What is wrong with them | Why they pass |
|-------|-------------------------|---------------|
| `aki::…missing-aki`, `ski::…missing-ski`, `webpki::aki::…` (10) | no note, or an odd one, that says which key signed the certificate or which it holds | a hint for finding the issuer. The browser tries every authority of the right name and checks the signature |
| `webpki::cn::…` (6) | the subject names another server than the list of names does, or writes it differently | the browser never looks for a server's name in the subject |
| `san::noncritical-with-empty-subject`, `webpki::san::san-critical-with-nonempty-subject`, `webpki::eku::ee-critical-eku`, `pc::ica-noncritical-pc`, `root-non-critical-basic-constraints` (5) | an extension is marked critical and should not be, or the other way round | the browser understands them and keeps to them either way. Limits on policies it does not know: marked critical, they are refused |
| `serial::…` (3) | the serial number is nought, negative or too long | it is not used for anything |
| `webpki::eku::root-has-eku`, `root-missing-basic-constraints` (2) | what an authority on the list says about itself | being on the list is what counts. What it says is kept to all the same, and one that leaves out that it is an authority has to say that it signs certificates |
| `leaf-ku-keycertsign`, `webpki::ee-basicconstraints-ca`, `nc::not-allowed-in-ee-…` (4) | a server's certificate says things that only an authority should | nothing below it is accepted unless it is a full authority, and then its issuer made it one |
| `webpki::eku::ee-anyeku` | good "for any use" beside "for servers" | it does say "for servers" |
| `nc::invalid-dnsname-leading-period` | a limit to `.example.com` instead of `example.com` | common, and clear: everything below `example.com`, and not that name itself |
| `san::underscore-dns` | `abc_def.example.com` | there are such servers |
| `webpki::malformed-aia` | the address where the issuer's certificate can be had cannot be read | the browser does not read it |
| `webpki::forbidden-rsa-not-divisible-by-8-…` (2) | an RSA key of 2,052 bits | as strong as one of 2,048 |
| `webpki::san::public-suffix-multi-label-wildcard-san` | `*.co.uk` | this one is a gap. It takes the list of the names under which anyone can register, which the browser does not have. It refuses `*.uk` and `*.com` |
