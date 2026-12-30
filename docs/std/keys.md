<!-- Made from std/keys.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/keys

Keys in two halves: sign with the secret one, and everybody who has the public one can check it.

```omg
import "std/keys" as keys

alloc mine := keys.create("ed25519")
alloc signature := mine.sign("pay 10 to Ada")
alloc theirs := keys.read_public(mine.public().to_pem())
theirs.verify("pay 10 to Ada", signature)  # true
theirs.verify("pay 99 to Eve", signature)  # false
```

A key is an object of one of two classes: `SecretKey`, which only its owner has, and `PublicKey`, which may be
given away. These kinds are known, and more can come:

| Kind | What it is | What it is for |
| --- | --- | --- |
| `"ed25519"` | Ed25519 (RFC 8032) | signing; take this one if you can choose |
| `"p256"`, `"p384"`, `"p521"` | the curves of NIST, with ECDSA | signing, where others ask for it, and agreeing on a secret |
| `"rsa"` | RSA with 2,048 bits or more | signing, where others ask for it |
| `"x25519"` | X25519 (RFC 7748) | agreeing on a secret |

Keys are read from PEM texts, as openssl writes them, from certificates, and from JWK, the form that web services
have. For tokens as "log in with ..." gives them there is `std/jwt`. If both sides know the same secret, take
`hmac_sha256` of `std/crypto`.

What works on a secret key takes the same steps whatever the key is. That is so in the source and in the machine
code that OMG makes of it; a C compiler or a JavaScript engine may do what it likes. Nobody outside of this
project has reviewed this yet.

| | |
| --- | --- |
| [`create`](#create) | A new secret key by chance. |
| [`read_secret`](#read_secret) | The secret key in a PEM text, or in a JWK, which is a dict or its JSON. |
| [`read_public`](#read_public) | The public key in a PEM text ("PUBLIC KEY", "RSA PUBLIC KEY" or "CERTIFICATE"), or in a JWK, which is a dict or its JSON. |
| [`secret_of`](#secret_of) | A secret key from its bytes alone, which `raw` gives: 32 for Ed25519, X25519 and P-256, 48 for P-384 and 66 for P-521. |
| [`public_of`](#public_of) | A public key from its bytes alone, as Ed25519 keys are often passed around: 32 for Ed25519 and X25519. |
| [`PublicKey`](#publickey) | The half that may be given away. |
| [`PublicKey.verify`](#publickeyverify) | Has the owner of the secret half signed `data`? |
| [`PublicKey.to_pem`](#publickeyto_pem) | The key as text, "PUBLIC KEY" in PEM, which openssl and most others read. |
| [`PublicKey.to_jwk`](#publickeyto_jwk) | The key as a JWK: a dict, for `json.stringify`. |
| [`PublicKey.raw`](#publickeyraw) | The bytes of the key alone, for `public_of`. |
| [`PublicKey.thumbprint`](#publickeythumbprint) | A name that the key has by itself: the same for the same key everywhere (RFC 7638), as good for a `kid` as any. |
| [`SecretKey`](#secretkey) | The half that only its owner has. |
| [`SecretKey.public`](#secretkeypublic) | The other half, to give away. |
| [`SecretKey.sign`](#secretkeysign) | The signature of `data`, as bytes. |
| [`SecretKey.agree`](#secretkeyagree) | What both sides find, each from its own secret key and the other's public one. |
| [`SecretKey.to_pem`](#secretkeyto_pem) | The key as text, "PRIVATE KEY" in PEM (PKCS #8), which openssl and most others read. |
| [`SecretKey.to_jwk`](#secretkeyto_jwk) | The key as a JWK, a dict **with the secret in it**. |
| [`SecretKey.raw`](#secretkeyraw) | The bytes of the secret alone, for `secret_of`. |
| [`SecretKey.thumbprint`](#secretkeythumbprint) | The name that both halves have by themselves (RFC 7638): see `PublicKey.thumbprint`. |
| [`KeySet`](#keyset) | The public keys that a service gives out in a document (JWKS, RFC 7517), a dict or its JSON. |
| [`KeySet.find`](#keysetfind) | The key with this `id`, or `none`. |

## create

```omg
keys.create(kind: String): SecretKey
```

A new secret key by chance. `kind` is one of those in the table above, but for `"rsa"`: such keys are read
from what other programs make (`openssl genrsa -out key.pem 3072`).

```omg
keys.create("p256").kind                   # "p256"
keys.create("rsa")                         # ValueError
```

## read_secret

```omg
keys.read_secret(source: String | Dict, options: Dict := {}): SecretKey
```

The secret key in a PEM text, or in a JWK, which is a dict or its JSON. What is read: "PRIVATE KEY" (PKCS #8), also
locked with a password, and the older "RSA PRIVATE KEY" and "EC PRIVATE KEY". In a file with several keys the first one
counts.

```omg
alloc mine := keys.create("p256")
alloc again := keys.read_secret(mine.to_pem("open sesame"), {password: "open sesame"})
again.raw() == mine.raw()                  # true
keys.read_secret(mine.to_pem("open sesame"))  # ValueError
```

| Option | What it is |
| --- | --- |
| `password` | what the key is locked with |
| `id` | the name of the key among others of its owner, for a key that does not say it itself. A PEM text never does |

## read_public

```omg
keys.read_public(source: String | Dict, options: Dict := {}): PublicKey
```

The public key in a PEM text ("PUBLIC KEY", "RSA PUBLIC KEY" or "CERTIFICATE"), or in a JWK, which is a dict or its
JSON. A secret key is a ValueError here, so that nobody hands it on by mistake.

**Of a certificate only the key is taken.** Nobody looks who has signed it, for whom it is or until when it is good:
take only one that you have from somebody you trust.

```omg
alloc mine := keys.create("ed25519")
keys.read_public(mine.public().to_jwk()).kind  # "ed25519"
keys.read_public(mine.to_pem())            # ValueError
```

The option `id` is the name of the key among others of its owner, for one that does not say it itself.

## secret_of

```omg
keys.secret_of(kind: String, b: List): SecretKey
```

A secret key from its bytes alone, which `raw` gives: 32 for Ed25519, X25519 and P-256, 48 for P-384 and 66 for P-521.

```omg
keys.secret_of("ed25519", bytes_repeat(7, 32)).public().raw()[0]  # 234
keys.secret_of("ed25519", bytes_repeat(7, 31))  # ValueError
```

## public_of

```omg
keys.public_of(kind: String, b: List): PublicKey
```

A public key from its bytes alone, as Ed25519 keys are often passed around: 32 for Ed25519 and X25519. For the other
curves it is a point: 4, x and y. One that is not on the curve is a ValueError, and so is the short form with x only.

```omg
alloc mine := keys.create("ed25519")
alloc theirs := keys.public_of("ed25519", mine.public().raw())
theirs.verify("Ada", mine.sign("Ada"))     # true
```

## PublicKey

```omg
keys.PublicKey(made: Dict, id: String := "", algorithm: String := "")
```

The half that may be given away. `read_public`, `public_of` and `SecretKey.public` make it.

`kind` says which key it is, and `id` is its name among others of its owner (the `kid` of a JWK), or `""`. `algorithm` is
what a JWK says that the key is for, such as `"RS256"`, or `""`.

## PublicKey.verify

```omg
verify(data: List | String, signature: List, options: Dict := {}): Bool
```

Has the owner of the secret half signed `data`? `signature` is bytes. Whatever is wrong with it is `false`.

```omg
alloc mine := keys.create("p256")
alloc sent := mine.sign("Ada", {form: "plain"})
mine.public().verify("Ada", sent, {form: "plain"})  # true
mine.public().verify("Ada", sent)      # false
```

The options are those of `SecretKey.sign`, and have to be the same as there.

## PublicKey.to_pem

```omg
to_pem(): String
```

The key as text, "PUBLIC KEY" in PEM, which openssl and most others read.

## PublicKey.to_jwk

```omg
to_jwk(): Dict
```

The key as a JWK: a dict, for `json.stringify`.

```omg
keys.public_of("ed25519", bytes_repeat(1, 32)).to_jwk().crv  # "Ed25519"
```

## PublicKey.raw

```omg
raw(): Bytes
```

The bytes of the key alone, for `public_of`. RSA has none.

## PublicKey.thumbprint

```omg
thumbprint(): String
```

A name that the key has by itself: the same for the same key everywhere (RFC 7638), as good for a `kid` as any.

```omg
length(keys.create("p256").public().thumbprint())  # 43
```

## SecretKey

```omg
keys.SecretKey(made: Dict, id: String := "", algorithm: String := "")
```

The half that only its owner has. `create`, `read_secret` and `secret_of` make it. Where it is printed or logged, only its
kind shows.

```omg
f"{keys.create("p256")}"                   # "SecretKey(p256)"
```

`kind`, `id` and `algorithm` are as those of a `PublicKey`.

## SecretKey.public

```omg
public(): PublicKey
```

The other half, to give away.

## SecretKey.sign

```omg
sign(data: List | String, options: Dict := {}): Bytes
```

The signature of `data`, as bytes. What is not said in `options` is as most others have it.

| Option | For | What it is |
| --- | --- | --- |
| `padding` | RSA | `"pkcs1"` or `"pss"`. **It has to be said**, as nothing else tells which one is meant |
| `hash` | RSA, ECDSA | `"sha256"`, `"sha384"` or `"sha512"`. As usual the one as large as the curve, for RSA SHA-256 |
| `form` | ECDSA | `"der"`, as openssl and certificates have it, or `"plain"`, as tokens and browsers do |
| `salt_size` | RSA with PSS | bytes of the salt. As usual as many as the hash has |

```omg
length(keys.create("ed25519").sign("Ada"))  # 64
length(keys.create("p384").sign("Ada", {form: "plain"}))  # 96
keys.create("ed25519").sign("Ada", {hash: "sha256"})  # ValueError
```

## SecretKey.agree

```omg
agree(theirs: PublicKey): Bytes
```

What both sides find, each from its own secret key and the other's public one. It is no key yet:
let `crypto.hkdf_extract` and `crypto.hkdf_expand` make one from it. For X25519 and the P curves.

```omg
alloc [ada, bob] := [keys.create("x25519"), keys.create("x25519")]
ada.agree(bob.public()) == bob.agree(ada.public())  # true
```

## SecretKey.to_pem

```omg
to_pem(password: String? := none): String
```

The key as text, "PRIVATE KEY" in PEM (PKCS #8), which openssl and most others read. With a password it is locked:
AES with 256 bits, and a key for it from 600,000 turns of PBKDF2.

## SecretKey.to_jwk

```omg
to_jwk(): Dict
```

The key as a JWK, a dict **with the secret in it**. `public().to_jwk()` is the one to give away.

## SecretKey.raw

```omg
raw(): Bytes
```

The bytes of the secret alone, for `secret_of`. RSA has none.

## SecretKey.thumbprint

```omg
thumbprint(): String
```

The name that both halves have by themselves (RFC 7638): see `PublicKey.thumbprint`.

## KeySet

```omg
keys.KeySet(document: String | Dict)
```

The public keys that a service gives out in a document (JWKS, RFC 7517), a dict or its JSON. The address of it often ends
in `jwks.json` or `certs`.

```omg
alloc mine := keys.create("p256")
alloc jwk := {**mine.public().to_jwk(), kid: "2026-12"}
alloc known := keys.KeySet({keys: [jwk, {kty: "from tomorrow"}]})
known.find("2026-12").kind                 # "p256"
known.find("2026-11")                      # none
```

Keys of a kind that is not known here, damaged ones and those for encryption are passed over, so that one new key
does not stop a program. `list` has all that are left.

## KeySet.find

```omg
find(id: String): PublicKey?
```

The key with this `id`, or `none`. If two have it, the first one counts.
