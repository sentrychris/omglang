<!-- Made from std/deflate.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/deflate

Making bytes smaller without a sum behind them (RFC 1951), as zip files and WebSockets have it.

```omg
import "std/deflate" as deflate

alloc text := string_bytes("to be, or not to be, that is the question")
alloc small := deflate.pack(text)
length(small) < length(text)               # true
deflate.unpack(small) == text              # true
```

Take [std/gzip](gzip.md) for files and for what is sent, or [std/zstd](zstd.md): they notice when
something is damaged. This module is for formats that have such a stream inside.

What comes from somebody else can be small and become very large, a thousand times as many
bytes. Say how many are enough, and more of them are a ValueError before they are made:

```omg
deflate.unpack(small, 10)                  # ValueError
```

What does not fit into memory, or comes over a connection, goes through a `Packer` and an
`Unpacker` in pieces of any size.

| | |
| --- | --- |
| [`pack`](#pack) | The bytes made smaller. |
| [`unpack`](#unpack) | The bytes that were packed. |
| [`unpack_at`](#unpack_at) | The stream that begins at data[at], whatever follows it, as `[bytes, the place behind it]`. |
| [`Packer`](#packer) | Makes bytes smaller that come in pieces. |
| [`Packer.add`](#packeradd) | Takes the next bytes, and gives what is ready, which often is nothing. |
| [`Packer.flush`](#packerflush) | Gives all that is needed to unpack what was added so far. |
| [`Packer.end`](#packerend) | Gives the end of the stream. |
| [`Packer.forget`](#packerforget) | Forgets what was added: what comes from now on copies nothing from before, so that it can be unpacked without that. |
| [`Unpacker`](#unpacker) | Unpacks a stream that comes in pieces. |
| [`Unpacker.add`](#unpackeradd) | Takes the next bytes, and gives all that they make known. |
| [`Unpacker.end`](#unpackerend) | Says that nothing more comes. |
| [`Unpacker.again`](#unpackeragain) | Goes on behind the end of a stream, with one that may copy from it, and gives what is in `rest`. |
| [`Unpacker.allow`](#unpackerallow) | Allows `most` more bytes from now on, whatever came out before. |

## pack

```omg
deflate.pack(data: [Int], level: Int := 6): Bytes
```

The bytes made smaller. `level` says how long to look for what can be left out: from 1, which
is fast, to 9, which is slow and a little smaller.

```omg
length(deflate.pack(bytes_repeat(65, 10_000)))   # 27
```

## unpack

```omg
deflate.unpack(data: [Int], most: Int? := none): Bytes
```

The bytes that were packed. A ValueError when `data` is damaged or cut short, when something
follows the end of the stream, or when more than `most` bytes come out.

```omg
alloc small := deflate.pack(string_bytes("Ada"))
bytes_to_string(deflate.unpack(small))     # "Ada"
deflate.unpack(small[:3])                  # ValueError
```

## unpack_at

```omg
deflate.unpack_at(data: [Int], at: Int := 0, most: Int? := none): List
```

The stream that begins at data[at], whatever follows it, as `[bytes, the place behind it]`.
For formats that have such streams inside. With `most` as in `unpack`: whoever knows how many
bytes there are gives that number, and saves memory.

```omg
alloc file := string_bytes("head") + deflate.pack(string_bytes("Ada")) + string_bytes("tail")
alloc [name, behind] := deflate.unpack_at(file, 4)
bytes_to_string(name)                      # "Ada"
bytes_to_string(file[behind:])             # "tail"
```

## Packer

```omg
deflate.Packer(level: Int := 6, reach: Int := 32768)
```

Makes bytes smaller that come in pieces. What the calls give, one after the other, is the
stream. It keeps what it gets until there are 256 KB, so most calls of `add` give nothing.

```omg
alloc p := deflate.Packer()
alloc out := p.add(string_bytes("to be, ")) + p.add(string_bytes("or not to be")) + p.end()
bytes_to_string(deflate.unpack(out))       # "to be, or not to be"
```

The messages of a WebSocket are each `p.add(message) + p.flush()` without the last four bytes,
which are always 0, 0, 255 and 255.

`reach` is how far back it may copy from, up to 32768 bytes. Less is for others who keep
less.

## Packer.add

```omg
add(data: [Int]): Bytes
```

Takes the next bytes, and gives what is ready, which often is nothing.

## Packer.flush

```omg
flush(): Bytes
```

Gives all that is needed to unpack what was added so far. This costs a few bytes each
time, so not after every line.

## Packer.end

```omg
end(): Bytes
```

Gives the end of the stream. Nothing can be added after that.

## Packer.forget

```omg
forget()
```

Forgets what was added: what comes from now on copies nothing from before, so that it can
be unpacked without that. It is for the moment after `flush`.

## Unpacker

```omg
deflate.Unpacker(most: Int? := none)
```

Unpacks a stream that comes in pieces. `done` is true when it has ended, and `rest` has the
bytes that came after its end. More than `most` bytes in all are a ValueError.

```omg
alloc small := deflate.pack(string_bytes("Ada"))
alloc u := deflate.Unpacker(1000)
alloc out := u.add(small[:2]) + u.add(small[2:])
u.end()                                    # none
[bytes_to_string(out), u.done]             # ["Ada", true]
```

## Unpacker.add

```omg
add(data: [Int]): Bytes
```

Takes the next bytes, and gives all that they make known. A ValueError when the stream is
damaged or gives more than `most` bytes, and from then on always.

## Unpacker.end

```omg
end()
```

Says that nothing more comes. A ValueError when the stream is not complete.

## Unpacker.again

```omg
again(): Bytes
```

Goes on behind the end of a stream, with one that may copy from it, and gives what is in
`rest`. A WebSocket may end a stream with a message and go on with the next one.

## Unpacker.allow

```omg
allow(most: Int?)
```

Allows `most` more bytes from now on, whatever came out before. A WebSocket says this
before each message.
