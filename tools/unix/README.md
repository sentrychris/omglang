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
| `admin` | `[PROGRAM [ARGUMENT...]]` | One program as root, or a shell, after your password. Through the login service as well |
| `at`, `atq`, `atrm`, `batch` | `-f FILE -t TIME -q QUEUE -v -c -l -r -d TIME...` | Once, at a time. Through a service: [`tools/cron`](../cron/README.md) |
| `awk` | `-F SIGN -v NAME=VALUE -f FILE -e PROGRAM`, `--sandbox` | The language of POSIX and most of what GNU's adds. See [awk](#awk) |
| `base32`, `base64` | `-d -i -w COLUMNS` | |
| `basename`, `dirname` | `-a -s ENDING -z` | |
| `bc` | `-l -q -s -w -e TEXT` | A calculator with as many digits as you want (`scale=50`), and a small language with variables, lists, loops and functions. `-l` has sine, cosine, arc tangent, logarithm, e to a power and the functions of Bessel |
| `bunzip2`, `bzcat` | `-c -f -k -q -t -v` | Only unpack. See [archives](#archives) |
| `cal` | `-3 -m -y`, `[[MONTH] YEAR]` | `-m`: weeks begin on Monday. Counts as we do now, also before 1582 |
| `cat` | `-n -b -s -E -T -v -A` | |
| `chgrp`, `chown` | `-R -h -H -L -P -v -c -f --from=OWNER --reference=FILE` | `USER`, `USER:GROUP`, `USER:`, `:GROUP`, names or numbers |
| `chmod` | `-R -v -c -f --reference=FILE` | `644`, `u+x,go-w`, `a=rX`, `g=u` |
| `cksum` | `-a NAME -c -w -z`, `--untagged`, `--ignore-missing`, `--quiet`, `--status`, `--strict` | Without `-a` the short one of POSIX; with it `bsd sysv md5 sha1 sha224 sha256 sha384 sha512` |
| `clear` | | |
| `cmp` | `-b -l -s -n BYTES -i SKIP[:SKIP2]` | |
| `column` | `-c WIDTH -x -L`; `-t -s SIGNS -o TEXT -l COLUMNS -N NAMES -d -R COLUMNS -H COLUMNS -O COLUMNS`; `-J -n NAME` | A list in columns; with `-t` a table; with `-J` the table as JSON |
| `comm` | `-1 -2 -3 -z`, `--total`, `--check-order`, `--nocheck-order`, `--output-delimiter=TEXT` | |
| `cp` | `-r -a -p -P -f -i -n -L -T -d -l -u -v -t DIR` | `-p` keeps permissions, the times and, for root, the owner. With `-a` and `-d` files that are one with several names stay one. It never writes through a link that came with the same copy, or into its own beginning |
| `crontab` | `-e -l -r -i -u USER -T FILE -n FILE`, `--next`, `FILE`, `-` | Again and again, at set times. Through a service: [`tools/cron`](../cron/README.md) |
| `csplit` | `-k -s -z -f BEGINNING -n DIGITS -b FORMAT`, `--suppress-matched` | Cuts at `NUMBER`, `/RE/+N` or `%RE%`, and `{N}` or `{*}` times more. See [expressions](#expressions) |
| `curl` | `-o FILE -O -J -R -C OFFSET`, `--output-dir`, `--create-dirs`; `-X METHOD -H HEADER -A -e -r -u -b -c -I -G`, `-d` and its like, `--json`, `-F -T`; `-L -f -i -D FILE -s -S -v -w FORMAT -m SECONDS -x PROXY -U`, `--retry`, `--compressed`, `--cacert FILE`, `--resolve`, `--unix-socket`, `--limit-rate` and others, see `--help` | HTTP and HTTPS. See [the network](#the-network) |
| `cut` | `-b -c -f LIST -d SIGN -s -z`, `--complement`, `--output-delimiter` | `-c` counts characters; GNU's counts bytes |
| `date` | `-d DATE -f FILE -r FILE -s DATE -u -R -I[HOW]`, `--rfc-3339`, `+FORMAT`, `MMDDhhmm[[CC]YY][.ss]` | `-s` and the bare digits set the clock, for root. Dates are explained [below](#dates) |
| `dd` | `if= of= bs= ibs= obs= cbs= count= skip= seek= conv= iflag= oflag= status=` | `conv=` has `lcase ucase swab sync noerror notrunc nocreat excl sparse block unblock ascii ebcdic ibm fsync fdatasync` |
| `df` | `-a -h -H -k -B UNIT -i -l -P -T -t TYPE -x TYPE`, `--total`, `--output=FIELDS` | |
| `diff` | `-u -c -U N -C N -e -n -y -q -s -r -N -i -w -b -B -E -Z -I RE -p -F RE -L LABEL -x PATTERN -X FILE -S FILE -W WIDTH -a -d -t -T -P`, `--strip-trailing-cr`, `--left-column`, `--suppress-common-lines` | |
| `dmesg` | `-t -r -w` | The kernel's messages, from `/dev/kmsg` |
| `du` | `-a -b -c -h -k -m -s -B UNIT -d LEVELS -D -L -l -S -t SIZE -x -X FILE -0`, `--si`, `--inodes`, `--time`, `--time-style`, `--exclude`, `--files0-from` | |
| `echo`, `true`, `false` | `-n` | The shell has its own; these are for programs that start others |
| `ed` | `-E -l -p TEXT -r -s -v` | The editor of lines: all commands of POSIX and those that GNU adds. `-r` runs no programs and stays in the directory |
| `env` | `-i -u NAME -C DIR -S TEXT -0 -v` | The command takes its place, in the same process. The same for `nice` and `nohup` |
| `ex`, `vi`, `view` | `-R -r FILE -c COMMAND -u FILE -n -s -w LINES`, `+COMMAND` | The editor for the terminal, with what people know from vim: [`tools/vi`](../vi/README.md) |
| `git` | `git help -a` lists 119 commands | Keeps versions of files, and shares them: [`tools/git`](../git/README.md) |
| `expand`, `unexpand` | `-i -t STOPS`; `-a -t STOPS`, `--first-only` | `-t 4`, `-t 2,8,20`, `-t 4,/8`, `-t 4,+8` |
| `expr` | | Whole numbers of any size. `:`, `match`, `substr`, `index`, `length` |
| `file` | `-b -i -L -h -F TEXT -f LIST -n -0`, `--mime-type`, `--mime-encoding` | What is in a file, whatever it is called. Pictures, sound, films, archives, programs, disks, fonts, documents, and texts with their language |
| `find` | `-H -L -P`; `-name -path -regex -lname` and the same with `i`; `-type -xtype -size -empty -perm -links -inum -samefile -user -group -uid -gid -nouser -nogroup -readable -writable -executable -mtime -mmin -newer` and the same with `a` and `c`; `-newerXY -daystart -fstype -maxdepth -mindepth -depth -xdev -prune -quit`; `-print -print0 -printf -ls -exec -execdir -ok -delete` and the ones that write to a file; `! -a -o , ( )` | Lists each folder in the order of the alphabet |
| `firewall` | `allow`, `refuse` or `ignore` with a rule, `remove NUMBER...`, `check [FILE]`, `--root DIR` | Who may call this machine: without arguments the rules, how often each counted, and who was turned away. A new rule comes in front of the others. Only for OMG OS, see [there](../os/README.md) |
| `fmt` | `-WIDTH -c -s -t -u -w WIDTH -g WIDTH -p BEGINNING` | Fills paragraphs |
| `fold` | `-b -s -w WIDTH` | Counts characters; GNU's counts bytes |
| `free` | `-b -k -m -g -h` | |
| `getconf` | `NAME [PATH]`, `-a` | |
| `grep` | `-E -F -i -n -v -w -x -c -l -L -o -q -s -r -h -H -b -a -m -A -B -C -e -f`, `--include`, `--exclude`, `--exclude-dir` | See [expressions](#expressions) |
| `groups`, `logname`, `tty`, `nproc` | `-s` for `tty`; `--all`, `--ignore=N` for `nproc` | |
| `gzip`, `gunzip`, `zcat` | `-c -d -f -k -l -n -N -q -r -S ENDING -t -v -1`...`-9` | Only gzip; the others have commands of their own |
| `head` | `-n LINES -c BYTES -q -v -z`, `-5` | `-n -5`: all but the last five |
| `hex` | | A small one, made to be read: bytes and letters side by side |
| `host` | `-t KIND -a -r -T -p PORT -R TIMES -W SECONDS -4 -6 NAME [SERVER]` | Asks name servers. See [the network](#the-network) |
| `hostname` | `-s` | Only says it |
| `id`, `whoami` | `-u -g -G -n` | `id NAME` says it about somebody else |
| `iconv` | `-f SET -t SET -c -l -s -o FILE`, `//TRANSLIT`, `//IGNORE` | About 60 character sets, among them those of Windows, DOS and the Macintosh, Shift_JIS, EUC-JP, ISO-2022-JP, EUC-KR, Big5 and GB 18030 |
| `install` | `-c -d -D -m MODE -o OWNER -g GROUP -p -T -v -t DIR` | A file that is there is replaced, not written into, so a program that is running goes on as it was |
| `ip` | `-4 -6 -br -o -s`; `address`, `link`, `route`, `neighbour`, `maddress`, `route get ADDRESS` | Only shows. Changes are for `net` |
| `join` | `-a FILE -v FILE -e TEXT -i -j FIELD -1 FIELD -2 FIELD -o FORMAT -t SIGN -z`, `--header`, `--check-order`, `--nocheck-order` | |
| `kill` | `-SIGNAL -s SIGNAL -l` | By name or number. `kill -- -5` is for the group 5; `-1`, which means every program, is refused |
| `killall` | `-SIGNAL -I -q -v -w -u USER` | By the exact name |
| `less`, `more` | `-N -S -i -I -F -X -R`, `+LINE`, `+/TEXT` | See [on a terminal](#on-a-terminal) |
| `link` | | `ln` without options |
| `ln` | `-s -f -i -n -r -L -P -T -v -t DIR` | |
| `ls` | `-1 -a -A -c -C -d -f -F -g -h -H -i -k -l -L -m -n -N -o -p -q -r -R -s -S -t -u -U -v -w COLUMNS -x -X`, `--color`, `--sort`, `--time`, `--time-style`, `--full-time`, `--group-directories-first` | Columns and colours on a terminal, where a sign that the terminal would obey is a `?` |
| `make` | `-f FILE -C DIR -j COUNT -l LOAD -n -q -t -B -k -S -i -s -w -O KIND -o FILE -W FILE -I DIR -e -E TEXT -L -r -R -p -d -v`, `--trace`, `--no-print-directory`, `--no-silent`, `--warn-undefined-variables` | Makefiles as for GNU make 4.3. See [make](#make) |
| `man` | `-k -f -w -P PROGRAM` | Shows the pages of [the help](../help/README.md). Pages in the format of roff, which other systems have, it cannot read |
| `md5sum`, `sha1sum`, `sha224sum`, `sha256sum`, `sha384sum`, `sha512sum` | `-b -t -c -w -z`, `--tag`, `--ignore-missing`, `--quiet`, `--status`, `--strict` | |
| `mkdir` | `-p -v -m MODE` | |
| `mkfifo` | `-m MODE` | |
| `mktemp` | `-d -q -u -p DIR -t`, `--suffix=TEXT` | |
| `mv` | `-f -i -n -T -v -t DIR` | To another disk it copies under a passing name, renames, then removes: nothing is lost when that ends in the middle |
| `nc` | `-u -v -z -C -d -n -N -w SECONDS -q SECONDS -p PORT -4 -6`; `-l -k`; `-U` | TCP, UDP with `-u`, or a socket that is a file. See [the network](#the-network) |
| `net` | `show`, `dhcp`, `ADDRESS/BITS [ROUTER [NAME-SERVER]]`, `dns ADDRESS`, `ipv6 on` or `off`, `--root DIR` | How the network is, in words, and the settings in `/etc/network`. Only for OMG OS, see [there](../os/README.md) |
| `nl` | `-b -h -f STYLE -d SIGNS -i STEP -l LINES -n FORM -p -s TEXT -v FIRST -w WIDTH` | |
| `nice` | `-n N`, `-5` | |
| `nohup` | | What the program writes to a terminal goes to `nohup.out`, which only you can read |
| `od` | `-A BASE -j SKIP -N COUNT -t TYPE -v -w WIDTH -S LENGTH`, `--endian`, `-a -b -c -d -f -h -i -l -o -s -x` | |
| `passwd` | | Your own password, through the [login service](../login/) |
| `paste` | `-s -z -d SIGNS` | |
| `patch` | `-p COUNT -R -N -d DIR -i PATCH -b -z ENDING -E -f -t -l -s -F LINES -o FILE -r FILE`, `--dry-run`, `--no-backup-if-mismatch`, `--binary` | Reads what `diff`, `diff -u`, `diff -c` and `git diff` write, but not the scripts of `diff -e` |
| `pathchk` | `-p -P`, `--portability` | |
| `pdfinfo` | `-f PAGE -l PAGE -box -meta -custom -isodates -rawdates -dests -url -enc UTF-8 -opw PASSWORD -upw PASSWORD` | As Poppler's. What each document says of itself, its paper and its lock |
| `pdfseparate` | `-f PAGE -l PAGE -opw PASSWORD -upw PASSWORD` | As Poppler's, with the passwords besides. A document of each page |
| `pdftoppm` | `-f PAGE -l PAGE -o -e -singlefile -r NUMBER -scale-to NUMBER -scale-to-x NUMBER -scale-to-y NUMBER -x -y -W -H NUMBER -sz NUMBER -cropbox -mono -gray -png -sep SIGN -forcenum -opw PASSWORD -upw PASSWORD -q` | As Poppler's. Pages as pictures: PPM, PGM, PBM or PNG |
| `pdftotext` | `-f PAGE -l PAGE -r NUMBER -x -y -W -H NUMBER -layout -raw -nopgbrk -eol KIND -enc UTF-8 -cropbox -opw PASSWORD -upw PASSWORD -q` | As Poppler's. The text in the order in which it is read, or with `-layout` as it lies on the page. See [documents](#documents) |
| `pdfunite` | `-opw PASSWORD -upw PASSWORD` | As Poppler's, with the passwords besides. One document of several. See [documents](#documents) |
| `pgrep`, `pkill` | `-c -f -i -l -n -o -v -x -a -d TEXT -u USERS -P PARENTS -g GROUPS`; the signal for `pkill` | |
| `ping` | `-c COUNT -i SECONDS -s BYTES -t HOPS -w SECONDS -W SECONDS -I ADDRESS -M do -p PATTERN -a -D -n -O -q -4 -6` | See [the network](#the-network) |
| `poweroff`, `reboot` | | They ask [`/bin/init`](../init/) |
| `pr` | `+FIRST:LAST -COLUMNS -a -c -d -e -f -F -h TEXT -i -J -l LINES -m -n -N NUMBER -o MARGIN -r -s -S -t -T -v -w WIDTH -W WIDTH -D FORMAT` | Pages for a printer, or texts beside each other |
| `printenv`, `pwd` | `-0`; `-L -P` | |
| `printf`, `test` | | The same as in the shell; these are for programs that start others |
| `ps` | `-e -f -l -o COLUMNS -p NUMBERS`, `aux` | Without options: what runs on this terminal |
| `readlink`, `realpath` | `-e -f -m -n -z`; `-e -m -s -z` | |
| `renice` | `-n -p -g -u`, `--relative` | |
| `rev`, `tac` | `-b -s TEXT` for `tac` | `rev` keeps the bytes of a letter together |
| `rm` | `-r -f -i -d -v` | Refuses `/`, and the directory you are in or one above it, also through links |
| `rmdir` | `-p -v`, `--ignore-fail-on-non-empty` | |
| `sed` | `-n -E -s -u -z -i[ENDING] -e SCRIPT -f FILE -l N`, `--posix`, `--follow-symlinks`, `--sandbox` | All commands of POSIX and GNU's but `e`, which runs programs, and `v` |
| `seq` | `-w -s TEXT -f FORMAT` | Counts exactly: `seq 0 0.1 1` has no rounding. `inf` as the last number never ends |
| `shuf` | `-e -i FIRST-LAST -n COUNT -o FILE -r -z` | With random numbers of the system |
| `sleep` | | `0.5`, `2m`, `1h`, several add up |
| `sort` | `-b -d -f -g -h -i -M -n -r -R -V -c -C -m -s -u -z -k FROM[,TO] -t SIGN -o FILE`, `--files0-from` | By bytes, as GNU's does with `LC_ALL=C` |
| `split` | `-l LINES -b SIZE -C SIZE -n PIECES -a LENGTH -d -x -e -t SIGN`, `--additional-suffix`, `--filter=COMMAND`, `--verbose` | |
| `ss` | `-t -u -w -x -a -l -n -4 -6 -e -o -p -H -s`, `state NAME`, `exclude NAME`, filters such as `sport = :22 and not dst 10.0.0.0/8` | What sockets there are. How many may wait at a listening one is not known, and shown as 0 |
| `stat` | `-L -f -t -c FORMAT`, `--printf=FORMAT` | When a file was made is not known |
| `stty` | `-a -g -F TERMINAL`, all settings that Linux has | The size of a terminal it can say and, so far, not change. The line discipline is always 0 |
| `strings` | `-a -f -n LENGTH -t BASE` | |
| `sync` | `-d -f` | |
| `tail` | `-n LINES -c BYTES -f -F -q -v -z -s SECONDS`, `--pid`, `--retry`, `-5`, `+5` | `-f` looks every second, or as `-s` says |
| `tar` | `-c -x -t -f FILE -z -j -J -a -v -C DIR -k -m -p -O -h -T FILE -X FILE`, `--exclude`, `--strip-components`, `--owner`, `--group`, `--numeric-owner`, `--mtime`, `--sort=name` and more, see `--help` | See [archives](#archives) |
| `tee` | `-a -i` | |
| `time` | `-p -a -o FILE` | The shell has none of its own, so this one also measures no pipelines |
| `timeout` | `-s SIGNAL -k TIME -p -f -v` | Ends all that the command has started, and passes on the signals that it gets |
| `top` | `-b -n TIMES -d SECONDS -o ORDER -u USER -p NUMBERS -c -i` | See [on a terminal](#on-a-terminal). `-b` writes lists |
| `touch` | `-a -c -h -m -d DATE -t STAMP -r FILE`, `--time` | Dates are explained [below](#dates) |
| `tput` | `-T TERMINAL -S` | `bold`, `setaf 1`, `cols`, `cup 3 7` and so on, for terminals that do what xterm does, and for `dumb` |
| `tr` | `-c -d -s -t` | By bytes, as GNU's: `é` is two |
| `traceroute` | `-I -F -n -f FIRST -m MOST -q QUESTIONS -N AT-ONCE -p PORT -s ADDRESS -w MOST,HERE,NEAR -4 -6 HOST [BYTES]` | |
| `tree` | `-a -d -f -F -h -s -L DEPTH`, `--noreport` | |
| `truncate` | `-c -o -r FILE -s SIZE` | |
| `tsort` | | |
| `uname` | `-a -m -n -r -s -v` | |
| `uniq` | `-c -d -D -u -i -z -f FIELDS -s SIGNS -w SIGNS`, `--group`, `--all-repeated` | |
| `unlink` | | |
| `unxz`, `xzcat` | `-c -f -k -q -t -v` | Only unpack |
| `unzip` | `-l -t -p -o -j -n -q -C -D -L -d DIR -x PATTERN` | See [archives](#archives) |
| `unzstd`, `zstdcat` | `-c -f -k -q -t -v -o FILE`, `--rm` | Only unpack. As with `zstd` the packed file stays, unless `--rm` is given |
| `uptime` | `-p -s` | |
| `uuencode`, `uudecode` | `-m`; `-c -o FILE` | |
| `watch` | `-n SECONDS -t -e -g -x` | Shows only what a command writes, without colours |
| `wc` | `-c -m -l -w -L`, `--total`, `--files0-from` | |
| `wget` | `-O FILE -P DIR -c -nc -N -i FILE -t N -T SECONDS -w SECONDS -U -S -q -nv -o FILE`, `--spider`, `--header`, `--post-data` and its like, `--method`, `--user`, `--password`, `--content-disposition`, `--max-redirect`, `--limit-rate`, `--load-cookies`, `--save-cookies`, `--ca-certificate` and others, see `--help` | HTTP and HTTPS. See [the network](#the-network) |
| `which` | `-a` | |
| `who` | `-b -H -m -q -s -u`, `am i` | |
| `xargs` | `-0 -a FILE -d SIGN -E END -I NAME -L LINES -n COUNT -o -P COUNT -p -r -s SIZE -t -x` | |
| `yes` | | |
| `zip` | `-r -j -D -y -q -0`...`-9 -d -x PATTERN` | See [archives](#archives) |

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

## Dates

`date -d`, `touch -d` and `find -newermt` understand what GNU's date does, in
English and in any order: `2001-02-03 04:05`, `3 Feb 2001 4pm`, `2/3/2001`,
`next friday 10:00`, `2 weeks ago`, `tomorrow`, `last month`, `10:00 UTC`,
`2001-02-03T04:05:06+01:00`, `TZ="Asia/Tokyo" 9:00`, `@SECONDS`.
[`lib/when.omg`](lib/when.omg) has all of it, with one trap that is GNU's
too: a signed number right after a time is a clock, so write
`10:00 tomorrow` and not `10:00 +1 day`.

## awk

`awk` takes the programs of POSIX awk and, of what GNU's adds:

- expressions with `{2,3}`, `\<`, `\y`, `\s`, `\w`; `RS` as an expression and
  `RT`; `IGNORECASE`, `FPAT`, `FIELDWIDTHS`, `BEGINFILE`, `ENDFILE`,
  `nextfile`, `switch`, `**`, `@include`, functions called by name (`@f()`)
- `gensub`, `match` with an array, `split` with separators, `patsplit`,
  `asort`, `asorti`, `strtonum`, `strftime`, `mktime`, `systime`, `and`, `or`,
  `xor`, `compl`, `lshift`, `rshift`, `typeof`, `isarray`, `length` of an
  array, arrays in arrays, `delete` of a whole array, `fflush`, `close` with
  the end of a pipe
- `print | "command"`, `"command" | getline`, `print |& "command"`,
  `/dev/stdout`, `/dev/stderr`
- `PROCINFO["sorted_in"]`

Different from GNU's: `for (k in a)` goes through an array in the order in
which its elements were made, `rand()` has numbers of its own, and
`1 == 1 == 1` is allowed. Not there: namespaces, `@load`, `/inet`, typed
expressions (`@/x/`), `SYMTAB`, `FUNCTAB`, and the options for other
programs' dialects.

## make

`make` reads makefiles as GNU make 4.3 does: pattern rules and suffix rules,
rules with several targets (`&:`) and with two colons, `define`, `eval`,
`call`, `foreach`, `if` and the other functions, conditions, variables of one
target or pattern, `private`, `override`, `export`, `include`, `VPATH` and
`vpath`, `.SECONDEXPANSION`, `.ONESHELL`, `.DELETE_ON_ERROR`, `.POSIX` and the
other names with a dot. Makefiles that are out of date are made first and
read again. Jobs are shared with the makes that a makefile starts.

GNU make has 668 tests of its own for what this one has (4.3, as it is on
Debian). 662 do the same (2026-12-25). Three others are about `-O` while
makefiles are read, see below. The rest want a warning that is not needed
here, another order of names in a line, and another number at the end when
there is no room to write. `tests/unix/make_random.py` writes makefiles by chance and compares
the two.

Lua 5.4.9, bzip2 1.0.8, ncurses 6.6, busybox 1.38 and the smallest kernel of
Linux 7.3 (`tinyconfig`), built by both, came out the same to the byte, with
the same lines on the screen (2026-12-25). Most of that time is the
compiler's: Linux took 44 seconds with either. When there is nothing left to
do, it takes 3.1 seconds to find that out, and GNU's 1.2.

What is different:

- The makes that work together share their jobs through a socket. So `-j` also
  holds for a make that was started without `$(MAKE)` or `+`, and GNU's warning
  about that never comes. A GNU make that is started by this one, or the other
  way around, does not share: it says so, and does one thing after the other.
- Mistakes in a command name the line where the command stands. GNU's names
  the first line of the rule in some of these cases.
- An archive is a file like others: `lib(member.o)` is not taken apart.
- Of the rules that it knows by itself, those for Pascal, Modula-2, Ratfor,
  lint, web, RCS and SCCS are left out.
- `-d` says as much as `--trace`, not more.
- `-O` gathers what recipes say. What a makefile itself says while it is read,
  with `$(info ...)` or in `$(shell ...)`, comes at once.
- With `-n` or `-q`, a target whose commands are empty does not count as
  made. It would not be changed either when they are run. So for a kernel of
  Linux that is finished `-n` does not name 69 archives that GNU's does, and
  that neither of the two would make.
- When it cannot write what it has to say, it ends with 2. GNU's ends with 1.
- No `load`, and no `$(guile ...)`.

## Archives

`tar` reads the formats of POSIX (ustar and pax), GNU and Unix V7, and
writes POSIX. What an archive is packed with is recognised: gzip, bzip2,
xz or Zstandard. Packing is only possible with gzip (`-z`), so far. `zip`
and `unzip` know files of any size, rights, links and exact times.
Whatever an archive says, nothing is put outside the directory that it is
unpacked in: names with `..` are refused, and nothing is written through a
link that came with the same archive. As root `tar` gives files their
owners back, everybody else gets them as their own.

What they do not do: devices and files with holes in GNU's or pax's way are
left out, and they say so. Several names of one file (hard links) stay that
in `tar`; where the disk cannot do it they become copies, as they do in
`zip`. No passwords, no archives in several parts, and
nothing packed with `compress`, `lzip`, 7-Zip or RAR.

The sources of Linux 6.12, a `.tar.xz` of 148 MB, come out as GNU's `tar`
unpacks them, all 86,618 files (2026-12-25). That took 24 seconds where
GNU's took 11, and `xzcat` 30 MB of memory. Unpacking bzip2 takes three
times as long as with its own program, and Zstandard eight times, which is
still 150 MB in a second.

## Documents

`pdftotext`, `pdfinfo`, `pdftoppm`, `pdfunite` and `pdfseparate` take the
options of Poppler's commands and share one program, which looks at the name
it was started with. [`tools/pdf`](../pdf/README.md) does the work.

They were compared with Poppler 24.02 on documents with which other
readers are tested. `pdfinfo` prints exactly the same for 1,521 of 1,602
of them. Text and pictures cannot be the same to the last blank and
pixel: where a column or a paragraph ends is a matter of opinion, and
Poppler, for example, puts an empty line between some paragraphs where
`pdftotext` here does not.

`pdfunite` and `pdfseparate` give the same pages with the same text. What
they keep besides is more: the table of contents, title, forms, layers, files
that are attached and what is said about paragraphs, each only as far as it
belongs to the pages. Of a tagged document with 1,096 pages (29 MB, 91,589
objects) `pdfseparate` makes a page in 0.47 seconds, where Poppler's takes
0.40, and its file has 0.16 MB instead of 4.8 (100 pages, 2026-12-29). Eight
documents of 137 pages are joined in 6.7 seconds.

Whatever is not in the table above is not there: `-bbox`, `-tsv` and
`-htmlmeta` of `pdftotext`, `-struct` and `-js` of `pdfinfo`, JPEG, TIFF and
CMYK pictures of `pdftoppm`, and the options with which Poppler's drawing is
tuned. Text is written as UTF-8 only.

## On a terminal

`less` reads only as much as it needs, so it opens a long file at once and
follows a pipe that is still written to. Space, `b`, `d`, `u`, the arrows,
Page Up and Down, Home and End move; `g` and `G` go to the line whose number
was typed before them; `/` and `?` search, `n` and `N` go to the next place;
`m` and `'` mark a place and return to it; `-N`, `-S` and `-i` can be typed
while it runs; `F` follows a file that grows; `h` lists the keys. It starts
no other programs. `more` is the same but that it ends when the text does.

`top` shows what keeps the computer busy. `P M T N` are its orders, `R` turns
them around, `k` ends a program, `u` shows one user's, `h` lists the rest.

## The network

`curl` and `wget` speak HTTP/1.1, with and without TLS, and nothing else: no FTP,
no HTTP/2. For what `tests/unix/curl.sh` and `wget.sh` ask, they save the same
files, send the same bytes and end with the same numbers as curl 8.5 and wget 1.21.
What they say on the way is worded differently.

- Certificates are always checked, against the authorities on Mozilla's list, those
  in `/etc/ca.pem` and the ones that `--cacert` or `--ca-certificate` names. There is
  no `-k` and no `--no-check-certificate`. A certificate that its authority has
  revoked is refused; the real ones do not look that up by themselves.
- A name, a password and cookies go to nobody else when an answer leads to another
  server.
- `http_proxy`, `https_proxy`, `all_proxy` and `no_proxy` in the environment count.
  Only proxies that are asked by HTTP are known, no SOCKS.
- `curl` has no settings file, `-K`, `-n` and `-Z`. `wget` does not follow the links
  of pages: `-r` and what goes with it are not there. A body in pieces that ends too
  early is an error for our `wget`, and none for the usual one.
- `-4` and `-6` need an address: names are looked up for both kinds, IPv4 first.

`ping` and `traceroute` write what those of Linux write (iputils, and the
traceroute of Dmitry Butskoy), except that they do not look up the names of
addresses: a name stands only where you have typed it. `ping` has no `-f` and `-l`,
and `traceroute` asks with UDP or, with `-I`, as `ping` does, but not with TCP. A
packet that is too large to leave this machine is shown at `here`. On Linux, `ping` and
`traceroute -I` work for those whose group is in
`/proc/sys/net/ipv4/ping_group_range`; they need no rights of root.

With `-u` nobody says that a port is open, because there are no connections:
`nc -u -z` ends with 0 when nobody has refused for a second.

`host` asks the servers in `/etc/resolv.conf`, or the one that you name, and
writes what they say as BIND's `host` does. It does not check signatures, has no `-v`
and `-l`, and writes kinds of records that are rare as bytes. Programs that look for a
machine also know `/etc/hosts`, and names that end in `.local`; `host` finds those only
if a server does.

`ip`, `ss` and `net` read `/proc/net`. Ports have names where `/etc/services`
is a list of them; on OMG OS a folder has that name, so ports are numbers there.
For trying them out, `PROC_ROOT` in the environment names another folder for
`ss`, and `--root` one for `net`.

## Different from GNU's

What a command prints is meant to be the same to the byte, but for messages
about mistakes, which are in our own words. Known differences:

- Lists of files (`ls`, `find`, `du`, `diff -r`) are in the order of the
  alphabet where GNU's have the order of the disk.
- Names do not follow the language that is set: letters are UTF-8, and all is
  sorted by bytes.
- `wc` counts a character that Unicode has not assigned as a letter; for
  GNU's it is no part of a word and takes no room.
- `date -d "11 Dec 2 hours"` is about two hours; for GNU's the 2 is a year.
- `env NAME=VALUE` with an empty name hands nothing on to the command.
- `find -name '??'` fits two characters; GNU's takes one of two bytes, such
  as `é`, too.
- `xargs -I` does not complain about a long line that is not used.
- Moments are exact to milliseconds: `date +%N` ends in six zeros.
- `chown -v` does not make up whose a file was that it cannot reach.
- `fold` counts characters, not bytes, and never cuts one.
- `strings` finds text in UTF-8 as GNU's does with `LC_ALL=C`: only ASCII.
- `split --hex-suffixes=a` begins at `a` and goes on with `b`. GNU's goes on
  with other numbers.
- `cksum -c` ignores a line whose name is empty.
- `patch` reads the whole patch before it changes a file, so one that is cut
  off or damaged changes nothing. Rejects are always written as `diff -u`
  does. `-R` takes back a file that git has copied by removing it, and what
  the patch names behind a link is left alone. A link that
  lies where the old file belongs is replaced, where GNU's stops. A link that
  git has only renamed is renamed.
- `gzip` and `zip` pack a little differently, so the bytes of an archive are
  not the same. 16 MB of sources became 0.6 % larger than GNU's `gzip` makes
  them, and took 1.4 seconds instead of 0.6.
- `bc` has the sine, cosine and the others right to the last digit, also of
  very large numbers. With 20 places GNU's says `.829...` for the sine of
  89595024487183681081874028827; it is `-.801...`.
- `iconv` follows the standard that browsers follow in what a byte means and
  how much of a damaged text is one mistake. Vietnamese and Hebrew letters
  are not taken apart to fit into CP1258 and CP1255. It handles about 25 MB
  in a second, GNU's three to six times as much.
- `file` guesses what language a text is written in by its lines, so its
  answers about sources and notes are often others, and mostly better ones.
  It knows fewer rare kinds.
- `pr` differs in the blanks at the ends of lines with `-m` and with very
  narrow columns, where GNU's counts tabs wrongly.
- `column` has no `-W`, `-T`, `-r`, `-e` and `-m`: texts are not wrapped, cut
  or drawn as a tree. `seq -f` has no `%a`.
- `unzip` asks nothing. A file that is there already stays, unless `-o` is
  given.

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

`tar`, `unzip` and `patch` look before they write whether a folder on the way
has become a link, but they go by names from where they are. When root
unpacks something in a folder where somebody else may write, that person has
a moment to put a link in the way. `rm -r`, `cp -r`, `mv`, `find`, `chown -R`
and `chmod -R` hold on to the folders they are in, see below.

`ls -U` gets the names by the alphabet, not as they lie on the disk.

`stty rows` and `stty cols` need a terminal that a program has made itself:
OMG has no call yet for the size of another one, and `stty` says so.

An address of IPv6 in `https://[...]/` has never been tried with a real server.

## Going through folders

A path is looked up anew by each call, and a folder on the way may have
become a link to somewhere else since the last one. Whoever can write in a
folder in which root runs `rm -r` could so have something else removed. The
commands that change what is in a tree therefore keep the folders open that
they are in, and name everything by its name in such a folder:
[lib/folders.omg](lib/folders.omg). That also makes them work where a path
would be longer than the system takes.

`tests/unix/swap.omg` puts links in the way as fast as it can while the
commands work. With an exchange of both names in one call, about 300,000
times in 6 seconds, the versions from before did harm in about half of 2,000
runs, and these in none of 1,900.

## Tests

`tests/run.sh unix` runs the scripts in `tests/unix/` and compares what they
print with what the GNU commands printed for the same scripts. `curl` and `wget`
talk to [`webserver.omg`](../../tests/unix/webserver.omg) there, a server that also
does what servers should not do and writes down what it was asked, and `host` to
[`nameserver.omg`](../../tests/unix/nameserver.omg).

`tests/run.sh os-unix` runs the same scripts inside OMG OS, in QEMU and in
its own shell. Their answers are the same there, except where the system
is another one: programs with the rights of their file's owner do not
exist (`chmod u+s` is refused), a directory has no size, nothing counts
links, devices have no numbers, a file has one time and not three, and
`df /proc` has nothing to say. Scripts therefore keep to what every `sh`
knows. `tests/os-unix/network.sh` runs only there: it asks and changes the
network of the machine itself.

[`tests/unix/compare.py`](../../tests/unix/compare.py) looks for what the
scripts do not have: it makes up calls, and shows where a GNU command of this
machine and ours answer differently. Use it after every change to one that it
knows:

```sh
mkdir -p /tmp/ours && bin/omg --build tools/unix/sort.omg /tmp/ours/sort
tests/unix/compare.py /tmp/ours sort 1 500
```
