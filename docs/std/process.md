<!-- Made from std/process.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/process

Run other programs, feed them, and keep what they say.

  import "std/process" as process

  alloc r := process.run(["git", "status"], {})
  if r.code == 0 { emit r.stdout } else { emit r.stderr }

  # ls | wc -l
  emit process.pipeline([["ls"], ["wc", "-l"]], {}).stdout

These wait until the programs have ended. To go on in the meantime, use
the builtins below them: process_start, process_wait, process_stop, and
tcp_read, tcp_write and tcp_poll on the pipes.

Options, all of them optional:

  input       what the first program reads: a string or a list of bytes
  stdin       otherwise, as in process_start ("null", "<path", a handle)
  stdout      where the output goes, when it is not to be kept
  stderr      the same for errors; "stdout" puts them with the output
  dir, env    the directory to start in, and changes to the environment
  user        who the programs run as: {uid, gid, groups} (only root may)
  timeout_ms  stop the programs when they take longer than this
  bytes       true: stdout and stderr as lists of bytes, not as text

The result: `code` (of the last program), `codes` (of each), `stdout`,
`stderr` ("" for what was not kept) and `timed_out`.

| | |
| --- | --- |
| [`pipeline`](#pipeline) | Run several programs at once, each reading what the one before it writes, as `a \| b \| c` does in a shell. |
| [`run`](#run) | Run one program and wait for it. |

## pipeline

```omg
process.pipeline(commands: [[String]], options: Dict): Dict
```

Run several programs at once, each reading what the one before it
writes, as `a | b | c` does in a shell. `commands` is a list with a
list of strings for each.

## run

```omg
process.run(argv: [String], options: Dict): Dict
```

Run one program and wait for it.
