<!-- Made from std/zstd.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/zstd

Files made smaller as zstd does it (Zstandard, RFC 8878): newer than gzip, and faster for the same size, above all where they are unpacked.

```omg
import "std/zstd" as zstd

alloc text := string_bytes("to be, or not to be, that is the question")
alloc small := zstd.pack(text)
zstd.unpack(small) == text                 # true
```

What comes from somebody else can be small and become very large. Say how many bytes are
enough, and more of them are a ValueError before they are made:

```omg
zstd.unpack(small, 10)                     # ValueError
```

Levels go from 1 to 19, and 3 is usual. 1 to 4 are fast. From 5 on it looks at more places, and
from 9 on that takes long and gives little: the command zstd makes smaller files with 16 to 19
than this module does.

What does not fit into memory goes through a `Packer` and an `Unpacker` in pieces of any size.
Several files one after the other are one, as they are for the command, and what is in there for
other programs ("skippable frames") is passed over. What needs a dictionary or more than 128 MB
of memory is refused with a ValueError.

| | |
| --- | --- |
| [`pack`](#pack) | The bytes made smaller. |
| [`unpack`](#unpack) | The bytes that were packed. |
| [`Packer`](#packer) | Makes bytes smaller that come in pieces. |
| [`Packer.add`](#packeradd) | Takes the next bytes, and gives what is ready, which often is nothing. |
| [`Packer.flush`](#packerflush) | Gives all that is needed to unpack what was added so far, at the cost of a few bytes. |
| [`Packer.end`](#packerend) | Gives the end of the file. |
| [`Unpacker`](#unpacker) | Unpacks a file that comes in pieces. |
| [`Unpacker.add`](#unpackeradd) | Takes the next bytes, and gives what they make known: every block that is there as a whole. |
| [`Unpacker.end`](#unpackerend) | Says that nothing more comes. |

## pack

```omg
zstd.pack(data: [Int], level: Int := 3, sum: Bool := true): Bytes
```

The bytes made smaller. `level` is 1 (fast) to 19 (slow, and smaller). With `sum` there are four
bytes at the end that show whether all is as it was.

```omg
length(zstd.pack(bytes_repeat(65, 10_000)))      # 15
```

## unpack

```omg
zstd.unpack(data: [Int], most: Int? := none): Bytes
```

The bytes that were packed. A ValueError when `data` is damaged or cut short, when something
else follows its end, or when more than `most` bytes come out.

```omg
alloc small := zstd.pack(string_bytes("Ada"))
bytes_to_string(zstd.unpack(small))        # "Ada"
zstd.unpack(small[:5])                     # ValueError
```

## Packer

```omg
zstd.Packer(level: Int := 3, sum: Bool := true)
```

Makes bytes smaller that come in pieces. What the calls give, one after the other, is the
file. It keeps what it gets for a while, so most calls of `add` give nothing.

```omg
alloc p := zstd.Packer()
alloc out := p.add(string_bytes("to be, ")) + p.add(string_bytes("or not to be")) + p.end()
bytes_to_string(zstd.unpack(out))          # "to be, or not to be"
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

Gives the end of the file. Nothing can be added after that.

## Unpacker

```omg
zstd.Unpacker(most: Int? := none)
```

Unpacks a file that comes in pieces. `done` is true when it has ended; if another one follows,
it is false again until that has ended too. `rest` has what came behind the end and is no
.zst file. More than `most` bytes in all are a ValueError.

```omg
alloc small := zstd.pack(string_bytes("Ada"))
alloc u := zstd.Unpacker(1000)
alloc out := u.add(small[:7]) + u.add(small[7:])
u.end()                                    # none
[bytes_to_string(out), u.done]             # ["Ada", true]
```

## Unpacker.add

```omg
add(data: [Int]): Bytes
```

Takes the next bytes, and gives what they make known: every block that is there as a whole. A
ValueError when the file is damaged or gives more than `most` bytes, and from then on always.

## Unpacker.end

```omg
end()
```

Says that nothing more comes. A ValueError when the file is not complete.
