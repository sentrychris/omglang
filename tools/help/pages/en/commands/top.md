# top

Shows what keeps the computer busy, again and again.

    top [OPTIONS]

- `q`: ends
- `P`, `M`, `T`, `N`: in the order of processor, memory, time or number; `R` turns
  it around
- `k`: ends a program, by its number
- `u`: only the programs of one user
- `c`: whole commands, or only names
- `h`: lists the keys

These are the options:

- `-d SECONDS`: how often it looks, 3 without it
- `-n TIMES`: ends after so many
- `-b`: writes lists, for a file or a pipe
- `-o ORDER`: `cpu`, `mem`, `time`, `pid` or `name`
- `-u USER`: only programs of this user
- `-p NUMBERS`: only these
- `-c`: whole commands
- `-i`: without those that do nothing
- `-s`: without effect

See also [ps](ps.md), and the program System monitor on the desktop.
