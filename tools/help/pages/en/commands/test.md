# test

Looks whether something is true, for `if` and `while` in scripts. `[ ... ]` is
the same.

    test EXPRESSION
    [ EXPRESSION ]

- `-e FILE`: it is there; `-f` a file, `-d` a folder, `-L` a link, `-s` with
  something in it
- `-r FILE`, `-w FILE`, `-x FILE`: you may read, write, run it
- `A -nt B`, `A -ot B`: is newer, older; `A -ef B` is the same file
- `-z TEXT`: it is empty; `-n TEXT` it is not
- `A = B`, `A != B`: the same text, or not
- `A -eq B`, `-ne`, `-lt`, `-le`, `-gt`, `-ge`: the same number, not the same, less,
  at most, more, at least
- `-t 1`: standard output is a terminal
- `! EXPRESSION`: the opposite

## Examples

    if [ -d "$HOME/Music" ]; then ls "$HOME/Music"; fi
    [ $# -eq 0 ] && echo 'say a name'

See also [sh](sh.md).
