# 131. Keys come in two halves, and a token's checker says what it takes

2026-12-30. Accepted; built, tested.

## Context

`std/crypto` proves with a key that both sides know. Most of what a program meets on the web is signed with a key of
which it knows only the public half: "log in with ..." (Google, Microsoft and most others sign tokens with RSA or ECDSA),
webhooks (Ed25519, or RSA with a certificate), releases and packages. Service accounts ask a program to sign itself. All
the mathematics is there since [ADR 123](0123-secrets-in-constant-steps.md), in constant steps, but only `std/tls` could reach it.

What goes wrong elsewhere is known: a checker believes the algorithm that the token names, takes the text of a public key
as the secret of an HMAC, or leaves out who the token is for; a program shows its secret key in a log.

## Decision

**`std/keys`: a key is an object of one of two classes.** What only the owner may do is in `SecretKey`, and the half to give
away is `PublicKey`. No call takes a text as a key.

    alloc mine := keys.create("ed25519")              # or "p256", "p384", "p521", "x25519"
    alloc signature := mine.sign("pay 10 to Ada")
    alloc theirs := keys.read_public(mine.public().to_pem())
    theirs.verify("pay 10 to Ada", signature)         # true

- Keys are read from PEM (also locked with a password), certificates, JWK and their bytes alone, and written as PEM and JWK.
  RSA keys are read and not made. A `KeySet` is the document of a service with its keys.
- **An RSA key signs in two ways and nothing tells which one is meant, so `padding` has to be said.** Leaving it out is a
  ValueError, and not a `false` that nobody understands. ECDSA has two forms: `form` is `"der"`, as nearly all have it, or
  `"plain"`, as tokens and browsers do. SHA-1, MD5 and RSA with fewer than 2,048 bits are refused, also to verify.
- A wrong signature is `false`. A key that is damaged, of an unknown kind or the wrong half is a ValueError.
- A point has to be on its curve, and its short form (x only) is an error: nobody asked for it yet.
- What a JWK says that a key is for (`use`, `alg`) is kept to.
- A secret key is shown as `SecretKey(p256)`, wherever it stands, and json does not write it. No text of an error holds a part
  of a key, a password or a token. A debugger sees the memory of a program, and so the key too.
- Of a certificate only the key is taken. Who signed it is a question for `std/tls`.

**`std/jwt`: tokens (RFC 7519) as signed texts**, with three calls, `sign`, `check` and `unchecked`:

    alloc token := jwt.sign({sub: "ada", aud: "shop"}, mine, {lasts_ms: 3600000})
    alloc claims := jwt.check(token, theirs, {algorithms: ["EdDSA"], audience: "shop"})

- **`algorithms` has to be given to `check`.** The head of a token only chooses among them, and each fits one kind of key. A
  secret for HMAC is bytes or a text, and one that looks like PEM is refused.
- A token without an end is refused, or `{forever: true}` allows it, and `sign` makes one only when it is told so. A
  time beyond the year 9999 is an error on both sides: it is in milliseconds, by mistake.
- If the token says for whom it is (`aud`) and the call does not, that is an error, and the other way round.
- With a `KeySet` the token has to name its key, even if there is only one.
- `sign` with an RSA key wants the `algorithm`. An Ed25519 key writes `"EdDSA"`, which is what others know today. RFC 9864
  has the name `"Ed25519"` in its place; `check` knows both, as two names.
- `sign` takes an HMAC secret of 32 bytes or more (48 and 64 for the larger hashes), as the standard asks. `check` takes
  shorter ones, because some services give out such.
- Errors say by their kind what a program would do something else about, such as `TokenError.Expired`. More can come, so a
  `match` on them keeps an `else`.

The parts in `std/crypto/` (`der`, `pem`, `locked`, `stored` and the curves) are private: they are for `std/` alone.

## Why not something else

- *In `std/crypto` itself.* Every program with a SHA-256 would read the curves, DER and JSON when it is compiled.
- *One class Key with a flag.* Then the wrong half can be given away, and only running shows it.
- *Names like "RS256" for all signing.* They are for tokens; ECDSA in DER, which all others use, has none.
- *Guessing the padding or the form.* A checker that takes two forms takes two signatures for one message.
- *`check` gives `none` for a bad token.* A program that forgets to look goes on with nobody logged in, or with everybody.

## Consequences

- `der.omg`, `pem.omg` and `locked.omg` moved from `std/tls/` to `std/crypto/`, and `std/tls/keys.omg` reads keys through the same `stored.omg`.
- A program that imports `std/keys` takes 60 ms longer to compile. It carries only what it uses.
- Not there: encrypted tokens (JWE), making RSA keys, the short form of points, lists of tokens that were taken back, and
  a look at `typ`, which `unchecked` shows.
- Nobody outside of this project has reviewed this. The first comment of both modules says so.
