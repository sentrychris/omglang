# The command shell

A shell for [OMG OS](../os/), written in OMG: commands from a terminal
or from a script, pipes, redirection, background jobs, history and
completion. It is an ordinary program, without raw mode, and runs on
OMG OS, where it is `/bin/sh`, and on Linux. See also [what is
missing](#what-is-missing).

```sh
bin/omg --build tools/shell/shell.omg shell

./shell                                   # commands from the terminal
./shell script.sh one two                 # a script with two arguments
./shell -c 'ls | sort | head -n 3'
```

Build it for daily use. Interpreted it works too, but takes over a
second to start, and starts itself again for some parts of a script.

It understands the language of `sh` as POSIX describes it, so scripts
written for `sh` run in it. bash's additions (`[[ ]]`, arrays, `<( )`,
`<<<`, `function`, `${x:1:2}`) are not part of that and are mistakes
here.

## At the terminal

| Key | |
| --- | --- |
| Tab | Completes commands, files, `$variables` and `~users`. Tab again lists the choices. |
| Up, Down; Ctrl-P, Ctrl-N | Older and newer commands |
| Ctrl-R | Search the history while typing; again for the one before |
| Left, Right; Ctrl-B, Ctrl-F | One character; with Ctrl or Alt one word |
| Home, End; Ctrl-A, Ctrl-E | Start and end of the line |
| Ctrl-W, Ctrl-U, Ctrl-K | Cut a word, to the start, to the end |
| Ctrl-Y | Put it back |
| Ctrl-L | Clear the screen |
| Ctrl-C | Drop the line, or end the running program |
| Ctrl-Z | Halt the running program: `fg` and `bg` let it go on |
| Ctrl-D | On an empty line: leave |

A line may be longer than the screen, and pasted text is not run before
you press Enter. An unfinished command (`for x in a b`, an open quote)
goes on in the next line.

- **History** is kept in `$HISTFILE`, `~/.omg_shell_history` if that is
  not set, which only you can read. The last `$HISTSIZE` commands stay,
  2,000 without it. `history` lists them, `history 10` the last ten. A
  line that starts with a blank is not kept.
- **Again**: `!!` in a line stands for the last command, `!$` for its last
  word, `!ls` for the last command that began so, `!?txt` for one with this in
  it, `!12` and `!-2` for one by number. A part of it comes after a colon
  (`!ls:2`, `!!:1-3`, `!!:*`), and so does a change: `:h` and `:t` for the folder
  and the name of a file, `:r` without its ending, `:s/old/new/`, `:p` to look
  only. `^old^new` is the last command with another word. What it means is
  shown before it runs. `\!`, single quotes, and `set +H` turn it off.
  `fc -s old=new ls` does the same as a command, `fc` opens the last command in
  `$FCEDIT`, `$EDITOR` or `nano` and runs what you save, and `fc -l` lists the last 16.
- **The prompt** is `PS1`, and `PS2` for the lines that follow, with
  `$variables` and `$(commands)` in them.
- **The window** of a terminal is called after the folder while the shell
  waits, and after the command while one runs, where `$TERM` begins with
  `xterm`.
- **At the start** the shell reads the file that `$ENV` names, or
  `~/.shellrc`. Aliases go there.
- **Jobs**: `command &` runs in the background, and Ctrl-Z halts what runs
  in front, a pipe and `( … )` as a whole. What followed it in the line is
  dropped. `jobs` lists them, `bg` lets one go on behind, `fg` in front,
  `kill %1` ends one. `%%` is the one that was halted last or started
  last, `%-` the one before, `%name` the one that begins so. A job behind
  that reads the terminal is halted until it is in front. `set +m` turns all
  of this off: then Ctrl-Z does nothing.
- **Leaving** while jobs stand still is refused once, and ends them the
  second time.

## What it can do

- `|`, `&&`, `||`, `;`, `&`, `!`, `( )`, `{ }`, `if`, `while`, `until`,
  `for`, `case`, functions with `local`.
- `<`, `>`, `>>`, `<>`, `>|`, `2>&1`, `<&-` and here-documents, on
  descriptors 0 to 9.
- `$x` and the whole family of `${x:-word}`, `${x#pattern}`, `${#x}`;
  `$(command)`, `` `command` ``, `$((sums))` with 64 bits and all
  operators of C; `*`, `?`, `[a-z]`, `[[:alpha:]]`; `~`.
- `set -e`, `-u`, `-x`, `-f`, `-n`, `-v`, `-a`, `-C`, `-m`; `trap` for
  `EXIT` and every signal that can be caught.
- Built in: `.` `:` `[` `alias` `bg` `break` `cd` `command` `continue`
  `echo` `eval` `exec` `exit` `export` `false` `fc` `fg` `getopts` `hash`
  `history` `jobs` `kill` `local` `printf` `pwd` `read` `readonly`
  `return` `set` `shift` `test` `times` `trap` `true` `type` `ulimit`
  `umask` `unalias` `unset` `wait`.

## What is missing

- It runs on Linux and on OMG OS. It does not run on Windows, and on
  macOS it is not tested.
- **A descriptor that the shell was started with stays open** until it
  ends, also after `exec 3>&-`, though neither the script nor the
  programs it starts can use it any more. Whoever reads the other end of
  a pipe there waits until the shell has ended. A program for which 0, 1
  or 2 is closed (`>&-`) gets `/dev/null` instead.
- **A folder cannot be opened** (`exec 9<dir`, which some scripts do for
  `flock 9`): `file_open` of the language refuses it.
- `( … )` in a script is no process of its own, so a signal with a trap
  that comes while it runs waits until it has ended. A loop typed at the
  terminal ends when Ctrl-Z halts a program in it; only that program is
  left as a job.
- `exec program` takes the place of the shell, but not in `( … )` or at the
  end of a pipe in a script, which are no processes of their own: there the
  shell waits for the program.
- No `fc`, and no `!!`.

## How it works

There is no `fork()` in OMG, and OMG OS may never have one. So a part of
a script that must run beside the rest (`{ …; } | …`, `( … ) &`) runs in
a second process of this same program. It gets the text of that part
together with the variables, functions, options and streams it needs.
Everything else stays in one process: `( … )` in the foreground works on
a copy of the variables, and `$(echo …)` with built-in commands starts
nothing at all.

The copy travels in the environment of the new process, which only its
owner can read; above 100,000 bytes in a file with a random name in
`$TMPDIR` that nobody else can open and that the reader removes.

| File | What is in it |
| ---- | ------------- |
| `shell.omg` | The command line, scripts, the parts that run in a process of their own |
| `syntax.omg` | Text to a tree of commands and words |
| `expand.omg` | Variables, and words to arguments: `$x`, fields, `~` |
| `pattern.omg` | `*`, `?` and `[ ]`, for file names and `case` |
| `arith.omg` | `$(( ))` |
| `run.omg` | Runs the tree: pipes, redirection, jobs, traps |
| `builtins.omg` | `echo`, `test`, `read`, `printf` and the others that need nothing from `run.omg` |
| `numbers.omg` | Exact `%f`, `%e` and `%g` for `printf` |
| `streams.omg` | The table of descriptors |
| `signals.omg` | Signals: their names, those that came, sending them |
| `state.omg` | Everything the shell knows, and how it is copied and packed |
| `past.omg` | `!!`, `!$` and `^old^new`: earlier commands in what is typed |
| `terminal.omg` | A session at a terminal: prompts, history, messages about jobs |
| `line.omg` | Editing a line |
| `complete.omg` | What Tab offers |

## How it is tested

`tests/run.sh shell`. Every test script also runs in `dash`, and both
must print the same and end with the same status: 332 scripts written by
hand, 25 pipelines of the programs in [`../unix/`](../unix/), and 500
made up from a seed. Then a program types at it on a terminal and looks
at the screen. See [`tests/shell/README.md`](../../tests/shell/README.md).

Measured on 2026-12-25 on a cloud machine: it starts in 0.75 ms (dash:
1.5 ms), and a loop that counts to 100,000 takes 1.5 to 2.4 seconds, 10
to 14 times as long as in dash.
