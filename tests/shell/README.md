# What the command shell is tested with

`tests/shell.sh` runs all of this. The files:

| File | What it is |
| ---- | ---------- |
| `cases.txt` | 300 scripts, written by hand, a line `--` between them. dash and bash give the same answer to every one, so they are what a shell has to do, not what one shell does. |
| `pipelines.txt` | 25 pipelines of the programs in [`tools/unix/`](../../tools/unix/), which come before the system's own on `PATH`. |
| `compare.omg` | Runs scripts in two shells and compares what they print and their exit status; or makes up scripts from a seed and runs them in three. |
| `typing.omg` | A small terminal with a person at it: types keys at the shell and looks at the screen after each step. |

No answers are kept in files. The system's shell gives them each time.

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
