<!-- Made from std/crypto.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/crypto

Checksums, and proof that a message is from somebody who knows a secret.

```omg
import "std/crypto" as crypto

crypto.sha256_hex("Ada")
    # "99a563ab2f6e21e96998f9fddd2a2bab82b70ac019579502b8d7fc0032ff62bb"
```

| You want | Take |
| --- | --- |
| to know whether two files are the same, or whether a download is whole | `sha256_hex` of `files.read_bytes(path)`, or a `Digest` for a file that is too large to be read at once |
| to be sure that a message comes from somebody with the same key | `hmac_sha256`, compared with `constant_time_eq` |
| one key made from another, or from a password | `hkdf_extract` and `hkdf_expand`, or `pbkdf2` |
| what zip, gzip and PNG use against mistakes on the way | `crc32`: no help against somebody who means harm |

There is no encryption here. A password is not kept as its `sha256`: that is so fast that
somebody who has the list tries all short ones. `pbkdf2` with many turns makes it slow.

These digests have a name: `"sha256"`, `"sha512"`, `"sha384"`, `"sha224"`, and `"sha1"` and `"md5"`.
The last two are for old formats and programs only: whoever wants to can make two files that have
the same one. A name that is not among them is a ValueError. Data is bytes or a text, of
which the UTF-8 is taken.

| | |
| --- | --- |
| [`hash`](#hash) | The digest `name` of `data`, as bytes. |
| [`hash_hex`](#hash_hex) | The same in hexadecimal digits, as `md5sum`, `sha1sum` and the others write it. |
| [`sha256`](#sha256) | The SHA-256 (FIPS 180-4) of a text or of bytes: 32 bytes. |
| [`sha256_hex`](#sha256_hex) | The same as 64 hexadecimal digits, as `sha256sum` writes it. |
| [`Digest`](#digest) | A digest of data that comes in pieces: a large file, or what goes over a line. |
| [`Digest.add`](#digestadd) | Takes `data`, or the part of it from the place `from` up to `to`, which is not in it. |
| [`Digest.end`](#digestend) | The digest of all that has come until now, as bytes. |
| [`Digest.end_hex`](#digestend_hex) | The same in hexadecimal digits. |
| [`Digest.copy`](#digestcopy) | A second one that has taken the same until now. |
| [`hmac`](#hmac) | The HMAC (RFC 2104) of `data`: bytes that only somebody can make who knows `key`. |
| [`hmac_hex`](#hmac_hex) | The same in hexadecimal digits. |
| [`hmac_sha256`](#hmac_sha256) | The HMAC-SHA256 of `data`: 32 bytes that only somebody can make who knows `key`, which is a secret of 32 bytes by chance. |
| [`hmac_sha256_hex`](#hmac_sha256_hex) | The same as 64 hexadecimal digits. |
| [`constant_time_eq`](#constant_time_eq) | Are they the same bytes? |
| [`hkdf_extract`](#hkdf_extract) | The first half of HKDF (RFC 5869): what is by chance in `key`, which may be long and uneven, gathered in one digest named `name`. |
| [`hkdf_expand`](#hkdf_expand) | The second half of HKDF: `count` bytes made from `key`, which is what `hkdf_extract` gave. |
| [`pbkdf2`](#pbkdf2) | PBKDF2 (RFC 8018): a key of `count` bytes from a password, by hashing again and again. |
| [`crc32`](#crc32) | The CRC-32 of zip, gzip and PNG: a number from 0 to 4294967295. |
| [`fnv1a_64`](#fnv1a_64) | FNV-1a with 64 bits, a quick number to sort things into groups by. |

## hash

```omg
crypto.hash(name: String, data: List | String): Bytes
```

The digest `name` of `data`, as bytes.

```omg
length(crypto.hash("sha512", "Ada"))       # 64
crypto.hash("sha256", "Ada") == crypto.sha256("Ada")  # true
crypto.hash("sha257", "Ada")               # ValueError
```

## hash_hex

```omg
crypto.hash_hex(name: String, data: List | String): String
```

The same in hexadecimal digits, as `md5sum`, `sha1sum` and the others write it.

```omg
crypto.hash_hex("md5", "Ada")              # "1a382809b7c03f686e12dd15677c5497"
crypto.hash_hex("sha1", "Ada")             # "5c3cb098d52deb3f67e97b7fba960c4cf6880461"
```

## sha256

```omg
crypto.sha256(data: List | String): Bytes
```

The SHA-256 (FIPS 180-4) of a text or of bytes: 32 bytes.

```omg
length(crypto.sha256("Ada"))               # 32
```

## sha256_hex

```omg
crypto.sha256_hex(data: List | String): String
```

The same as 64 hexadecimal digits, as `sha256sum` writes it.

```omg
crypto.sha256_hex("")
    # "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
```

## Digest

```omg
crypto.Digest(name: String, options: Dict := {})
```

A digest of data that comes in pieces: a large file, or what goes over a line.

```omg
alloc d := crypto.Digest("sha256")
d.add("A")
d.add("da")
d.end() == crypto.sha256("Ada")            # true
```

With the option `key` it is an HMAC, as `hmac` makes it:

```omg
alloc m := crypto.Digest("sha256", {key: "secret"})
m.add("pay 10 to Ada")
m.end() == crypto.hmac("sha256", "secret", "pay 10 to Ada")  # true
```

`size` is the number of bytes of the result, and `block` how many are taken at once.

## Digest.add

```omg
add(data: List | String, from: Int := 0, to: Int | None := none)
```

Takes `data`, or the part of it from the place `from` up to `to`, which is not in it.

```omg
alloc d := crypto.Digest("sha1")
d.add("Hello, Ada!", 7, 10)
d.end() == crypto.hash("sha1", "Ada")  # true
```

## Digest.end

```omg
end(): Bytes
```

The digest of all that has come until now, as bytes. More can be added afterwards.

```omg
alloc d := crypto.Digest("md5")
d.add("Ada")
alloc first := d.end()
d.add(" and Linus")
d.end() == crypto.hash("md5", "Ada and Linus")  # true
```

## Digest.end_hex

```omg
end_hex(): String
```

The same in hexadecimal digits.

```omg
alloc d := crypto.Digest("sha1")
d.add("Ada")
d.end_hex()                            # "5c3cb098d52deb3f67e97b7fba960c4cf6880461"
```

## Digest.copy

```omg
copy(): Digest
```

A second one that has taken the same until now. What is added to one is not in the other.

```omg
alloc d := crypto.Digest("sha256")
d.add("Dear ")
alloc other := d.copy()
d.add("Ada")
other.add("Linus")
other.end() == crypto.sha256("Dear Linus")  # true
```

## hmac

```omg
crypto.hmac(name: String, key: List | String, data: List | String): Bytes
```

The HMAC (RFC 2104) of `data`: bytes that only somebody can make who knows `key`. A
digest named `name` makes them.

```omg
crypto.hmac("sha256", "secret", "Ada") == crypto.hmac_sha256("secret", "Ada")  # true
length(crypto.hmac("sha512", "secret", "Ada"))  # 64
```

## hmac_hex

```omg
crypto.hmac_hex(name: String, key: List | String, data: List | String): String
```

The same in hexadecimal digits.

## hmac_sha256

```omg
crypto.hmac_sha256(key: List | String, data: List | String): Bytes
```

The HMAC-SHA256 of `data`: 32 bytes that only somebody can make who knows `key`,
which is a secret of 32 bytes by chance.

```omg
alloc key := random_bytes(32)
alloc sent := crypto.hmac_sha256(key, "pay 10 to Ada")
crypto.constant_time_eq(sent, crypto.hmac_sha256(key, "pay 10 to Ada"))  # true
crypto.constant_time_eq(sent, crypto.hmac_sha256(key, "pay 99 to Eve"))  # false
```

## hmac_sha256_hex

```omg
crypto.hmac_sha256_hex(key: List | String, data: List | String): String
```

The same as 64 hexadecimal digits.

## constant_time_eq

```omg
crypto.constant_time_eq(a: List | String, b: List | String): Bool
```

Are they the same bytes? It takes as long for a wrong first byte as for a wrong last one, so
nobody learns a secret from the time.

```omg
crypto.constant_time_eq("Ada", "Eve")      # false
```

## hkdf_extract

```omg
crypto.hkdf_extract(name: String, salt: List | String, key: List | String): Bytes
```

The first half of HKDF (RFC 5869): what is by chance in `key`, which may be long and uneven,
gathered in one digest named `name`. `salt` is bytes by chance that need not be secret, or `""`.

```omg
length(crypto.hkdf_extract("sha256", "", "shared secret"))  # 32
```

## hkdf_expand

```omg
crypto.hkdf_expand(name: String, key: List | String, info: List | String, count: Int): Bytes
```

The second half of HKDF: `count` bytes made from `key`, which is what `hkdf_extract` gave. `info`
says what they are for, so that one key gives others that have nothing to do with each other.
A digest gives at most 255 times its own size, and more is a ValueError.

```omg
alloc key := crypto.hkdf_extract("sha256", "", "shared secret")
length(crypto.hkdf_expand("sha256", key, "to the server", 16))  # 16
```

## pbkdf2

```omg
crypto.pbkdf2(name: String, password: List | String, salt: List | String, turns: Int, count: Int): Bytes
```

PBKDF2 (RFC 8018): a key of `count` bytes from a password, by hashing again and again. The more
`turns`, the longer it takes for everybody who tries passwords. `salt` is bytes by chance, others for each
password, that are kept beside the result. For passwords that a server keeps, 600000 turns of
`"sha256"` were advised in 2023.

```omg
crypto.pbkdf2("sha256", "open sesame", "salt", 1000, 32)[:4]  # to_bytes([149, 203, 76, 59])
```

## crc32

```omg
crypto.crc32(data: List | String, sum: Int := 0): Int
```

The CRC-32 of zip, gzip and PNG: a number from 0 to 4294967295. For data that comes in pieces,
`sum` is what came out for those before.

```omg
hex(crypto.crc32("123456789"))             # "cbf43926"
crypto.crc32("456789", crypto.crc32("123")) == crypto.crc32("123456789")  # true
```

## fnv1a_64

```omg
crypto.fnv1a_64(data: List | String): Int
```

FNV-1a with 64 bits, a quick number to sort things into groups by. It is an int with a
sign, so half of them are below 0.

```omg
crypto.fnv1a_64("a")                       # -5808556873153909620
```
