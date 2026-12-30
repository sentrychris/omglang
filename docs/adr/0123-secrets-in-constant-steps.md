# 123. Secrets are worked on in constant steps, by private builtins

2026-12-29. Accepted; built, tested.

## Context

SHA-256 in OMG did 88 MB a second, a tenth of Python's, and 0.7 as JavaScript. So a password could be hashed
with a tenth of the turns that are advised, and a backup or a page over HTTPS waited for its digests. AES did
68 MB a second and looked things up in tables, at places that depend on the key: whoever shares the processor can
learn a key from that. There was no way to encrypt anything in `std/` at all, so every program that needed it wrote its
own, and `tools/` has AES in several places.

Processors have instructions for all of this, which OMG has no words for.

## Decision

**Three builtins do the inner loops**, on byte lists, where the bytes are:

    _omg_digest(what, state, data, from, count)     # whole blocks of MD5, SHA-1, SHA-2, and the turns of PBKDF2
    _omg_cipher(what, context, data, from, count)   # AES in its modes, GCM, ChaCha20, Poly1305
    _omg_numbers(what, context, data, from, count)  # rows of steps with numbers modulo a large one, for public keys

`what` is a number, `state` and `context` are byte lists that the library makes, copies and forgets like any other. The
first 32 bytes of a context have a meaning for the library (the number that is counted up, the block before or the tag);
the rest belongs to the runtime. [`runtime/x64/ciphers.omg`](../../src/runtime/x64/ciphers.omg) says what each number does. All that
is a decision (which nonce, how long, what an error is) stays in `std/crypto`, in OMG.

`_omg_numbers` is a small machine: a modulus of 256 to 8,192 bits, up to 256 registers, and seven steps of four bytes each (times,
squared n times, plus, minus, change places if, take one of sixteen, take if). What X25519, a curve or RSA computes is such
a row, written down by the library, and is done in one call. So the formulas of a curve stay in OMG, where they can be read beside
the papers they come from, and only the products are in four runtimes. A bit of a secret is a byte in a step
that says whether or which, never which step comes next. [`std/crypto/steps.omg`](../../std/crypto/steps.omg) turns lines like
`x = a * b` into such rows; `curve25519.omg`, `curve.omg` and `rsa.omg` beside it are written in them, for `std/tls` and the programs.

**RSA has a second fence.** The number to be signed is multiplied by the power of a chance number first, so that who chooses it does
not know what is worked with, and each result is checked with the public half before it leaves: one wrong result, by a fault of the
machine, would give the key away.

**They are private.** Their names begin with `_omg_` and stand in `cc_private_builtins` of `compiler.omg`. No manual, hint
or editor knows them, and they may change with every version. The compiler does not forbid them elsewhere, since the tests
have to call them.

**What works on a secret takes the same steps for every secret**: no jump, no place in memory and no division depends
on it, in each of the four runtimes. Choices are made with masks. Where the processor has no instructions for AES, AES is worked out in
bits, eight blocks at once, and the hash of GCM with multiplications that leave holes for the carries. It is slower than
tables would be, and there is no switch to get the tables back. What anybody may know is no secret: how long the data is, and
that a tag was wrong.

**The instructions are chosen when the program runs**: SHA-NI, AES-NI and PCLMULQDQ on x86-64, the same for ARM. With 256 more in
`what`, the runtime does without them, so that one machine can test both ways.

**What programs get**, in `std/crypto`:

| | |
| --- | --- |
| `encrypt(key, data, extra)`, `decrypt(...)` | for whoever can choose: XChaCha20-Poly1305 with a nonce by chance in front |
| `Cipher(name, key)` | AES-GCM, ChaCha20-Poly1305 and XChaCha20-Poly1305 with a nonce that the caller counts, also in place |
| `password_hash`, `password_check`, `password_is_old` | one text to keep, that says how it was made |
| `Aes(key, mode, iv)`, `cmac(key, data)` | what old formats and protocols ask for |

- Data that was changed is a ValueError and never `none`: a program that does not look must not go on. Only
  `decrypt_in`, for protocols, says it with `false`.
- A nonce or a key of a wrong size is a ValueError and is never filled up or cut.
- Passwords take PBKDF2 with 600,000 turns of HMAC-SHA256, 72 ms here. `password_is_old` says when it is
  time for more turns or another way, so that Argon2id can come later without a program changing.
- `password_check(password, none)` takes as long as with a real one, for names that nobody has.

## Why not something else

- *Calling OpenSSL.* It would be quicker by some percent, but then programs need a library that Windows and small
  systems do not have, and OMG OS neither.
- *Builtins that everybody can call*, `sha256(b)` and the like. Each would stay for ever, and there would be thirty.
- *A builtin for each curve.* Four curves and RSA in three languages, for a few microseconds.
- *Only making OMG faster.* Even perfect code from OMG would not have the processor's instructions, and could not
  promise that a compiler leaves the steps as they are written.
- *Tables for AES, with all of them read each time.* That costs more than working in bits.
- *`encrypt` with AES-GCM.* Its nonce has 12 bytes, too few to leave to chance for ever, and as JavaScript it is slower.

## Consequences

- The four runtimes have each algorithm once: a fault in one is found by the others and by the comparison with
  OpenSSL (`tests/library/crypto.sh`), and what the standards print is in `tests/conformance/digests.omg`, `ciphers.omg` and
  `chacha.omg`; `numbers_private.omg` has sums that Python found as well.
- The 3,000 generated lines that multiplied for each curve in `std/tls` are gone, with the program that wrote them. RSA with 2,048 bits signs
  in 0.87 ms (OpenSSL: 0.28), P-256 in 0.06 (0.02), X25519 agrees in 0.08 (0.03).
- The C runtime promises less: its source has no jump on a secret, but a C compiler may make one. A JavaScript engine
  may do anything. The comment of `std/crypto` says so.
- **Nobody outside of this project has reviewed it.** That stays the first thing to be done about cryptography
  ([`production.md`](../production.md)).
- The programs in `tools/` can throw away their own AES, SHA and PBKDF2, one after the other.
