<!-- Made from std/process.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/process

Run other programs, feed them, and keep what they say.

```omg
import "std/process" as process

alloc r := process.run(["sort"], {input: "pear\nfig\n"})
r.code                                     # 0
r.stdout                                   # "fig\npear\n"
```

A program and what it is told are a list, so a blank or a `;` in a name means nothing to
any shell: there is none.

These wait until the programs have ended. To go on in the meantime, use the built-in
functions below them: `process_start`, `process_wait`, `process_stop`, and `tcp_read`,
`tcp_write` and `tcp_poll` on the pipes.

| Option | |
| --- | --- |
| `input` | what the first program reads: a text or a list of bytes |
| `stdin` | otherwise, as in `process_start`: `"null"`, `"<path"`, a handle |
| `stdout` | where the output goes, when it is not to be kept |
| `stderr` | the same for errors; `"stdout"` puts them with the output |
| `dir`, `env` | the folder to start in, and changes to the environment |
| `user` | who the programs run as: `{uid, gid, groups}` (only root may) |
| `timeout_ms` | stop the programs when they take longer than this |
| `bytes` | `true`: `stdout` and `stderr` as lists of bytes, not as text |

None of them has to be there. The result is a dict: `code` (of the last program, 0 when
all went well), `codes` (of each), `stdout`, `stderr` (`""` for what was not kept) and
`timed_out`.

| | |
| --- | --- |
| [`pipeline`](#pipeline) | Run several programs at once, each reading what the one before it writes, as `a \| b \| c` does in a shell. |
| [`run`](#run) | Run one program and wait for it. |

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
