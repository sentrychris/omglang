<!-- Made from std/uuid.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/uuid

Names for things that nobody else gives to another thing, made without asking anybody (UUID, RFC 9562).

```omg
import "std/uuid" as uuid

uuid.v7()                                  # "01941f29-7c00-7a3b-9f0e-5d1c2b3a4f58"
uuid.v4()                                  # "9b2e4c1a-6f0d-4e8b-a7c3-1d5f9e2b8a40"
```

| | Made of | For |
| --- | --- | --- |
| `v7` | the time in milliseconds, then chance | keys in a database, and everything that is sorted by when it was made |
| `v4` | chance alone | where nobody should see when it was made |
| `v5` | a name | the same UUID for the same name, each time and everywhere |

**A UUID is a String**, always in this form and in small letters. So it can be compared, be a key of a dict, and go into JSON or a
database as it is. What comes from somewhere else goes through `parse`, which brings every way to write one into this form.

The chance comes from the system, as that of `random_bytes`: nobody can guess the next one. But a UUID gets into logs and
addresses, and a `v7` tells its time, so none of them should be the only thing that keeps a secret.

| | |
| --- | --- |
| [`v4`](#v4) | A UUID of chance alone: 122 bits. |
| [`v7`](#v7) | A UUID that begins with the time. |
| [`v5`](#v5) | The UUID of a name: always the same for the same `space` and `name`. |
| [`DNS`](#dns) | The spaces of RFC 9562 for names of computers and for addresses. |
| [`URL`](#url) |  |
| [`parse`](#parse) | A UUID that somebody wrote, in the form that this module makes. |
| [`is_valid`](#is_valid) | Is it a UUID in the usual form, with hyphens, in small or large letters? |
| [`version`](#version) | Which kind it is: 4, 5, 7 or one of the others. |
| [`time_of`](#time_of) | When a `v7` was made, in milliseconds since 1970. |
| [`bytes_of`](#bytes_of) | Its 16 bytes, for files and databases that keep them so. |
| [`from_bytes`](#from_bytes) | The UUID with these 16 bytes. |

## v4

```omg
uuid.v4(): String
```

A UUID of chance alone: 122 bits.

```omg
uuid.version(uuid.v4())                    # 4
uuid.v4() == uuid.v4()                     # false
```

## v7

```omg
uuid.v7(): String
```

A UUID that begins with the time. Those that a program makes one after the other are in this order as texts too, also
within a millisecond and when the clock is set back.

```omg
alloc a := uuid.v7()
alloc b := uuid.v7()
a < b                                      # true
uuid.version(a)                            # 7
```

## v5

```omg
uuid.v5(space: String, name: String): String
```

The UUID of a name: always the same for the same `space` and `name`. `space` is a UUID that says what kind of name it is: one
of your own, made once and written into the program, or `DNS` or `URL`.

```omg
uuid.v5(uuid.DNS, "example.com")           # "cfbff0d1-9375-5685-968c-48ce8b15ae17"
```

## DNS

```omg
uuid.DNS
```

The spaces of RFC 9562 for names of computers and for addresses.

## URL

```omg
uuid.URL
```

## parse

```omg
uuid.parse(text: String): String
```

A UUID that somebody wrote, in the form that this module makes. Large letters, `{...}`, `urn:uuid:` in front and one without
hyphens are all right. Anything else is a ValueError.

```omg
uuid.parse("{9B2E4C1A-6F0D-4E8B-A7C3-1D5F9E2B8A40}")    # "9b2e4c1a-6f0d-4e8b-a7c3-1d5f9e2b8a40"
uuid.parse("9b2e4c1a6f0d4e8ba7c31d5f9e2b8a40")          # "9b2e4c1a-6f0d-4e8b-a7c3-1d5f9e2b8a40"
uuid.parse("9b2e4c1a")                                  # ValueError
```

## is_valid

```omg
uuid.is_valid(text: String): Bool
```

Is it a UUID in the usual form, with hyphens, in small or large letters? Of any version.

```omg
uuid.is_valid("9b2e4c1a-6f0d-4e8b-a7c3-1d5f9e2b8a40")   # true
uuid.is_valid("9b2e4c1a6f0d4e8ba7c31d5f9e2b8a40")       # false
```

## version

```omg
uuid.version(text: String): Int
```

Which kind it is: 4, 5, 7 or one of the others.

```omg
uuid.version("9b2e4c1a-6f0d-4e8b-a7c3-1d5f9e2b8a40")    # 4
```

## time_of

```omg
uuid.time_of(text: String): Int
```

When a `v7` was made, in milliseconds since 1970. For others it is a ValueError.

```omg
uuid.time_of("01941f29-7c00-7a3b-9f0e-5d1c2b3a4f58")    # 1735689600000
uuid.time_of(uuid.v4())                                 # ValueError
```

## bytes_of

```omg
uuid.bytes_of(text: String): Bytes
```

Its 16 bytes, for files and databases that keep them so.

```omg
length(uuid.bytes_of(uuid.v4()))           # 16
```

## from_bytes

```omg
uuid.from_bytes(b: Bytes): String
```

The UUID with these 16 bytes.

```omg
uuid.from_bytes(bytes_repeat(0, 16))       # "00000000-0000-0000-0000-000000000000"
```
