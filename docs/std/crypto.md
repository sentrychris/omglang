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
| to know whether two files are the same, or whether a download is whole | `sha256_hex` of `files.read_bytes(path)` |
| to be sure that a message comes from somebody with the same key | `hmac_sha256`, compared with `constant_time_eq` |
| what zip, gzip and PNG use against mistakes on the way | `crc32`: no help against somebody who means harm |

There is no encryption here. A password is not kept as its `sha256`: that is so fast that
somebody who has the list tries all short ones.

| | |
| --- | --- |
| [`sha256`](#sha256) | The SHA-256 (FIPS 180-4) of a text or of bytes: 32 bytes. |
| [`sha256_hex`](#sha256_hex) | The same as 64 hexadecimal digits, as `sha256sum` writes it. |
| [`hmac_sha256`](#hmac_sha256) | The HMAC-SHA256 (RFC 2104) of `data`: 32 bytes that only somebody can make who knows `key`, which is a secret of 32 bytes by chance. |
| [`hmac_sha256_hex`](#hmac_sha256_hex) | The same as 64 hexadecimal digits. |
| [`crc32`](#crc32) | The CRC-32 of zip, gzip and PNG: a number from 0 to 4294967295. |
| [`fnv1a_64`](#fnv1a_64) | FNV-1a with 64 bits, a quick number to sort things into groups by. |
| [`constant_time_eq`](#constant_time_eq) | Are they the same bytes? |

## sha256

```omg
crypto.sha256(data: List | String): List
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

## hmac_sha256

```omg
crypto.hmac_sha256(key: List | String, data: List | String): List
```

The HMAC-SHA256 (RFC 2104) of `data`: 32 bytes that only somebody can make who knows `key`,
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

## crc32

```omg
crypto.crc32(data: List | String): Int
```

The CRC-32 of zip, gzip and PNG: a number from 0 to 4294967295.

```omg
hex(crypto.crc32("123456789"))             # "cbf43926"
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

## constant_time_eq

```omg
crypto.constant_time_eq(a: List | String, b: List | String): Bool
```

Are they the same bytes? It takes as long for a wrong first byte as for a wrong last one, so
nobody learns a secret from the time.

```omg
crypto.constant_time_eq("Ada", "Eve")      # false
```
