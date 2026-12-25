# sh

The shell: what you type commands into, and what runs scripts.

    sh [SCRIPT [WORD]...]
    sh -c 'COMMANDS'

## At the terminal

- `Tab`: completes commands and names of files; twice lists what is possible
- `Up`, `Down`: the commands from before; `Ctrl+R` looks for one
- `!!`: the last command again, as in `admin !!`; `!$` its last word, `!ls` the
  last one that began with `ls`, and `^old^new` the last one with another word
- `fc`: opens the last command in an editor and runs what you save; `fc -l` lists
  the last 16
- `Ctrl+C`: ends the program that runs
- `Ctrl+Z`: halts it. `fg` lets it go on, `bg` too, but behind, and `jobs` lists
  all of them
- `Ctrl+D`: on an empty line, leaves
- `Ctrl+W`, `Ctrl+U`, `Ctrl+K`: cuts a word, up to the beginning, up to the end;
  `Ctrl+Y` puts it back
- `Ctrl+L`: empties the screen

## Commands together

- `A | B`: B reads what A writes
- `A && B`: B only when A went well; `A || B` when it did not
- `A ; B`: one after the other
- `A &`: goes on behind, and you can type at once
- `A > FILE`: writes into a file; `>>` at its end; `2>` what it complains of,
  `2>&1` to the same place
- `A < FILE`: reads from a file

## Words

- `*`, `?`, `[a-z]`: names of files that fit
- `~`: your home folder
- `$NAME`, `${NAME:-other}`: a variable, or something else when it is not set
- `$(COMMAND)`: what a command writes
- `$((6 * 7))`: a sum
- `'...'`: exactly this; `"..."` the same, but with variables

## Scripts

The first line is `#!/bin/sh`, and `chmod +x` makes it a command. The words
behind its name are `$1`, `$2` and so on, `$@` all of them, and `$?` how the
last command ended.

    if [ -e notes.txt ]; then echo there; else echo missing; fi
    for file in *.txt; do wc -l "$file"; done
    while read -r line; do echo "$line"; done < notes.txt
    greet() { echo "Hello, $1"; }

It knows the language of POSIX, not what bash adds. These are built in: `.`
`:` `[` `alias` `bg` `break` `cd` `command` `continue` `echo` `eval` `exec` `exit`
`export` `false` `fc` `fg` `getopts` `hash` `history` `jobs` `kill` `local` `printf`
`pwd` `read` `readonly` `return` `set` `shift` `test`
`times` `trap` `true` `type` `ulimit` `umask` `unalias` `unset` `wait`.

`exec PROGRAM` puts a program in the place of the shell, and `exec > FILE` sends all
that follows into a file. `ulimit -a` lists how much a program may have, such as
open files (`-n`) or seconds of the processor (`-t`), and `ulimit -n 100` changes
it for the shell and what it starts.

`set -e` ends a script when something goes wrong, `set -x` shows every command,
and `trap 'COMMANDS' EXIT` does something at the end. `~/.shellrc` is read at
the start: a good place for `alias`.

The guide [The terminal](../guides/terminal.md) begins at the beginning. See also
[test](test.md).
