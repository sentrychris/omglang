<!-- Made from std/gzip.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/gzip

Files made smaller as gzip does it (RFC 1952), which every system and every web server understands.

```omg
import "std/gzip" as gzip

alloc text := string_bytes("to be, or not to be, that is the question")
alloc small := gzip.pack(text)
gzip.unpack(small) == text                 # true
```

A file, there and back, with [std/files](files.md):

```omg
import "std/files" as files

files.save("letter.txt", "Dear Ada,")
files.save("letter.txt.gz", gzip.pack(files.read_bytes("letter.txt")))
bytes_to_string(gzip.unpack(files.read_bytes("letter.txt.gz")))   # "Dear Ada,"
```

What comes from somebody else can be small and become very large, a thousand times as many
bytes. Say how many are enough, and more of them are a ValueError before they are made:

```omg
gzip.unpack(small, 10)                     # ValueError
```

What does not fit into memory goes through a `Packer` and an `Unpacker` in pieces of any size.
Several gzip files one after the other are one, as they are for gzip itself.

| | |
| --- | --- |
| [`pack`](#pack) | The bytes made smaller. |
| [`unpack`](#unpack) | The bytes that were packed. |
| [`Packer`](#packer) | Makes bytes smaller that come in pieces. |
| [`Packer.add`](#packeradd) | Takes the next bytes, and gives what is ready, which often is nothing. |
| [`Packer.flush`](#packerflush) | Gives all that is needed to unpack what was added so far, at the cost of a few bytes. |
| [`Packer.end`](#packerend) | Gives the end of the file. |
| [`Unpacker`](#unpacker) | Unpacks a file that comes in pieces. |
| [`Unpacker.add`](#unpackeradd) | Takes the next bytes, and gives what they make known. |
| [`Unpacker.end`](#unpackerend) | Says that nothing more comes. |

## pack

```omg
gzip.pack(data: [Int], level: Int := 6): Bytes
```

The bytes made smaller. `level` is 1 (fast) to 9 (slow, and a little smaller). The same
bytes always give the same: there is no time in it and no name.

```omg
length(gzip.pack(bytes_repeat(65, 10_000)))      # 45
```

## unpack

```omg
gzip.unpack(data: [Int], most: Int? := none): Bytes
```

The bytes that were packed. A ValueError when `data` is damaged or cut short, when something
else follows its end (zeros may), or when more than `most` bytes come out.

```omg
alloc small := gzip.pack(string_bytes("Ada"))
bytes_to_string(gzip.unpack(small))        # "Ada"
gzip.unpack(small[:5])                     # ValueError
```

## Packer

```omg
gzip.Packer(level: Int := 6)
```

Makes bytes smaller that come in pieces. What the calls give, one after the other, is the
file. It keeps what it gets for a while, so most calls of `add` give nothing.

```omg
alloc p := gzip.Packer()
alloc out := p.add(string_bytes("to be, ")) + p.add(string_bytes("or not to be")) + p.end()
bytes_to_string(gzip.unpack(out))          # "to be, or not to be"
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
gzip.Unpacker(most: Int? := none)
```

Unpacks a file that comes in pieces. `done` is true when it has ended; if another one follows,
it is false again until that has ended too. `rest` has what came behind the end and is no
gzip file. More than `most` bytes in all are a ValueError.

```omg
alloc small := gzip.pack(string_bytes("Ada"))
alloc u := gzip.Unpacker(1000)
alloc out := u.add(small[:7]) + u.add(small[7:])
u.end()                                    # none
[bytes_to_string(out), u.done]             # ["Ada", true]
```

## Unpacker.add

```omg
add(data: [Int]): Bytes
```

Takes the next bytes, and gives what they make known. A ValueError when the file is damaged or gives more
than `most` bytes, and from then on always.

## Unpacker.end

```omg
end()
```

Says that nothing more comes. A ValueError when the file is not complete.
