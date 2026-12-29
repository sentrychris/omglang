# OpenPGP

Reads and writes keys and messages of OpenPGP (RFC 9580, and what programs wrote before it). [Mail](../mail/README.md) uses it; there is no
command of its own yet.

```omg
import "tools/pgp/keys.omg" as keys
import "tools/pgp/message.omg" as message

alloc ada := keys.make([{name: "Ada", mail: "ada@example.org"}], now)      # seconds since 1970
alloc b := message.seal(string_bytes("Tea at four"), [ada], ada, now)     # encrypted for her, signed by her
alloc m := message.open(b, [ada])                                          # none: it is not for these
message.check(m.text, m.signs, [ada])[0].state                             # "right"
```

| | |
| --- | --- |
| [`packets.omg`](packets.omg) | what everything is made of, and the texts between lines of dashes |
| [`keys.omg`](keys.omg) | keys: whose, for what, until when, taken back; their passwords |
| [`message.omg`](message.omg) | encrypting, opening, signing, checking |
| [`ciphers.omg`](ciphers.omg) | the ways of older messages, and keys from passwords |

**Known:** keys of version 4 and 6; RSA, Ed25519, X25519, NIST P-256, P-384 and P-521; AES;
messages with a sum over their text (SEIPD 1) and with OCB or GCM (SEIPD 2); packed ones; passwords of keys with salted
sums and with Argon2.

**Not known:** DSA and ElGamal, the curves of Brainpool, Ed448 and X448, the ciphers from before AES (3DES, CAST5) and beside it (Camellia, Twofish), EAX, messages that are encrypted with a password, and messages
without any sum over the text, which are refused. SHA-1 does not count in a signature under a text.

New keys are Ed25519 and X25519 of version 4, which every program of the last ten years knows.

**Nobody outside of this project has checked it.** It is compared with GnuPG for seven kinds of keys, both ways
([`tests/mail/ciphers.py`](../../tests/mail/ciphers.py)), and with the samples of RFC 9580 (`tests/run.sh mail`).
Calculations take a different time for different secrets.
