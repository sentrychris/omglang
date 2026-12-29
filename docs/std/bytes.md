<!-- Made from std/bytes.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/bytes

Binary encoding, endianness, and byte-list toolkit.

Zero-dependency pure OMG library for hex and RFC 4648 Base64 encoding,
little/big-endian integer packing and unpacking, byte searching,
concatenation via `bytes_copy`, equality, and repeating-key XOR.

| | |
| --- | --- |
| [`to_hex`](#to_hex) | Encode a byte list (or UTF-8 string) into a lowercase hexadecimal string. |
| [`from_hex`](#from_hex) | Decode a hexadecimal string (uppercase or lowercase) into a byte list. |
| [`base64_encode`](#base64_encode) | Encode a byte list (or UTF-8 string) using RFC 4648 standard Base64 with '=' padding. |
| [`base64_decode`](#base64_decode) | Decode an RFC 4648 standard Base64 string into a byte list. |
| [`read_u16_le`](#read_u16_le) | Read an unsigned 16-bit little-endian integer from `b` at byte offset `off`. |
| [`read_u16_be`](#read_u16_be) | Read an unsigned 16-bit big-endian integer from `b` at byte offset `off`. |
| [`read_u32_le`](#read_u32_le) | Read an unsigned 32-bit little-endian integer from `b` at byte offset `off`. |
| [`read_u32_be`](#read_u32_be) | Read an unsigned 32-bit big-endian integer from `b` at byte offset `off`. |
| [`read_u64_le`](#read_u64_le) | Read a 64-bit little-endian integer from `b` at byte offset `off`. |
| [`read_u64_be`](#read_u64_be) | Read a 64-bit big-endian integer from `b` at byte offset `off`. |
| [`write_u16_le`](#write_u16_le) | Write the low 16 bits of integer `v` into `b` at `off` in little-endian order. |
| [`write_u16_be`](#write_u16_be) | Write the low 16 bits of integer `v` into `b` at `off` in big-endian order. |
| [`write_u32_le`](#write_u32_le) | Write the low 32 bits of integer `v` into `b` at `off` in little-endian order. |
| [`write_u32_be`](#write_u32_be) | Write the low 32 bits of integer `v` into `b` at `off` in big-endian order. |
| [`write_u64_le`](#write_u64_le) | Write all 64 bits of integer `v` into `b` at `off` in little-endian order. |
| [`write_u64_be`](#write_u64_be) | Write all 64 bits of integer `v` into `b` at `off` in big-endian order. |
| [`u16_le`](#u16_le) | Pack integer `v` into a new 2-byte little-endian byte list. |
| [`u16_be`](#u16_be) | Pack integer `v` into a new 2-byte big-endian byte list. |
| [`u32_le`](#u32_le) | Pack integer `v` into a new 4-byte little-endian byte list. |
| [`u32_be`](#u32_be) | Pack integer `v` into a new 4-byte big-endian byte list. |
| [`u64_le`](#u64_le) | Pack integer `v` into a new 8-byte little-endian byte list. |
| [`u64_be`](#u64_be) | Pack integer `v` into a new 8-byte big-endian byte list. |
| [`equal`](#equal) | Return true if byte lists (or strings) `a` and `b` have identical length and bytes. |
| [`concat`](#concat) | Concatenate a list of byte lists (or strings) into a single byte list using `bytes_copy`. |
| [`find`](#find) | Find the first byte index >= `start` of `needle` inside `haystack`, or -1 if not found. |
| [`xor`](#xor) | XOR every byte of `a` with repeating key `b` and return a new byte list. |

## to_hex

```omg
bytes.to_hex(b: List | String): String
```

Encode a byte list (or UTF-8 string) into a lowercase hexadecimal string.

## from_hex

```omg
bytes.from_hex(s: String): List
```

Decode a hexadecimal string (uppercase or lowercase) into a byte list.
Raises ValueError on odd length or non-hex characters.

## base64_encode

```omg
bytes.base64_encode(b: List | String): String
```

Encode a byte list (or UTF-8 string) using RFC 4648 standard Base64 with '=' padding.

## base64_decode

```omg
bytes.base64_decode(s: String): List
```

Decode an RFC 4648 standard Base64 string into a byte list.
Whitespace (' ', '\t', '\r', '\n') is ignored; invalid alphabet characters,
lengths not divisible by 4, or misplaced '=' padding raise ValueError.

## read_u16_le

```omg
bytes.read_u16_le(b: List, off: Int): Int
```

Read an unsigned 16-bit little-endian integer from `b` at byte offset `off`.

## read_u16_be

```omg
bytes.read_u16_be(b: List, off: Int): Int
```

Read an unsigned 16-bit big-endian integer from `b` at byte offset `off`.

## read_u32_le

```omg
bytes.read_u32_le(b: List, off: Int): Int
```

Read an unsigned 32-bit little-endian integer from `b` at byte offset `off`.

## read_u32_be

```omg
bytes.read_u32_be(b: List, off: Int): Int
```

Read an unsigned 32-bit big-endian integer from `b` at byte offset `off`.

## read_u64_le

```omg
bytes.read_u64_le(b: List, off: Int): Int
```

Read a 64-bit little-endian integer from `b` at byte offset `off`.
Note: OMG ints are signed 64-bit; values with bit 63 set return the exact
64-bit two's-complement bit pattern without overflow.

## read_u64_be

```omg
bytes.read_u64_be(b: List, off: Int): Int
```

Read a 64-bit big-endian integer from `b` at byte offset `off`.
Note: OMG ints are signed 64-bit; values with bit 63 set return the exact
64-bit two's-complement bit pattern without overflow.

## write_u16_le

```omg
bytes.write_u16_le(b: List, off: Int, v: Int)
```

Write the low 16 bits of integer `v` into `b` at `off` in little-endian order.

## write_u16_be

```omg
bytes.write_u16_be(b: List, off: Int, v: Int)
```

Write the low 16 bits of integer `v` into `b` at `off` in big-endian order.

## write_u32_le

```omg
bytes.write_u32_le(b: List, off: Int, v: Int)
```

Write the low 32 bits of integer `v` into `b` at `off` in little-endian order.

## write_u32_be

```omg
bytes.write_u32_be(b: List, off: Int, v: Int)
```

Write the low 32 bits of integer `v` into `b` at `off` in big-endian order.

## write_u64_le

```omg
bytes.write_u64_le(b: List, off: Int, v: Int)
```

Write all 64 bits of integer `v` into `b` at `off` in little-endian order.

## write_u64_be

```omg
bytes.write_u64_be(b: List, off: Int, v: Int)
```

Write all 64 bits of integer `v` into `b` at `off` in big-endian order.

## u16_le

```omg
bytes.u16_le(v: Int): List
```

Pack integer `v` into a new 2-byte little-endian byte list.

## u16_be

```omg
bytes.u16_be(v: Int): List
```

Pack integer `v` into a new 2-byte big-endian byte list.

## u32_le

```omg
bytes.u32_le(v: Int): List
```

Pack integer `v` into a new 4-byte little-endian byte list.

## u32_be

```omg
bytes.u32_be(v: Int): List
```

Pack integer `v` into a new 4-byte big-endian byte list.

## u64_le

```omg
bytes.u64_le(v: Int): List
```

Pack integer `v` into a new 8-byte little-endian byte list.

## u64_be

```omg
bytes.u64_be(v: Int): List
```

Pack integer `v` into a new 8-byte big-endian byte list.

## equal

```omg
bytes.equal(a: List | String, b: List | String): Bool
```

Return true if byte lists (or strings) `a` and `b` have identical length and bytes.

## concat

```omg
bytes.concat(chunks: List): List
```

Concatenate a list of byte lists (or strings) into a single byte list using `bytes_copy`.

## find

```omg
bytes.find(haystack: List | String, needle: List | String, start: Int): Int
```

Find the first byte index >= `start` of `needle` inside `haystack`, or -1 if not found.
Negative `start` counts from the end of `haystack` (clamped to 0).

## xor

```omg
bytes.xor(a: List | String, b: List | String): List
```

XOR every byte of `a` with repeating key `b` and return a new byte list.
Raises ValueError if the key is empty.
