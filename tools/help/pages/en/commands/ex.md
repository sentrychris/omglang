# ex

Edits a text with commands, line by line, from the keyboard or from a file. The
same commands work in [vi](vi.md) behind a `:`.

    ex [OPTIONS] [+COMMAND] [FILE]...

Before most commands you can say which lines they are for: `5`, `2,7`, `.` for this
line, `$` for the last, `%` for all, `/TEXT/` for the next one with it, `'a` for a
mark, and `+` and `-` count from there: `.,+3`. Commands can be shortened as here, and
`|` stands between two of them.

## Saving and leaving

- `w`, `w NAME`: saves, or saves as another file; `w >>NAME` adds to a
  file that is there, `w !COMMAND` gives the lines to a program
- `q`, `q!`: leaves, or leaves without saving
- `wq`, `x`: saves and leaves; `x` only writes when something has changed
- `e NAME`: goes to another file; `e!` reads this one again, `e#` is the file before
- `sav NAME`: saves under this name from now on
- `r NAME`, `r !COMMAND`: puts in a file, or what a program says
- `n`, `prev`, `rew`, `la`, `ar`: the next file of those that were given, the one before, the
  first, the last, the list
- `f`: says which file this is; `f NAME` gives it another name
- `cq`: leaves without saving and ends with 1, so that the caller knows

An `!` behind a name means: do it, although something would be lost.

## Changing

- `s/OLD/NEW/`: replaces the first place in each line; `g` behind it all of them,
  `c` asks each time, `i` is for capital and small letters alike, `n` only counts
- `g/TEXT/COMMAND`: does this for all lines with the text; `v` for all others
- `d`, `m LINE`, `t LINE`: deletes lines, moves them behind this one, copies them there
- `y`, `pu`: copies lines, and puts in what was copied or deleted
- `a`, `i`, `c`: takes the lines that follow, up to one with only a `.`, and puts them
  behind this line, before it, in its place
- `j`: makes one line of several
- `>`, `<`: moves lines to the right, or to the left
- `sor`: sorts lines; `sor!` the other way round, `sor n` by numbers, `sor u` keeps only
  one of equal lines
- `ret`: tabs become blanks with `expandtab`
- `le`, `ri`, `ce`: puts lines to the left, to the right, or in the middle
- `norm KEYS`: does with each line what these keys do in vi
- `u`, `red`: takes the last change back, and makes it again
- `!COMMAND`: runs a program; with lines before it, they go through it: `%!sort`

`TEXT` and `OLD` are expressions as in [grep](grep.md), and those of vim: `\<` and `\>` for
the ends of a word, `\+`, `\=`, `\{2,3}`, `\d`, `\s`, `\w`, `\zs`, `\ze`, `\c`, and `\v` in front to
need fewer `\`. In `NEW`, `&` is what was found, `\1` what was in the first brackets,
`\u` and `\U` make capitals, and `\r` begins a new line.

## Looking

- `p`, `nu`, `l`: shows lines, with their numbers, or with all signs visible
- `=`: the number of the last line, or of this one with `.=`
- `z`: shows a screen of lines from here on
- `reg`, `marks`, `ju`, `his`: what was copied and deleted, the marks, the places before
  jumps, the commands that were typed
- `noh`: takes away the colour of what was found

## Settings

`set` shows those that are not as usual, `set all` shows all. `set NAME` turns
something on, `set noNAME` turns it off, `set NAME=VALUE` gives a value.

- `number`, `relativenumber`: numbers before the lines, or how far they are away
- `tabstop`, `shiftwidth`, `softtabstop`, `expandtab`: how wide a tab is, how far `>` goes, how far
  the Tab key goes, and whether it types blanks
- `autoindent`: a new line begins where the last one does
- `textwidth`: begins a new line while typing when this many signs are full
- `ignorecase`, `smartcase`: capital and small letters are alike when looking for
  something, but not if a capital is typed
- `hlsearch`, `incsearch`, `wrapscan`: colours what was found, shows it while typing, begins
  again at the other end
- `wrap`, `list`, `showmatch`, `ruler`, `scrolloff`: long lines go on in the next row, shows tabs
  and ends, shows the other bracket, the place at the bottom, how many lines stay
  visible around the cursor
- `fileformat`: `unix` or `dos`, for how lines end
- `paste`: takes text as it is, for terminals that do not say when something is pasted

`map KEYS OTHER` lets keys do what others do, `ab WORD TEXT` replaces a word while
typing, `so FILE` does the commands in a file.

## Options

- `-s`: says nothing but what it is asked for, and ends with 1 when a command did
  not work
- `-R`: only for reading
- `-r FILE`: brings back what was not saved
- `-c COMMAND`: does this first
- `-u FILE`: takes settings from here instead of `~/.exrc`
- `-n`: keeps no copy of what is not saved
- `-v`: the whole screen, as [vi](vi.md)

## Examples

    printf '%s\n' '%s/8080/80/g' x | ex -s settings
    ex -s -c 'g/^#/d' -c x settings
    ex -s -c '$p' -c q text

See also [vi](vi.md), [ed](ed.md), [sed](sed.md).
