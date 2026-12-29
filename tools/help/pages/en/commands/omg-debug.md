# omg-debug

Runs a program in OMG and stops where you say, to show what is in its variables.

    omg-debug [OPTION]... PROGRAM [ARGUMENT]...
    omg-debug --pid NUMBER PROGRAM
    omg-debug --dap

PROGRAM is a source file, or one that was built with `omg --build --steps`. It
stands before its first line then, and `(omg-debug)` waits for what you type.

Here the program runs as machine code. With `--vm`, and always on systems other than
Linux and OMG OS on x86-64, the bytecode interpreter runs it. That is slower, and works the same.
PROGRAM can be a file from `omg --compile` there.

- `-b`, `--break WHERE`: stop there: a line, `FILE:LINE` or the name of a proc, and with
  `if CONDITION` behind it only when that holds
- `-c`, `--command WORDS`: do this before asking; may be given again
- `--go`: do not stop at the first line
- `--library`: `step` also goes into the standard library
- `--vm`: let the bytecode interpreter run the program. Then procs of the program can be called
  while it stands, a variable can get any value, and a condition costs next to nothing
- `--pid NUMBER`: look at a program that runs already. It runs on when you leave. Not with `--vm`
- `--dir FOLDER`: the folder that the program starts in
- `--output FILE`: build the program there and leave it, for one that looks for files beside
  itself
- `--dap`: talk with an editor in the Debug Adapter Protocol
- `-h`, `--help`: a short text about how it is used

## Going on

| Type | It goes on |
| ---- | ---------- |
| `next`, `n` | to the next line, past the procs that this one calls. `next 5` does it five times |
| `step`, `s` | to the next line, also inside a proc that this one calls |
| `out`, `o` | until this proc is done, and says what it gave back |
| `until 20` | until line 20 |
| `go`, `g` | until something stops it |
| `restart` | from the beginning. Breakpoints stay |
| `quit`, `q` | not at all: the program ends |

An empty line does the last step once more. Ctrl+C stops a program that runs.

## Stopping

- `break 12`, `break file.omg:12` and `break total` stop there each time.
  `break 12 if n > 3` only when `n > 3`. `break` alone lists all, `clear 2` takes
  the second away, `clear all` all of them
- `log 12 n is {n}` writes that text whenever the program is there, and does not stop
- It also stops at an error that nothing catches, before the program ends.
  `errors all` stops at every error, `errors none` at none

## Looking

- `vars` shows the variables of this proc, `globals` those at the left margin of the file
- A name or an expression shows its value: `basket`, `basket.items[0].price * 2`,
  `[x for x in xs if x > 3]`. `print` does the same with something that looks like a command
- `total := 5` changes a variable, `set basket.count := 5` also a field or an item. It has to be
  a number, `true`, `false`, `none`, or something that the program has already. With `--vm` it
  can be anything
- `show total` prints it at each stop from then on, `hide 1` ends that
- `where` shows the calls that led here, `up` and `down` go to another one of them
- `list` shows the lines around

Procs of the program can be called with `--vm` only: `basket.total()`. One that takes longer than ten
seconds is ended.

## Examples

    omg-debug hello.omg
    omg-debug -b total -c go -c vars shop.omg basket.txt
    omg-debug --vm -b "shop.omg:12 if basket.total() > 100" --go shop.omg
    omg-debug --pid 1234 ./server

See also: [omg](omg.md), whose `--profile` says where the time goes, and
[omg-lsp](omg-lsp.md) for an editor.
