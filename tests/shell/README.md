# What the command shell is tested with

`tests/shell.sh` runs all of this. The files:

| File | What it is |
| ---- | ---------- |
| `cases.txt` | 300 scripts, written by hand, a line `--` between them. dash and bash give the same answer to every one, so they are what a shell has to do, not what one shell does. |
| `pipelines.txt` | 25 pipelines of the programs in [`tools/unix/`](../../tools/unix/), which come before the system's own on `PATH`. |
| `compare.omg` | Runs scripts in two shells and compares what they print and their exit status; or makes up scripts from a seed and runs them in three. |
| `typing.omg` | A small terminal with a person at it: types keys at the shell and looks at the screen after each step. |
| `past.txt`, `past.omg` | Lines with `!!`, `!$` and `^old^new`, and what they mean. |
| `past.py` | Makes up such lines and compares with bash, by hand only. |

Only `past.txt` holds answers, those of bash 5.2 but for the seven at its end.
For everything else the system's shell gives them each time.

To look for more, build the parts and give another seed and more scripts
(3,000 take about 20 seconds):

```sh
bin/omg --build tools/shell/shell.omg /tmp/shell
bin/omg --build tests/shell/compare.omg /tmp/compare
mkdir -p /tmp/run/bin && ln -s /tmp/shell /tmp/run/bin/sh
/tmp/compare random dash "bash --posix" /tmp/shell /tmp/run 42 3000
```

"Open" are scripts where dash and bash do not agree with each other.
POSIX leaves nearly all of those to the shell.

One difference in some 20,000 scripts is known and left as it is: in a
word like `"$@"$*`, where a parameter is empty and `IFS` holds something
that is not a blank, dash makes more empty fields than it does for `$*`
alone. bash makes them everywhere, by a rule of its own.

`past.py` makes up commands and lines that repeat them, and asks bash for the
same with `history -p`:

```sh
python3 tests/shell/past.py bin/omg 42 words    # which words a command has
python3 tests/shell/past.py bin/omg 42 lines
```

It prints what differs. What was seen (9 of 7,200 words and 100 of 7,200 lines) and is left as it is: a `-` without a colon belongs to the name or
to what follows; `$!foo` is `$!` and `foo`; `:x` makes no empty words where two
blanks meet; `x=!(a)` and `[!` with a `]` behind it stay as they are; `<>|` is
`<>` and `|`; `>(` is two words, since this shell has no such files.
