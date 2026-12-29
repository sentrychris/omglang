<!-- Made from std/zlib.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/zlib

Making bytes smaller, with a sum behind them (RFC 1950), as PNG and PDF files and Git have it.

```omg
import "std/zlib" as zlib

alloc text := string_bytes("to be, or not to be, that is the question")
alloc small := zlib.pack(text)
zlib.unpack(small) == text                 # true
```

HTTP calls it "deflate"; some servers send a bare stream of [std/deflate](deflate.md) under that
name. For files of your own take [std/gzip](gzip.md) or [std/zstd](zstd.md), which other programs
open as well.

What comes from somebody else can be small and become very large. Say how many bytes are
enough, and more of them are a ValueError before they are made:

```omg
zlib.unpack(small, 10)                     # ValueError
```

| | |
| --- | --- |
| [`pack`](#pack) | The bytes made smaller. |
| [`unpack`](#unpack) | The bytes that were packed. |
| [`Packer`](#packer) | Makes bytes smaller that come in pieces. |
| [`Packer.add`](#packeradd) | Takes the next bytes, and gives what is ready, which often is nothing. |
| [`Packer.flush`](#packerflush) | Gives all that is needed to unpack what was added so far, at the cost of a few bytes. |
| [`Packer.end`](#packerend) | Gives the end of the stream. |
| [`Unpacker`](#unpacker) | Unpacks a stream that comes in pieces. |
| [`Unpacker.add`](#unpackeradd) | Takes the next bytes, and gives what they make known. |
| [`Unpacker.end`](#unpackerend) | Says that nothing more comes. |

## pack

```omg
zlib.pack(data: [Int], level: Int := 6): Bytes
```

The bytes made smaller. `level` is 1 (fast) to 9 (slow, and a little smaller).

```omg
zlib.unpack(zlib.pack([1, 2, 3], 9))       # to_bytes([1, 2, 3])
```

## unpack

```omg
zlib.unpack(data: [Int], most: Int? := none): Bytes
```

The bytes that were packed. A ValueError when `data` is damaged or cut short, when something
follows its end, or when more than `most` bytes come out.

```omg
alloc small := zlib.pack(string_bytes("Ada"))
bytes_to_string(zlib.unpack(small))        # "Ada"
zlib.unpack(small[:5])                     # ValueError
```

## Packer

```omg
zlib.Packer(level: Int := 6)
```

Makes bytes smaller that come in pieces. What the calls give, one after the other, is the
stream. It keeps what it gets for a while, so most calls of `add` give nothing.

```omg
alloc p := zlib.Packer()
alloc out := p.add(string_bytes("to be, ")) + p.add(string_bytes("or not to be")) + p.end()
bytes_to_string(zlib.unpack(out))          # "to be, or not to be"
```

## Packer.add

```omg
add(data: [Int]): Bytes
```

Takes the next bytes, and gives what is ready, which often is nothing.

## Packer.flush

```omg
flush(): Bytes
```

Gives all that is needed to unpack what was added so far, at the cost of a few bytes.

## Packer.end

```omg
end(): Bytes
```

Gives the end of the stream. Nothing can be added after that.

## Unpacker

```omg
zlib.Unpacker(most: Int? := none)
```

Unpacks a stream that comes in pieces. `done` is true when it has ended, and `rest` has the
bytes that came after its end. More than `most` bytes in all are a ValueError.

```omg
alloc small := zlib.pack(string_bytes("Ada"))
alloc u := zlib.Unpacker(1000)
alloc out := u.add(small[:7]) + u.add(small[7:])
u.end()                                    # none
[bytes_to_string(out), u.done]             # ["Ada", true]
```

## Unpacker.add

```omg
add(data: [Int]): Bytes
```

Takes the next bytes, and gives what they make known. A ValueError when the stream is damaged or gives more
than `most` bytes, and from then on always.

## Unpacker.end

```omg
end()
```

Says that nothing more comes. A ValueError when the stream is not complete.
