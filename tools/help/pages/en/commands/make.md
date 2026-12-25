# make

Makes files out of others, but only those that are older than what they are
made of. What is made of what, and how, stands in a makefile.

    make [OPTIONS] [NAME=VALUE]... [TARGET]...

It reads `GNUmakefile`, `makefile` or `Makefile` in the folder where you
are, and makes the first target in it, or those that you name. A makefile
is a list of rules:

    hello: hello.c hello.h
    	cc -o hello hello.c

The file `hello` is made of the two behind the colon, with the commands
below, each of which begins with a tab. When `hello` is newer than both,
nothing is done.

- `-f FILE`, `--file=FILE`, `--makefile=FILE`: reads this makefile
- `-C DIR`, `--directory=DIR`: goes to this folder first
- `-j [COUNT]`, `--jobs=COUNT`: does so many things at the same time, without
  a number as many as it can
- `-l [LOAD]`, `--load-average=LOAD`, `--max-load=LOAD`: starts nothing more
  beside the first while the computer is busier than this
- `-n`, `--just-print`, `--dry-run`, `--recon`: only shows the commands
- `-q`, `--question`: does nothing, and ends with 0 when all is up to date
- `-t`, `--touch`: gives the files a new time instead of making them
- `-B`, `--always-make`: makes everything, however old
- `-k`, `--keep-going`: goes on with what does not need the target that failed
- `-S`, `--no-keep-going`, `--stop`: takes back `-k`
- `-i`, `--ignore-errors`: goes on although commands fail
- `-s`, `--silent`, `--quiet`: does not show the commands
- `--no-silent`: takes back `-s`
- `-w`, `--print-directory`: says which folder it goes to and leaves
- `--no-print-directory`: does not say so
- `-O [KIND]`, `--output-sync=KIND`: keeps together what each job writes: by
  `target`, by `line`, by `recurse` for all of a make below, or `none`
- `-o FILE`, `--old-file=FILE`, `--assume-old=FILE`: takes this file for old
- `-W FILE`, `--what-if=FILE`, `--new-file=FILE`, `--assume-new=FILE`: takes
  this file for new
- `-I DIR`, `--include-dir=DIR`: looks here for makefiles that are included
- `-e`, `--environment-overrides`: variables from outside win over the makefile
- `-E TEXT`, `--eval=TEXT`: reads this as if it stood before the makefile
- `-L`, `--check-symlink-times`: a link is as new as itself, when it is newer
  than its file
- `-r`, `--no-builtin-rules`: does without the rules that make knows itself
- `-R`, `--no-builtin-variables`: without its variables too
- `-p`, `--print-data-base`: shows all rules and variables
- `--trace`, `-d`, `--debug=KIND`: says why each thing is made
- `--warn-undefined-variables`: warns of variables that have no value
- `-v`, `--version`: says which make it is like
- `-b`, `-m`: taken for the sake of old scripts, and without effect

It ends with 0 when all went well, with 1 when `-q` finds something to do,
and with 2 when something failed.

## Examples

Make everything, with four jobs at a time, and then install it below your
home:

    make -j4
    make install PREFIX=$HOME/.local

See what would be done after a change, without doing it:

    make -n -W hello.h

Makefiles are written as for GNU make 4.3, with patterns, functions and
conditions. What is different stands in the guide of the commands,
`tools/unix/README.md`.

See also [sh](sh.md), [omg](omg.md), [touch](touch.md), and the guide
[Programming](../guides/programming.md).
