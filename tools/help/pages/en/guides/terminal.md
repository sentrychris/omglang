# The terminal

A window in which you type commands, and the computer answers in letters.

Open "Terminal" in the launcher. The line that waits for you ends in `$`. Type
this and press `Enter`:

    ls

These are the names of your files. A command is a word, and what stands behind
it says more: `ls -l Pictures` lists the folder Pictures with sizes and dates.

## The first ten

- [ls](../commands/ls.md): what is in a folder
- [cd](../commands/sh.md): goes into a folder: `cd Pictures`, `cd ..` back out, `cd` home
- [pwd](../commands/pwd.md): where you are
- [cat](../commands/cat.md), [less](../commands/less.md): shows a text; in less `q` ends
- [cp](../commands/cp.md), [mv](../commands/mv.md), [rm](../commands/rm.md): copies, moves, deletes; there is no bin here
- [mkdir](../commands/mkdir.md): makes a folder
- [grep](../commands/grep.md): lines with a word in them
- [nano](../commands/nano.md): changes a text, right here; [vi](../commands/vi.md) is there, too
- [man](../commands/man.md): the page about a command: `man cp`

## Less typing

- `Tab` completes a name, and twice shows what is possible
- `Up` brings back the command from before, `Ctrl+R` looks for an older one
- `!!` stands for the last command: `admin !!` runs it again as administrator
- `*` stands for any letters: `ls *.jpg`
- Files can be dragged from the program Files into the terminal

A name with a blank in it needs quotes: `cat "my letter.txt"`.

## Stopping something

- `Ctrl+C` ends the program that runs
- `Ctrl+Z` halts it; `fg` goes on with it, `bg` too, but behind
- `Ctrl+D` on an empty line leaves

## Putting commands together

What one command writes can be read by the next one, with `|` between them. The
five largest files of a folder:

    du -a Pictures | sort -n -r | head -n 5

And `>` writes it into a file:

    ls -l > list.txt

What there was in `list.txt` is gone then; `>>` writes at its end.

## A command of your own

Write the lines into a file, say `hello`:

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

and make it a program:

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md) has the whole language in short.
