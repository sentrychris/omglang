# ed

An editor that works line by line, without a screen: for scripts, and for a
machine on which nothing else works.

    ed [OPTIONS] [FILE]

A command is an address and a letter. Addresses are numbers, `.` for the
line where you are, `$` for the last, `/EXPRESSION/` for the next that it
fits, or two with a comma between them; `,` alone means all lines.

- `a`, `i`: text after or before the line, until a line with only a dot
- `c`: other text in place of the lines
- `d`: removes lines
- `p`, `n`, `l`: shows lines; with their numbers; with all signs visible
- `s/OLD/NEW/`: replaces the first place in each line, with `g` behind it all
- `m`, `t`: moves lines behind another one, or copies them there
- `j`: makes one line of several
- `g/EXPRESSION/COMMAND`: does something with all lines that it fits; `v` with
  all others
- `u`: takes back the last change
- `w`, `q`: writes the file, and ends; `Q` ends without asking
- `h`: says what the last `?` was about; `H` says it always

These are the options:

- `-p TEXT`: shows this when it waits for a command
- `-s`: says nothing about sizes, for scripts
- `-E`: expressions as in `grep -E`
- `-r`: starts no programs, and stays in this folder
- `-l`: ends with 0 although a command did not work
- `-v`: says more
- `-q`: the same as `-s`

## Examples

    printf '%s\n' '/^port/s/80/8080/' w q | ed -s settings

See also [ex](ex.md), [vi](vi.md), [sed](sed.md), [nano](nano.md), and the program Text editor on the desktop.
