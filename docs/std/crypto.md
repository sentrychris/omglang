<!-- Made from std/crypto.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/crypto

Cryptographic hashing, HMAC, CRC-32, FNV-1a, and constant-time equality.

Pure OMG zero-dependency implementations:
  - SHA-256 (FIPS 180-4)
  - HMAC-SHA256 (RFC 2104 / RFC 4231)
  - CRC-32 (IEEE 802.3)
  - FNV-1a 64-bit (split 32-bit multiply, overflow-free in signed 64-bit OMG ints)
  - Constant-time byte comparison

| | |
| --- | --- |
| [`sha256`](#sha256) | Compute the FIPS 180-4 SHA-256 digest of `data` (string or byte list) and return it as a 32-byte `OmgBytes` byte list. |
| [`sha256_hex`](#sha256_hex) | Compute the SHA-256 digest of `data` (string or byte list) and return it as a 64-character lowercase hexadecimal string. |
| [`hmac_sha256`](#hmac_sha256) | Compute the RFC 2104 HMAC-SHA256 authentication tag for `key` and `data` (each a string or byte list), returning a 32-byte `OmgBytes` byte list. |
| [`hmac_sha256_hex`](#hmac_sha256_hex) | Compute the HMAC-SHA256 authentication tag and return it as a 64-character lowercase hexadecimal string. |
| [`crc32`](#crc32) | Compute the IEEE 802.3 CRC-32 checksum of `data` (string or byte list), returning an unsigned 32-bit integer in 0..4294967295. |
| [`fnv1a_64`](#fnv1a_64) | Compute the 64-bit FNV-1a hash of `data` (string or byte list). |
| [`constant_time_eq`](#constant_time_eq) | Compare two byte lists or strings in constant time (no early exit on mismatch). |

## sha256

```omg
crypto.sha256(data: List | String): List
```

Compute the FIPS 180-4 SHA-256 digest of `data` (string or byte list)
and return it as a 32-byte `OmgBytes` byte list.

## sha256_hex

```omg
crypto.sha256_hex(data: List | String): String
```

Compute the SHA-256 digest of `data` (string or byte list) and return
it as a 64-character lowercase hexadecimal string.

## hmac_sha256

```omg
crypto.hmac_sha256(key: List | String, data: List | String): List
```

Compute the RFC 2104 HMAC-SHA256 authentication tag for `key` and `data`
(each a string or byte list), returning a 32-byte `OmgBytes` byte list.

## hmac_sha256_hex

```omg
crypto.hmac_sha256_hex(key: List | String, data: List | String): String
```

Compute the HMAC-SHA256 authentication tag and return it as a 64-character
lowercase hexadecimal string.

## crc32

```omg
crypto.crc32(data: List | String): Int
```

Compute the IEEE 802.3 CRC-32 checksum of `data` (string or byte list),
returning an unsigned 32-bit integer in 0..4294967295.

## fnv1a_64

```omg
crypto.fnv1a_64(data: List | String): Int
```

Compute the 64-bit FNV-1a hash of `data` (string or byte list).
Uses split 32-bit multiplication so checked signed 64-bit arithmetic in OMG
never overflows; returns the exact 64-bit two's-complement integer bit pattern.

## constant_time_eq

```omg
crypto.constant_time_eq(a: List | String, b: List | String): Bool
```

Compare two byte lists or strings in constant time (no early exit on mismatch).
Returns true iff both inputs have identical length and byte contents.
