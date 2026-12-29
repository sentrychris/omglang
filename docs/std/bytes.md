<!-- Made from std/bytes.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/bytes

Bytes as text (hex, Base64), and numbers in files and packets.

```omg
import "std/bytes" as bytes

bytes.to_hex("Ada")                        # "416461"
bytes.base64_encode("Ada")                 # "QWRh"

alloc packet := bytes.concat([bytes.u16_be(3), "Ada"])
bytes.read_u16_be(packet, 0)               # 3
bytes_to_string(packet[2:])                # "Ada"
```

Bytes are lists of numbers from 0 to 255, as `string_bytes` and `files.read_bytes` give
them. Wherever bytes are wanted here a text will do, and stands for its UTF-8.

A number of several bytes is written with the lowest first (`_le`, little-endian: most
files, and the memory of a PC) or with the highest first (`_be`, big-endian: networks).

| | |
| --- | --- |
| [`to_hex`](#to_hex) | Bytes as hexadecimal digits, two for each. |
| [`from_hex`](#from_hex) | The bytes that hexadecimal digits stand for, large or small ones. |
| [`base64_encode`](#base64_encode) | Bytes in Base64 (RFC 4648), with `=` at the end where it is needed: letters and digits that pass where only text may, four for three bytes. |
| [`base64_decode`](#base64_decode) | The bytes that a text in Base64 stands for. |
| [`utf8_error`](#utf8_error) | Where bytes stop being a text in UTF-8: the place of the first one that cannot stand there, or -1 when all of them are a text. |
| [`utf8_text`](#utf8_text) | The text that bytes are in UTF-8, with the sign U+FFFD, a question mark in a black diamond, in place of what is none, as browsers show it. |
| [`read_u16_le`](#read_u16_le) | The number in the 2 bytes from `off` on, lowest first. |
| [`read_u16_be`](#read_u16_be) | The number in the 2 bytes from `off` on, highest first. |
| [`read_u32_le`](#read_u32_le) | The number in the 4 bytes from `off` on, lowest first. |
| [`read_u32_be`](#read_u32_be) | The number in the 4 bytes from `off` on, highest first. |
| [`read_u64_le`](#read_u64_le) | The number in the 8 bytes from `off` on, lowest first. |
| [`read_u64_be`](#read_u64_be) | The number in the 8 bytes from `off` on, highest first, as `read_u64_le` has it. |
| [`write_u16_le`](#write_u16_le) | Put the lowest 16 bits of `v` into the 2 bytes of `b` from `off` on, lowest first. |
| [`write_u16_be`](#write_u16_be) | Put the lowest 16 bits of `v` into the 2 bytes of `b` from `off` on, highest first. |
| [`write_u32_le`](#write_u32_le) | Put the lowest 32 bits of `v` into the 4 bytes of `b` from `off` on, lowest first. |
| [`write_u32_be`](#write_u32_be) | Put the lowest 32 bits of `v` into the 4 bytes of `b` from `off` on, highest first. |
| [`write_u64_le`](#write_u64_le) | Put `v` into the 8 bytes of `b` from `off` on, lowest first. |
| [`write_u64_be`](#write_u64_be) | Put `v` into the 8 bytes of `b` from `off` on, highest first. |
| [`u16_le`](#u16_le) | The lowest 16 bits of `v` as 2 new bytes, lowest first. |
| [`u16_be`](#u16_be) | The lowest 16 bits of `v` as 2 new bytes, highest first. |
| [`u32_le`](#u32_le) | The lowest 32 bits of `v` as 4 new bytes, lowest first. |
| [`u32_be`](#u32_be) | The lowest 32 bits of `v` as 4 new bytes, highest first. |
| [`u64_le`](#u64_le) | `v` as 8 new bytes, lowest first. |
| [`u64_be`](#u64_be) | `v` as 8 new bytes, highest first. |
| [`equal`](#equal) | Are they the same bytes? |
| [`concat`](#concat) | All of these bytes and texts, one behind the other. |
| [`find`](#find) | Where `needle` begins in `haystack`, from `start` on: an index, or -1. |
| [`xor`](#xor) | Each byte of `a` with one of `b` in turn, by exclusive or: doing it twice gives `a` again. |

## to_hex

```omg
bytes.to_hex(b: List | String): String
```

Bytes as hexadecimal digits, two for each.

```omg
bytes.to_hex([0, 255])                     # "00ff"
```

## from_hex

```omg
bytes.from_hex(s: String): List
```

The bytes that hexadecimal digits stand for, large or small ones.

```omg
bytes.from_hex("00FF")                     # [0, 255]
bytes.from_hex("0")                        # ValueError
```

## base64_encode

```omg
bytes.base64_encode(b: List | String, url: Bool := false): String
```

Bytes in Base64 (RFC 4648), with `=` at the end where it is needed: letters and digits that
pass where only text may, four for three bytes. With `true` as `url` it is the kind for
addresses, names of files and tokens (JWT, PKCE): `-` and `_` in place of `+` and `/`, and no
`=` at the end.

```omg
bytes.base64_encode([255, 0])              # "/wA="
bytes.base64_encode([255, 0], true)        # "_wA"
```

## base64_decode

```omg
bytes.base64_decode(s: String, url: Bool := false): List
```

The bytes that a text in Base64 stands for. Blanks and line ends in it do not count; a
letter that does not belong there, or an end that is missing, is a `ValueError`. With `true` as
`url` it is the kind for addresses, in which there are no blanks, and `=` at the end may be missing.

```omg
bytes_to_string(bytes.base64_decode("QWRh")) # "Ada"
bytes.base64_decode("QWR")                 # ValueError
bytes.base64_decode("_wA", true)           # to_bytes([255, 0])
```

## utf8_error

```omg
bytes.utf8_error(b: List | String, from: Int := 0): Int
```

Where bytes stop being a text in UTF-8: the place of the first one that cannot stand there, or
-1 when all of them are a text. `bytes_to_string` does not look.

```omg
bytes.utf8_error("Müller")                 # -1
bytes.utf8_error([77, 252, 108, 108])      # 1
```

## utf8_text

```omg
bytes.utf8_text(b: List | String): String
```

The text that bytes are in UTF-8, with the sign U+FFFD, a question mark in a black diamond, in place
of what is none, as browsers show it.

```omg
bytes.utf8_text([77, 252, 108, 108]) == "M\u{FFFD}ll"   # true
```

## read_u16_le

```omg
bytes.read_u16_le(b: List, off: Int): Int
```

The number in the 2 bytes from `off` on, lowest first.

```omg
bytes.read_u16_le([1, 2], 0)               # 513
```

## read_u16_be

```omg
bytes.read_u16_be(b: List, off: Int): Int
```

The number in the 2 bytes from `off` on, highest first.

```omg
bytes.read_u16_be([1, 2], 0)               # 258
```

## read_u32_le

```omg
bytes.read_u32_le(b: List, off: Int): Int
```

The number in the 4 bytes from `off` on, lowest first.

```omg
bytes.read_u32_le([0, 0, 1, 0], 0)         # 65536
bytes.read_u32_le([0, 0, 1], 0)            # IndexError
```

## read_u32_be

```omg
bytes.read_u32_be(b: List, off: Int): Int
```

The number in the 4 bytes from `off` on, highest first.

```omg
bytes.read_u32_be([0, 0, 1, 0], 0)         # 256
```

## read_u64_le

```omg
bytes.read_u64_le(b: List, off: Int): Int
```

The number in the 8 bytes from `off` on, lowest first. An int has 64 bits and a sign, so a
number from 2 ** 63 on comes out negative, with the same bits.

```omg
bytes.read_u64_le([1, 0, 0, 0, 0, 0, 0, 0], 0)  # 1
```

## read_u64_be

```omg
bytes.read_u64_be(b: List, off: Int): Int
```

The number in the 8 bytes from `off` on, highest first, as `read_u64_le` has it.

```omg
bytes.read_u64_be([255, 255, 255, 255, 255, 255, 255, 255], 0)  # -1
```

## write_u16_le

```omg
bytes.write_u16_le(b: List, off: Int, v: Int)
```

Put the lowest 16 bits of `v` into the 2 bytes of `b` from `off` on, lowest first. `b` has
to be long enough.

## write_u16_be

```omg
bytes.write_u16_be(b: List, off: Int, v: Int)
```

Put the lowest 16 bits of `v` into the 2 bytes of `b` from `off` on, highest first.

```omg
alloc header := bytes_repeat(0, 4)
bytes.write_u16_be(header, 2, 80)
header                                     # [0, 0, 0, 80]
```

## write_u32_le

```omg
bytes.write_u32_le(b: List, off: Int, v: Int)
```

Put the lowest 32 bits of `v` into the 4 bytes of `b` from `off` on, lowest first.

## write_u32_be

```omg
bytes.write_u32_be(b: List, off: Int, v: Int)
```

Put the lowest 32 bits of `v` into the 4 bytes of `b` from `off` on, highest first.

## write_u64_le

```omg
bytes.write_u64_le(b: List, off: Int, v: Int)
```

Put `v` into the 8 bytes of `b` from `off` on, lowest first.

## write_u64_be

```omg
bytes.write_u64_be(b: List, off: Int, v: Int)
```

Put `v` into the 8 bytes of `b` from `off` on, highest first.

## u16_le

```omg
bytes.u16_le(v: Int): List
```

The lowest 16 bits of `v` as 2 new bytes, lowest first.

```omg
bytes.u16_le(258)                          # [2, 1]
```

## u16_be

```omg
bytes.u16_be(v: Int): List
```

The lowest 16 bits of `v` as 2 new bytes, highest first.

```omg
bytes.u16_be(258)                          # [1, 2]
```

## u32_le

```omg
bytes.u32_le(v: Int): List
```

The lowest 32 bits of `v` as 4 new bytes, lowest first.

```omg
bytes.u32_le(-1)                           # [255, 255, 255, 255]
```

## u32_be

```omg
bytes.u32_be(v: Int): List
```

The lowest 32 bits of `v` as 4 new bytes, highest first.

```omg
bytes.u32_be(258)                          # [0, 0, 1, 2]
```

## u64_le

```omg
bytes.u64_le(v: Int): List
```

`v` as 8 new bytes, lowest first.

```omg
bytes.u64_le(258)                          # [2, 1, 0, 0, 0, 0, 0, 0]
```

## u64_be

```omg
bytes.u64_be(v: Int): List
```

`v` as 8 new bytes, highest first.

```omg
bytes.u64_be(258)                          # [0, 0, 0, 0, 0, 0, 1, 2]
```

## equal

```omg
bytes.equal(a: List | String, b: List | String): Bool
```

Are they the same bytes? It stops at the first difference, and the time that it takes tells
where that is: secrets are compared with `crypto.constant_time_eq`.

```omg
bytes.equal("Ada", [65, 100, 97])          # true
```

## concat

```omg
bytes.concat(chunks: List): List
```

All of these bytes and texts, one behind the other.

```omg
bytes.concat(["A", [0, 1], "B"])           # [65, 0, 1, 66]
```

## find

```omg
bytes.find(haystack: List | String, needle: List | String, start: Int := 0): Int
```

Where `needle` begins in `haystack`, from `start` on: an index, or -1. A `start` below 0
counts from the end. Each call copies what is no byte list yet: to look for many things in
something large, make one with `to_bytes` and use the builtin `bytes_find`.

```omg
bytes.find([1, 2, 3, 2, 3], [2, 3])        # 1
bytes.find([1, 2, 3, 2, 3], [2, 3], 2)     # 3
bytes.find("Ada", "x")                     # -1
```

## xor

```omg
bytes.xor(a: List | String, b: List | String): List
```

Each byte of `a` with one of `b` in turn, by exclusive or: doing it twice gives `a` again.
With a short key this hides nothing from anybody.

```omg
bytes.xor([1, 2, 3], [255, 0])             # [254, 2, 252]
bytes.xor("Ada", "")                       # ValueError
```
