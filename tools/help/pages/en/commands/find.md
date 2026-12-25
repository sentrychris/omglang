# find

Looks through folders for files that something is true for, and does
something with them.

    find [FOLDER]... [EXPRESSION]

Without anything it lists all there is. Conditions one after the other must
all be true; `-o` between them means that one is enough, `!` turns one
around, and `\( \)` hold some together.

## What a file is like

- `-name PATTERN`: its name, such as `'*.txt'`, in quotes because of the shell;
  `-iname` does not care for capital letters
- `-path PATTERN`: the whole path; `-ipath`, `-wholename` alike
- `-regex EXPRESSION`: the whole path fits it; `-iregex`; `-regextype` says how
  it is written
- `-type LETTER`: `f` a file, `d` a folder, `l` a link; `-xtype` what is behind
  a link
- `-size N`: `+10M` is larger, `-10k` smaller; `c` means bytes
- `-empty`: nothing is in it
- `-mtime N`: changed N days ago, `-7` less, `+7` more; `-mmin` in minutes;
  `-atime`, `-amin` read, `-ctime`, `-cmin` its rights or name changed
- `-newer FILE`: changed after this one; `-newermt DATE` after a date
- `-user NAME`, `-group NAME`: whose it is; `-uid`, `-gid` by number,
  `-nouser`, `-nogroup` those of nobody
- `-perm MODE`: its rights are these, with `-` before it at least these, with
  `/` one of these; `-readable`, `-writable`, `-executable` for you
- `-links N`, `-inum N`, `-samefile FILE`: how many names it has, its number,
  the same file
- `-lname PATTERN`: a link that leads there; `-ilname`
- `-fstype TYPE`: on a disk that is formatted so

## Where it looks

- `-maxdepth N`: goes only so deep; `-mindepth N` begins so deep
- `-prune`: does not look into this folder
- `-xdev`: stays on the same disk
- `-depth`: what is in a folder comes before the folder
- `-daystart`: days begin at midnight, and not at this time of day
- `-H`, `-L`, `-P`: before the folders: follows links that were named, all
  links, or none, as without it

## What it does

- `-print`: writes the path, as without anything; `-print0` with a zero byte
  behind it, for `xargs -0`
- `-printf FORMAT`: writes what you say: `%p` the path, `%f` the name, `%s` the
  size, `%TY-%Tm-%Td` when it was changed
- `-ls`: as `ls -l`
- `-exec COMMAND \;`: starts a program, with `{}` for the path; with `+` in
  place of `\;` one for many files; `-execdir` in the folder of the file
- `-ok COMMAND \;`: asks before each; `-okdir`
- `-delete`: removes it. Try it with `-print` first
- `-quit`: stops
- `-fprint FILE`, `-fprint0 FILE`, `-fprintf FILE FORMAT`, `-fls FILE`: write
  into a file

## Examples

    find . -name '*.jpg' -size +1M
    find Documents -mtime -7 -type f
    find . -name '*.tmp' -delete
    find . -type d -name .git -prune -o -type f -print

See also [grep](grep.md) for what is in files, [xargs](xargs.md), [tree](tree.md).
