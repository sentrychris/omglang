<!-- Made from std/process.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/process

Run other programs, feed them, and keep what they say.

```omg
import "std/process" as process

alloc r := process.run(["sort"], {input: "pear\nfig\n"})
r.code                                     # 0
r.stdout                                   # "fig\npear\n"

process.text(["echo", "two  words"])       # "two  words"
```

A program and what it is told are a list, so a blank or a `;` in a name means nothing to
any shell: there is none.

These wait until the programs have ended and keep all that they say. To go on in the
meantime, or to read a long output line by line, start the program with a builtin and put
a Reader of `std/io` on its pipe:

```omg
import "std/io" as io
alloc p := process_start(["sort"], {stdin: "pipe", stdout: "pipe"})
tcp_write(p.stdin, "pear\nfig\n")
tcp_close(p.stdin)
alloc out := io.Reader(p.stdout)
out.line()                                 # "fig"
out.close()
process_wait(p.process, -1)                # 0
```

| Option | |
| --- | --- |
| `input` | what the first program reads: a text or a list of bytes |
| `stdin` | otherwise, as in `process_start`: `"null"`, `"<path"`, a handle |
| `stdout` | where the output goes, when it is not to be kept |
| `stderr` | the same for errors; `"stdout"` puts them with the output |
| `dir`, `env` | the folder to start in, and changes to the environment |
| `user` | who the programs run as: `{uid, gid, groups}` (only root may) |
| `timeout_ms` | end the programs when they take longer than this |
| `group` | `true`: the time limit also ends all that the programs have started themselves, such as the compilers of a `make`. Ctrl-C in the terminal then no longer reaches them. Not on Windows |
| `most` | how many bytes of output and errors are kept at most. When there are more, the programs are ended and there is a ProcessError.Limit. A program that never stops to write would otherwise fill the memory |
| `bytes` | `true`: `stdout` and `stderr` as lists of bytes, not as text |

None of them has to be there, and one that is `none` counts as left out. The result is a dict: `code` (of the last program, 0 when
all went well), `codes` (of each), `stdout`, `stderr` (`""` for what was not kept) and
`timed_out`.

| | |
| --- | --- |
| [`pipeline`](#pipeline) | Run several programs at once, each reading what the one before it writes, as `a \| b \| c` does in a shell. |
| [`run`](#run) | Run one program and wait for it. |
| [`text`](#text) | What a program says, without the ends of lines behind it, as `$(...)` in a shell. |

## pipeline

```omg
process.pipeline(commands: [[String]], options: Dict := {}): Dict
```

Run several programs at once, each reading what the one before it writes, as `a | b | c`
does in a shell. `commands` is a list with a list of texts for each.

```omg
alloc words := process.pipeline([["sort"], ["uniq"]], {input: "pear\nfig\npear\n"})
words.stdout                               # "fig\npear\n"
```

## run

```omg
process.run(argv: [String], options: Dict := {}): Dict
```

Run one program and wait for it. What it is told stands in the list behind its name, each by
itself and without quotes: no shell takes it apart.

```omg
process.run(["echo", "a  b", "*"]).stdout  # "a  b *\n"
process.run(["sort"], {input: "b\na\n"}).stdout  # "a\nb\n"
process.run(["sleep", "5"], {timeout_ms: 20}).timed_out  # true
```

## text

```omg
process.text(argv: [String], options: Dict := {}): String
```

What a program says, without the ends of lines behind it, as `$(...)` in a shell. When it ends with
another code than 0, or takes longer than `timeout_ms`, that is an error whose
text has the code and the last line that the program wrote to its errors.

```omg
process.text(["sort"], {input: "b\na\n"})  # "a\nb"
process.text(["sort", "no such file"])     # ProcessError
process.text(["sleep", "5"], {timeout_ms: 20})  # ProcessError.Timeout
```
