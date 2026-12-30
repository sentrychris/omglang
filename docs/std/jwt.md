<!-- Made from std/jwt.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/jwt

Signed tokens, as "log in with ..." gives them (JSON Web Tokens, RFC 7519).

```omg
import "std/jwt" as jwt
import "std/keys" as keys

alloc mine := keys.create("p256")
alloc token := jwt.sign({sub: "ada", aud: "shop"}, mine, {lasts_ms: 3600000})
alloc claims := jwt.check(token, mine.public(), {algorithms: ["ES256"], audience: "shop"})
claims.sub                                 # "ada"
```

A token is a text that says something (its claims, a dict) and is signed. Everybody can read it, and nobody can change
it. So nothing secret belongs in it, and whoever has it can use it until it is too old.

| Name | What signs it | The key |
| --- | --- | --- |
| `"ES256"`, `"ES384"`, `"ES512"` | ECDSA on P-256, P-384 and P-521 | a key of `std/keys` |
| `"RS256"`, `"RS384"`, `"RS512"` | RSA with PKCS #1, which most of the large services take | a key of `std/keys` |
| `"PS256"`, `"PS384"`, `"PS512"` | RSA with PSS | a key of `std/keys` |
| `"EdDSA"`, `"Ed25519"` | Ed25519: the name that most know, and the one that RFC 9864 has put in its place | a key of `std/keys` |
| `"HS256"`, `"HS384"`, `"HS512"` | HMAC, where the same service makes and checks the tokens | bytes or a text that both sides know |

A service that others log in with gives out its public keys in a document, and changes them now and then. So ask for the
document again when a token names a key that is not in it, but not each time, or whoever sends tokens with names that he made
up lets you ask all day:

```omg
import "std/fetch" as fetch

alloc seen := {keys: none, at: 0}
proc their_keys(again) {
    if seen.keys == none or again and time_ms() - seen.at > 300000 {
        seen.keys := keys.KeySet(fetch.get("https://accounts.example.com/jwks.json").text())
        seen.at := time_ms()
    }
    return seen.keys
}
proc who_is_it(token) {
    alloc options := {algorithms: ["RS256"], audience: "my-app", issuer: "https://accounts.example.com"}
    try {
        return jwt.check(token, their_keys(false), options)
    } except _: TokenError.UnknownKey { return jwt.check(token, their_keys(true), options) }
}
```

What is wrong with a token is an error whose kind says what a program can do about it. More of them can come, so catch
`TokenError` for all others.

| Kind | When |
| --- | --- |
| `TokenError.Broken` | it is no token |
| `TokenError.Algorithm` | it is signed in a way that was not allowed, or that does not fit the key |
| `TokenError.UnknownKey` | the `KeySet` has no key with the name in the token, or the token names none |
| `TokenError.Signature` | it was not signed with this key, or it was changed |
| `TokenError.Expired` | it is too old |
| `TokenError.NotYet` | it is for later |
| `TokenError.Audience`, `TokenError.Issuer` | it is for somebody else, or from somebody else |
| `TokenError.Missing` | it does not say until when it is good |

Nobody outside of this project has reviewed this yet.

| | |
| --- | --- |
| [`sign`](#sign) | A token that says `claims`, signed with `key`: a `SecretKey`, or for HMAC bytes or a text of at least 32 bytes. |
| [`check`](#check) | The claims of `token`, after everything about it was looked at. |
| [`unchecked`](#unchecked) | What a token says, `[head, claims]`, **without looking whether it is true**: to find out who has made it, and so which key it needs. |

## sign

```omg
jwt.sign(claims: Dict, key: keys.SecretKey | List | String, options: Dict := {}): String
```

A token that says `claims`, signed with `key`: a `SecretKey`, or for HMAC bytes or a text of at least 32 bytes.

| Option | What it is |
| --- | --- |
| `lasts_ms` | how long it is good, from now on: it gets the claims `iat` and `exp`. Else `exp` has to be in the claims, **in seconds** since 1970 |
| `algorithm` | one of the names above. Only an RSA key needs it; the usual ones are `"HS256"`, `"ES256"` and its relatives, and `"EdDSA"` |
| `id` | the name of the key (`kid`), by which the other side finds it. As usual the `id` of the key |
| `forever` | `true` for a token without an end |
| `now_ms` | the time to take in place of `time_ms()`, for tests |

```omg
alloc secret := random_bytes(32)
alloc token := jwt.sign({sub: "ada"}, secret, {lasts_ms: 60000})
jwt.check(token, secret, {algorithms: ["HS256"]}).sub  # "ada"
jwt.sign({sub: "ada"}, secret)             # ValueError
jwt.sign({sub: "ada"}, "too short", {lasts_ms: 60000})  # ValueError
```

## check

```omg
jwt.check(token: String, key: keys.PublicKey | keys.KeySet | List | String, options: Dict): Dict
```

The claims of `token`, after everything about it was looked at. If one thing is not right, it is a `TokenError`.

`key` is the `PublicKey` of whoever signed it, a `KeySet` in which the token names one, or for HMAC the secret, as bytes or a text. A
secret of fewer than 32 bytes is taken here, as some services give out such ones.

| Option | What it is |
| --- | --- |
| `algorithms` | a list of the names above that are allowed. **It has to be there**: the token only says which of them it is |
| `audience` | who you are, a text or a list of them. A token that says for whom it is (`aud`) needs it, and is refused when nobody in it is you |
| `issuer` | who may have made it (`iss`), a text or a list |
| `leeway_ms` | how wrong clocks may be, a minute as usual |
| `forever` | `true` takes a token that does not say until when it is good |
| `now_ms` | the time to take in place of `time_ms()`, for tests |

```omg
alloc secret := random_bytes(32)
alloc token := jwt.sign({sub: "ada", aud: ["shop", "forum"], iss: "home"}, secret, {lasts_ms: 60000})
jwt.check(token, secret, {algorithms: ["HS256"], audience: "forum", issuer: "home"}).sub  # "ada"
jwt.check(token, secret, {algorithms: ["HS256"], audience: "bank"})  # TokenError.Audience
jwt.check(token, random_bytes(32), {algorithms: ["HS256"], audience: "shop"})  # TokenError.Signature
jwt.check(token, secret, {algorithms: ["HS256"], audience: "shop", now_ms: time_ms() + 3600000})  # TokenError.Expired
```

## unchecked

```omg
jwt.unchecked(token: String): [Dict]
```

What a token says, `[head, claims]`, **without looking whether it is true**: to find out who has made it, and so which key it
needs. Anybody can write anything into one, so decide nothing else by it.

```omg
alloc token := jwt.sign({iss: "home"}, random_bytes(32), {forever: true, id: "7"})
jwt.unchecked(token)[0].kid                # "7"
jwt.unchecked("Ada")                       # TokenError.Broken
```
