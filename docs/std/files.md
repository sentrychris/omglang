<!-- Made from std/files.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/files

Reading and writing files, and folders with everything in them.

```omg
import "std/files" as files
```

Much is built into the language: `read_file(path)` gives a whole text file,
`file_exists(path)`, `is_dir(path)`, `read_dir(path)` the names in a folder,
`make_dir(path)`, `file_remove(path)`, `file_rename(old, new)` and `file_info(path)`.
Taking paths apart is in `std/path`.

A link in a folder is one of its entries, not a way out of it: what the link leads to
is neither visited nor removed.

| | |
| --- | --- |
| [`walk`](#walk) | The path of everything below the folder `dir`, each folder before what is in it, by name. |
| [`remove_tree`](#remove_tree) | Remove whatever is at `path`: a file, a link, or a folder with everything in it. |
| [`save`](#save) | Write a whole file: a text, or a byte list. |
| [`add_to`](#add_to) | Add a text or bytes to the end of a file. |
| [`lines`](#lines) | The lines of a text file, without what ends them. |
| [`each_line`](#each_line) | Give `fn` one line after the other. |
| [`read_bytes`](#read_bytes) | All bytes of a file, as a byte list. |
| [`copy`](#copy) | Copy a file, or a folder with everything in it. |
| [`matching`](#matching) | Everything below the folder `dir` whose name looks like `pattern`: `*` stands for any characters, `?` for one, `[a-c]` for one of these. |
| [`temp_dir`](#temp_dir) | A new empty folder for files that nobody needs for long, which only this user can look into. |
| [`home`](#home) | The folder of the user who runs this program. |
| [`data_dir`](#data_dir) | The folder in which the program `name` keeps what it has to remember, as it is usual on this system. |

## walk

```omg
files.walk(dir: String, leave_out: Bool := false): [String]
```

The path of everything below the folder `dir`, each folder before what is in it, by
name. A folder that this user may not look into is a FileError. With `true` as
`leave_out` such a one is there and what is in it is not.

```omg
make_dir("trip/photos")
files.save("trip/plan.txt", "leave at 8")
files.walk("trip")                         # ["trip/photos", "trip/plan.txt"]
```

## remove_tree

```omg
files.remove_tree(path: String)
```

Remove whatever is at `path`: a file, a link, or a folder with everything in it. It does
not ask, and there is no way back. Nothing there is fine. Below `path` every name is
looked up in the folder that is open for it, so nobody who puts a link in the way
meanwhile can have something elsewhere removed.

```omg
make_dir("build/objects")
files.remove_tree("build")
file_exists("build")                       # false
```

## save

```omg
files.save(path: String, data: List | String | Proc)
```

Write a whole file: a text, or a byte list. Whatever happens meanwhile, a full disk,
a power cut or another program that reads it, there is either all of `data` at `path`
or what was there before; and once this returns, the disk has it. The permissions
stay. The owner stays only if this program may give files away: otherwise it is who
runs it. Of a link the file that it leads to is replaced.

```omg
files.save("notes.txt", "milk\nbread\n")
read_file("notes.txt")                     # "milk\nbread\n"
```

`data` can also be a proc that gives the next piece each time it is called, and an empty
one at the end, for what is too large to hold in memory.

## add_to

```omg
files.add_to(path: String, data: List | String)
```

Add a text or bytes to the end of a file. It is made if it is not there.

```omg
files.save("log.txt", "one\n")
files.add_to("log.txt", "two\n")
files.lines("log.txt")                     # ["one", "two"]
```

## lines

```omg
files.lines(path: String): [String]
```

The lines of a text file, without what ends them.

```omg
files.save("names.txt", "Ada\nBo\n")
files.lines("names.txt")                   # ["Ada", "Bo"]
```

## each_line

```omg
files.each_line(path: String, fn: Proc | Dict)
```

Give `fn` one line after the other. The file is never in memory as a whole, so it may
have any size; only a single line has to fit. When `fn` returns false, that was the last
one.

```omg
alloc longest := ""
files.save("words.txt", "to\nbelieve\nor\n")
files.each_line("words.txt", proc(line) {
    if length(line) > length(longest) { longest := line }
})
longest                                    # "believe"
```

## read_bytes

```omg
files.read_bytes(path: String): Bytes
```

All bytes of a file, as a byte list. For a text there is the builtin `read_file`.

```omg
files.save("dot.bin", [1, 2, 255])
files.read_bytes("dot.bin")                # [1, 2, 255]
```

## copy

```omg
files.copy(from: String, to: String)
```

Copy a file, or a folder with everything in it. A file that is there already is replaced as
a whole, and what a folder has besides stays.

Permissions are copied, but not those that lend somebody's rights to a program (set-user-ID).
Owners and times are not. Until all is there, only this user can look into new folders.
Links in a folder stay links, and none that is in the way is followed: a file replaces it,
and for a folder it is an error. Of `from` and `to` themselves it is what they lead to that
counts.

```omg
files.save("a.txt", "hello")
files.copy("a.txt", "b.txt")
read_file("b.txt")                         # "hello"
```

## matching

```omg
files.matching(dir: String, pattern: String): [String]
```

Everything below the folder `dir` whose name looks like `pattern`: `*` stands for any
characters, `?` for one, `[a-c]` for one of these. Folders that this user may not look
into are left out.

```omg
make_dir("bank/old")
files.save("bank/may.csv", "")
files.save("bank/old/april.csv", "")
files.save("bank/read.me", "")
files.matching("bank", "*.csv")            # ["bank/may.csv", "bank/old/april.csv"]
```

## temp_dir

```omg
files.temp_dir(name: String := "omg"): String
```

A new empty folder for files that nobody needs for long, which only this user can
look into. Who makes it removes it.

```omg
alloc dir := files.temp_dir()
files.save(dir + "/draft.txt", "...")
files.remove_tree(dir)
is_dir(dir)                                # false
```

## home

```omg
files.home(): String
```

The folder of the user who runs this program.

## data_dir

```omg
files.data_dir(name: String): String
```

The folder in which the program `name` keeps what it has to remember, as it is usual
on this system. It is made if it is not there. On Linux that is
`~/.local/share/NAME`, on macOS `~/Library/Application Support/NAME`, on Windows
`%APPDATA%\NAME`.
