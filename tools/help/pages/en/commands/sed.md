# sed

Changes a text line by line, by a small program: most often it replaces
something.

    sed [OPTIONS] SCRIPT [FILE]...

- `s/OLD/NEW/`: replaces the first place in each line; `g` behind it all, `I` is
  for capital and small letters alike, `&` in NEW is what was found and `\1` what
  was in the first `\(` `\)`
- `d`: leaves the line out
- `p`: writes it, once more without `-n`
- `a TEXT`, `i TEXT`, `c TEXT`: a line after it, before it, in its place
- `y/abc/xyz/`: other letters for these
- `q`: ends here
- `r FILE`, `w FILE`: puts a file in, writes lines into one

Before a command can stand for which lines it is: `5`, `2,7`, `$` for the last,
`/EXPRESSION/`, or two of them with a comma. `!` behind that means all others.

- `-i`: changes the files themselves; `-i.old` keeps each as it was, with this
  ending
- `-n`: writes only what `p` says
- `-E`: `+`, `?`, `|`, `{ }` and `( )` need no `\` before them
- `-e SCRIPT`: one of several scripts
- `-f FILE`: a script that is in a file
- `-s`: each file has lines of its own numbers
- `-z`: lines end with a zero byte
- `-u`: writes each line at once
- `-l N`: where the command `l` breaks lines
- `--follow-symlinks`: with `-i`, changes what a link leads to
- `--sandbox`: writes no other files
- `--posix`: only what POSIX has
- `-r`: the same as `-E`
- `-b`: without effect, as nothing is changed at the ends of lines

## Examples

    sed 's/colour/color/g' text > text-new
    sed -i.old '/^#/d' settings
    sed -n '10,20p' text

See also [awk](awk.md), [grep](grep.md), [tr](tr.md).
