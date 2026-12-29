<!-- Made from std/io.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/io

Reading and writing piece by piece.

```omg
import "std/io" as io
```

`read_file` and `std/files` take a file as a whole. A `Reader` and a `Writer` keep only a
small part of it in memory, so a file may be of any size, and what is read may be still on its
way: from a file, the output of another program, a connection, or bytes that are there already.

```omg
alloc out := io.Writer("fruit.txt")
for name in ["apple", "fig", "pear"] { out.line(name) }
out.close()

alloc from := io.Reader("fruit.txt")
from.line()                                    # "apple"
from.text()                                    # "fig\npear\n"
from.close()
```

Both have to be closed: what a Writer still holds is written by then. In a proc,
`defer out.close()` does that, whatever happens.

| | |
| --- | --- |
| [`Reader`](#reader) | Gives the lines or bytes of a source one after the other. |
| [`Reader.read`](#readerread) | What is there, at most `most` bytes, without waiting for more than some. |
| [`Reader.line`](#readerline) | The next line as a text, without what ends it (`\n` or `\r\n`), or `none` at the end. |
| [`Reader.each_line`](#readereach_line) | Call `fn` with one line after the other. |
| [`Reader.until`](#readeruntil) | The bytes up to a mark (a byte, a text or bytes), which is taken as well and is not among them. |
| [`Reader.exactly`](#readerexactly) | So many bytes, for formats where a length comes first. |
| [`Reader.peek`](#readerpeek) | The next `count` bytes, which stay there to be read. |
| [`Reader.skip`](#readerskip) | Leave out `count` bytes. |
| [`Reader.ended`](#readerended) | Is nothing left? |
| [`Reader.rest`](#readerrest) | All that is left, as bytes. |
| [`Reader.text`](#readertext) | All that is left, as a text. |
| [`Reader.close`](#readerclose) | Closes what is read from, too. |
| [`Writer`](#writer) | Collects what is written and passes it on in large pieces. |
| [`Writer.write`](#writerwrite) | Write a text (its UTF-8) or bytes. |
| [`Writer.line`](#writerline) | Write a text and `\n`. |
| [`Writer.flush`](#writerflush) | Pass on all that waits here. |
| [`Writer.bytes`](#writerbytes) | What was written to memory. |
| [`Writer.text`](#writertext) | The same as a text. |
| [`Writer.close`](#writerclose) | Writes what waits and closes what is written to. |
| [`copy`](#copy) | Everything that is left in `source`, to `target`. |
| [`input`](#input) | The input of this program: what another program sends it, or what somebody types. |

## Reader

```omg
io.Reader(source: String | List | Int | Dict, size: Int := 65536)
```

Gives the lines or bytes of a source one after the other. A source is

- a path, or `[folder, name]` (see `open_dir`),
- bytes,
- a handle: of `file_open`, or a pipe or terminal of `process_start`,
- an object with `read(most)`, which gives at most so many bytes, and none at the end: a
  connection, an unpacker, another Reader. If it has `close()`, that is called too.

`size` is how many bytes are asked for at once. `at` of the Reader says how many
bytes were taken from it so far.

```omg
alloc r := io.Reader(to_bytes("one\r\ntwo\n\nlast"))
r.line()                                       # "one"
r.at                                           # 5
r.read(2)                                      # to_bytes("tw")
[r.line(), r.line(), r.line(), r.line()]       # ["o", "", "last", none]
```

## Reader.read

```omg
read(most: Int := 65536): Bytes
```

What is there, at most `most` bytes, without waiting for more than some. At the end it
is empty.

```omg
alloc r := io.Reader(to_bytes("abc"))
r.read(2)                                  # to_bytes("ab")
r.read()                                   # to_bytes("c")
r.read()                                   # to_bytes("")
```

## Reader.line

```omg
line(most: Int? := none): String?
```

The next line as a text, without what ends it (`\n` or `\r\n`), or `none` at the end. A
last line that nothing ends counts as well. A line of more than `most` bytes is a
ValueError: for input from strangers, who may send one that never ends.

```omg
io.Reader(to_bytes("a long line\n")).line(5)     # ValueError
```

## Reader.each_line

```omg
each_line(fn: Proc | Dict)
```

Call `fn` with one line after the other. When it returns false, that was the last one.

```omg
alloc long := []
io.Reader(to_bytes("to\nbelieve\nor")).each_line(proc(line) {
    if length(line) > 2 { append(long, line) }
})
long                                       # ["believe"]
```

## Reader.until

```omg
until(mark: Int | String | List, most: Int? := none): Bytes?
```

The bytes up to a mark (a byte, a text or bytes), which is taken as well and is not
among them. When it does not come any more, all that is left; `none` at the
end. More than `most` bytes without it are a ValueError.

```omg
alloc r := io.Reader(to_bytes("key=value; next"))
bytes_to_string(r.until("="))              # "key"
bytes_to_string(r.until("; "))             # "value"
bytes_to_string(r.until("; "))             # "next"
r.until("; ")                              # none
```

## Reader.exactly

```omg
exactly(count: Int): Bytes?
```

So many bytes, for formats where a length comes first. `none` when nothing is left, and
a ValueError when the end comes in between.

```omg
alloc r := io.Reader(to_bytes([1, 2, 3]))
r.exactly(2)                               # to_bytes([1, 2])
r.exactly(2)                               # ValueError
```

## Reader.peek

```omg
peek(count: Int := 1): Bytes
```

The next `count` bytes, which stay there to be read. Fewer only when the end comes first.

```omg
alloc r := io.Reader(to_bytes("GIF89a..."))
bytes_to_string(r.peek(3))                 # "GIF"
r.at                                       # 0
```

## Reader.skip

```omg
skip(count: Int): Int
```

Leave out `count` bytes. Gives how many there were: fewer when the end came first.

## Reader.ended

```omg
ended(): Bool
```

Is nothing left? Waits until that is certain.

## Reader.rest

```omg
rest(): Bytes
```

All that is left, as bytes.

## Reader.text

```omg
text(): String
```

All that is left, as a text.

## Reader.close

```omg
close()
```

Closes what is read from, too. Closing twice is fine.

## Writer

```omg
io.Writer(target: String | List | Int | Dict | None := none, mode: String := "w", size: Int := 65536)
```

Collects what is written and passes it on in large pieces. It goes to

- a path, or `[folder, name]`. With `mode` `"w"` the file is made anew, `"a"` adds to what it
  has, and `"x"` raises an error when it is there already,
- a handle, of `file_open` or a pipe or terminal of `process_start`,
- an object with `write(data)`,
- memory, when nothing is said: `bytes()` and `text()` give what was written.

What is written waits until there are `size` bytes of it. `at` says how many
bytes were written so far.

```omg
alloc w := io.Writer()
w.write("one ")
w.line("line")
w.write([1, 2])
w.bytes()                                      # to_bytes("one line\n") + to_bytes([1, 2])
w.at                                           # 11
```

## Writer.write

```omg
write(data: String | List)
```

Write a text (its UTF-8) or bytes.

## Writer.line

```omg
line(text: String := "")
```

Write a text and `\n`.

## Writer.flush

```omg
flush()
```

Pass on all that waits here. For a file: other programs can see it then. That it
survives a power cut takes `file_sync` as well.

## Writer.bytes

```omg
bytes(): Bytes
```

What was written to memory.

## Writer.text

```omg
text(): String
```

The same as a text.

## Writer.close

```omg
close()
```

Writes what waits and closes what is written to. Closing twice is fine. In memory
everything stays to be asked for.

## copy

```omg
io.copy(source: String | List | Int | Dict, target: String | List | Int | Dict): Int
```

Everything that is left in `source`, to `target`. Both are what `Reader` and `Writer` take, or are
such objects already, which stay open. Gives the number of bytes.

```omg
io.copy(to_bytes("some text"), "copy.txt")     # 9
read_file("copy.txt")                          # "some text"
```

## input

```omg
io.input(): Reader
```

The input of this program: what another program sends it, or what somebody types. It is
the same Reader each time, and lines come as soon as they are there. The builtins
`stdin_readline` and `stdin_read` have a memory of their own: use one or the other.

```omg
alloc sum := 0.0
io.input().each_line(proc(line) { sum += float(line) })
emit sum
```
