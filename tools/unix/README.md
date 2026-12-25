# The commands of OMG OS

What a person or a script expects to find on a Unix-like system, written
in OMG. They run on Linux too:

```sh
bin/omg --build tools/unix/ls.omg ls && ./ls -l
bin/omg tools/unix/grep.omg -rn 'alloc' tools/unix
```

[`build_system.omg`](../os/build_system.omg) puts all of them on the disk of
OMG OS, in `/bin`. They take the options of POSIX and the ones of GNU that
people use every day. Every command says its usage with `--help`. What is
not listed here is not there: an option that a command does not know is a
mistake, never ignored.

| Command | Options | Notes |
| ------- | ------- | ----- |
| `basename`, `dirname` | `-a -s ENDING -z` | |
| `cat` | `-n -b -s -E -T -v -A` | |
| `clear` | | |
| `cp` | `-r -a -p -P -f -i -n -L -T -v -t DIR` | `-p` keeps permissions, the time and, for root, the owner. It never writes through a link that came with the same copy, or into its own beginning |
| `dmesg` | `-t -r -w` | The kernel's messages, from `/dev/kmsg` |
| `echo`, `true`, `false` | `-n` | The shell has its own; these are for programs that start others |
| `free` | `-b -k -m -g -h` | |
| `grep` | `-E -F -i -n -v -w -x -c -l -L -o -q -s -r -h -H -b -a -m -A -B -C -e -f`, `--include`, `--exclude`, `--exclude-dir` | See [expressions](#expressions) |
| `hostname` | `-s` | Only says it |
| `id`, `whoami` | `-u -g -G -n` | `id NAME` says it about somebody else |
| `kill` | `-TERM -KILL -0 -s -l` | Other signals cannot be sent yet |
| `ln` | `-s -f -n -T -v -t DIR` | Only with `-s`: OMG cannot give a file a second name of the other kind yet |
| `ls` | `-1 -a -A -C -d -F -g -h -l -L -n -o -p -r -R -s -S -t -U`, `--color` | Columns and colours on a terminal |
| `mkdir` | `-p -v -m MODE` | |
| `mv` | `-f -i -n -T -v -t DIR` | To another disk it copies under a passing name, renames, then removes: nothing is lost when that ends in the middle |
| `passwd` | | Your own password, through the [login service](../login/) |
| `admin` | `[PROGRAM [ARGUMENT...]]` | One program as root, or a shell, after your password. Through the login service as well |
| `poweroff`, `reboot` | | They ask [`/bin/init`](../init/) |
| `ps` | `-e -f -l -o COLUMNS -p NUMBERS`, `aux` | Without options: what runs on this terminal |
| `readlink`, `realpath` | `-e -f -m -n -z`; `-e -m -s -z` | |
| `rm` | `-r -f -i -d -v` | Refuses `/`, and the directory you are in or one above it, also through links |
| `rmdir` | `-p -v`, `--ignore-fail-on-non-empty` | |
| `seq` | `-w -s TEXT` | |
| `sleep` | | `0.5`, `2m`, `1h`, several add up |
| `touch` | `-c -d DATE -t STAMP -r FILE` | Dates as in [`lib/when.omg`](lib/when.omg): `2001-02-03 04:05:06`, with a zone or without, `@SECONDS`, `yesterday` |
| `uname` | `-a -m -n -r -s -v` | |
| `uptime` | `-p -s` | |
| `which` | `-a` | |
| `yes` | | |
| `head`, `hex`, `sort`, `tail`, `uniq`, `wc` | | Still the small ones, made to be read |

Exit codes are the usual ones: 0, 1 when something went wrong with a file,
and for `grep` 1 when nothing was found and 2 when something went wrong.

## Expressions

[`lib/pattern.omg`](lib/pattern.omg) reads the regular expressions of
POSIX, basic and extended, with classes (`[[:alpha:]]`), intervals and
back-references, and `\+ \? \| \< \> \b \w \s` as GNU has them. It finds the
leftmost match, and there the longest. Without back-references the time
grows with the length of the text only: there is no expression that takes
for ever.

Text is UTF-8: `.` is a character, not a byte, and `-i` knows Latin, Greek
and Cyrillic letters. Where a word begins and ends (`\b`, `-w`) is decided
by the first byte of a character, which is right for letters but for a few
signs (`×`, `÷`) not.

## Writing another one

Use [`lib/cmd.omg`](lib/cmd.omg). It reads options, opens files, writes in
large pieces, and turns errors into messages and exit codes, so that a
command is about what it does:

```omg
;;;omg
import "lib/cmd.omg" as cmd

cmd.st.usage := "[-n] [FILE...]"

proc main() {
    alloc o := cmd.options("n", {"number": "n"})
    for file in length(o.rest) > 0 ? o.rest : ["-"] {
        cmd.each_line(file, proc(line) { cmd.line_of(line) })
    }
}

cmd.run("mine", main)
```

Lines are byte lists, not strings: files may contain anything, and bytes
are faster.

## Known gaps

`rm -r`, `cp -r` and `mv` go by names from the root. When root runs them in
a directory where somebody else may write, that person can put a link in
the way at the right moment and have something else removed or written.
GNU's commands hold on to directories instead, for which OMG has no calls
yet (L34 in the [backlog](../../BACKLOG.md)).

## Tests

`tests/run.sh unix` runs the scripts in `tests/unix/` and compares what they
print with what the GNU commands printed for the same scripts.
