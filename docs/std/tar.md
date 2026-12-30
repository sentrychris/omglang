<!-- Made from std/tar.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/tar

Archives as tar makes them: folders and files in one file, for backups, packages and containers.

```omg
import "std/tar" as tar
import "std/files" as files

make_dir("notes/old")
files.save("notes/today.txt", "buy milk")
tar.pack("notes", "notes.tar")
[e.name for e in tar.entries("notes.tar")] # ["notes", "notes/old", "notes/today.txt"]

tar.unpack("notes.tar", "there")           # 3
read_file("there/notes/today.txt")         # "buy milk"
```

An archive can come from anybody, and whoever made it has chosen the names in it. `unpack`
writes below its folder and nowhere else: what would lead out of it is a ValueError.

A `Reader` and a `Writer` go through an archive one entry after the other, whatever its size, and
need no files: the one takes it from a connection or another program, the other makes it out
of what is in memory.

```omg
alloc w := tar.Writer()
w.save("hello.txt", "Hello!")
alloc r := tar.Reader(w.bytes())
alloc said := []
loop r.next() != none { append(said, f"{r.entry.name}: {r.text()}") }
said                                       # ["hello.txt: Hello!"]
```

All tar programs of today can read what is written here: it is the format of POSIX, with `pax`
headers for names and numbers that are too long for it. The formats of GNU tar are read too, those
with holes in their files (`--sparse`) included. What is read keeps no extended attributes and no
access lists.

| | |
| --- | --- |
| [`Entry`](#entry) | One thing in an archive. |
| [`Reader`](#reader) | Goes through an archive. |
| [`Reader.next`](#readernext) | Go to the next entry, and give it. |
| [`Reader.read`](#readerread) | What is in the entry, at most `most` bytes at once, and nothing at its end. |
| [`Reader.rest`](#readerrest) | All that is left in the entry. |
| [`Reader.text`](#readertext) | The same as a text. |
| [`Reader.close`](#readerclose) | Closes what is read from, too. |
| [`entries`](#entries) | All entries of an archive, without what is in them. |
| [`unpack`](#unpack) | Take everything out of an archive and put it below `folder`, which is made if it is not there. |
| [`Writer`](#writer) | Makes an archive. |
| [`Writer.add`](#writeradd) | Add what is at `path` on the disk: a file, a link, or a folder with everything in it. |
| [`Writer.save`](#writersave) | Add a file that is not on the disk: a text, or bytes. |
| [`Writer.put`](#writerput) | Add an entry as it is. |
| [`Writer.flush`](#writerflush) | Pass on what was written so far. |
| [`Writer.bytes`](#writerbytes) | The archive, when it is made in memory. |
| [`Writer.close`](#writerclose) | Write the end, and close what is written to. |
| [`pack`](#pack) | Make an archive out of a file, a folder with everything in it, or a list of such paths. |

## Entry

```omg
tar.Entry(name: String, about: Dict := {})
```

One thing in an archive.

| | |
| --- | --- |
| `name` | its path in the archive, with `/` between the folders. It is what whoever made the archive has written: do not open a file by it, `unpack` knows what to refuse |
| `kind` | `"file"`, `"dir"`, `"link"`, `"hard"` (another name of a file that came before), or `"pipe"`, `"char"` and `"block"` for what a system has in /dev |
| `size` | how many bytes are in it, 0 for all but files |
| `mode` | the permission bits, as `file_info` has them |
| `mtime` | when it was changed last, as `time_ms()` counts. tar keeps whole seconds |
| `to` | where a link leads, or the name of the file that a `"hard"` one is |
| `uid`, `gid`, `user`, `group` | whom it belongs to, as numbers and as names, which may be `""` |
| `major`, `minor` | the numbers of a device |

`about` gives any of them but the name.

```omg
alloc e := tar.Entry("bin/run", {mode: 0o755})
[e.name, e.kind, e.mode]                   # ["bin/run", "file", 493]
```

## Reader

```omg
tar.Reader(source: String | List | Int | Dict, options: Dict := {})
```

Goes through an archive. `source` is a path, bytes, a handle, or an object with
`read(most)`, as for `io.Reader`. `next()` gives the next entry, `entry` is the one where the Reader
is, and `read`, `rest` and `text` give what is in it. What was not read is passed over.

The one option is `most`: how many bytes may be in all files together, each entry counted as 512
more. What goes beyond is a ValueError. So is an archive that is damaged or ends too early.

```omg
alloc w := tar.Writer()
w.save("a.txt", "one")
w.save("b.txt", "two")
alloc r := tar.Reader(w.bytes())
r.next().name                              # "a.txt"
r.next().name                              # "b.txt"
r.text()                                   # "two"
r.next()                                   # none
```

## Reader.next

```omg
next(): Entry?
```

Go to the next entry, and give it. `none` after the last one.

## Reader.read

```omg
read(most: Int := 65536): Bytes
```

What is in the entry, at most `most` bytes at once, and nothing at its end. So a Reader is
itself a source for `io.Reader`, `csv.Reader` and all others that read in pieces.

## Reader.rest

```omg
rest(most: Int? := none): Bytes
```

All that is left in the entry. More than `most` bytes are a ValueError.

## Reader.text

```omg
text(most: Int? := none): String
```

The same as a text.

## Reader.close

```omg
close()
```

Closes what is read from, too.

## entries

```omg
tar.entries(source: String | List | Int | Dict): [Entry]
```

All entries of an archive, without what is in them.

```omg
alloc w := tar.Writer()
w.save("a/b.txt", "one")
[[e.name, e.size] for e in tar.entries(w.bytes())] # [["a/b.txt", 3]]
```

## unpack

```omg
tar.unpack(source: String | List | Int | Dict, folder: String, options: Dict := {}): Int
```

Take everything out of an archive and put it below `folder`, which is made if it is not there.
Gives how many entries that were.

Nothing is ever written outside of `folder`. An entry that would do that, by `..` in its name
or through a link, is a ValueError, and so is a link that leads out of the folder, and what
Windows cannot have there. A name that begins with `/` counts from `folder`. Files that are in the
way are replaced, and folders that are there already stay as they are. When something is wrong,
what came before it stays there. The options are

- `most`: how many bytes may come out in all, each entry counted as 512 more. Say it for
  archives that come from others: they can fill a disk,
- `only`: a proc that gets each entry and says whether it is wanted. It may change it,
  its name for example,
- `strip`: how many folders to leave out at the beginning of each name. Packages often have
  one folder with everything in it,
- `keep`: files that are there already stay as they are,
- `trusted`: for archives of your own, such as backups. Links may lead anywhere, the permission
  bits are those of the archive with nothing taken away, and pipes are made. Such links stay:
  what is unpacked into the same folder later goes through them, as through any link of yours,
- `owner`: everything belongs to whom the archive says, by the numbers. Only root may do that,
- `wrong`: a proc that gets an entry that was refused or could not be written, and the error. The
  rest is unpacked then. A damaged archive and a full disk end it anyway.

```omg
alloc w := tar.Writer("tool.tar")
w.save("tool-1.2/README", "Read me")
w.save("tool-1.2/../../passwd", "bad")     # ValueError
w.close()
tar.unpack("tool.tar", "tool", {strip: 1, most: 10_000_000})   # 1
read_file("tool/README")                   # "Read me"
```

## Writer

```omg
tar.Writer(target: String | List | Int | Dict | None := none, options: Dict := {})
```

Makes an archive. It goes to a path, a handle, an object with `write(data)`, or
to memory when nothing is said: then `bytes()` gives it. It ends with `close()`, and
without that it is not whole. The options are

- `mtime`: this time for all entries, in place of their own,
- `owner`: with `false` nothing is said about whom files belong to. With this and an `mtime`,
  the same files always give the same bytes,
- `only`: a proc that gets the path of each thing that `add` comes to, and says whether it
  belongs into the archive. Of a folder that does not, nothing is taken,
- `wrong`: a proc that gets a path that `add` could not read, and the error. The rest is
  packed then.

```omg
alloc w := tar.Writer("site.tar", {only: proc(p) { return p != "site/drafts" }})
make_dir("site/drafts")
w.add("site")
w.save("site/index.html", "<h1>Hello</h1>")
w.close()
[e.name for e in tar.entries("site.tar")]  # ["site", "site/index.html"]
```

## Writer.add

```omg
add(path: String, name: String? := none)
```

Add what is at `path` on the disk: a file, a link, or a folder with everything in it. In the
archive it is called `name`, or as the path without `/`, `./` and `../` at its beginning. With `""`
as the name of a folder there is only what is in it. A file with several names is there
once. Sockets are left out.

## Writer.save

```omg
save(name: String, data: String | List, about: Dict := {})
```

Add a file that is not on the disk: a text, or bytes. `about` gives what else an `Entry` has:
its `mode`, its `mtime`, which is now if nothing is said, and so on.

```omg
alloc w := tar.Writer()
w.save("bin/hello", "#!/bin/sh\necho Hello\n", {mode: 0o755})
tar.entries(w.bytes())[0].mode         # 493
```

## Writer.put

```omg
put(entry: Entry, source: List | Int | Dict | None := none)
```

Add an entry as it is. For a file `source` gives the `size` bytes that are in it: bytes, a
handle, or an object with `read(most)`. So entries go from one archive to another:

```omg
alloc old := tar.Writer()
old.save("a.txt", "one")
old.put(tar.Entry("docs", {kind: "dir", mode: 0o755}))
alloc r := tar.Reader(old.bytes())
alloc w := tar.Writer()
loop r.next() != none { w.put(r.entry, r) }
w.bytes() == old.bytes()               # true
```

## Writer.flush

```omg
flush()
```

Pass on what was written so far. For an archive that goes over a connection.

## Writer.bytes

```omg
bytes(): Bytes
```

The archive, when it is made in memory. This closes it.

## Writer.close

```omg
close()
```

Write the end, and close what is written to. Closing twice is fine.

## pack

```omg
tar.pack(from: String | [String], to: String | List | Int | Dict, options: Dict := {})
```

Make an archive out of a file, a folder with everything in it, or a list of such paths. It
goes to a path, a handle, or an object with `write(data)`. A file is there under its name only
when it is whole, so what was there before stays if something goes wrong.

`options` are those of `Writer`, and `name`: what the one file or folder is called in the archive.
With `""` a folder itself is not in it, only what it contains.

```omg
make_dir("site/css")
tar.pack("site", "site.tar", {name: "www"})
[e.name for e in tar.entries("site.tar")]  # ["www", "www/css"]
```
