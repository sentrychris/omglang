# vi

An editor for the terminal, worked with commands instead of menus. It is on
every Unix system, and this one does what people know from vim.

    vi [OPTIONS] [+COMMAND] [FILE]...

The first thing to know is that keys are commands: `x` deletes, it does not
type an x. `i` begins typing in front of the cursor, and `Escape` ends it.
`:wq` and `Enter` save and leave, `:q!` leaves without saving.

## Moving

- `h` `j` `k` `l`, or the arrows: left, down, up, right
- `w`, `b`, `e`: to the next word, back to a beginning, to the end of a word;
  `W`, `B`, `E` count everything between blanks as one word
- `0`, `^`, `$`: the beginning of the line, its first sign, its end
- `gg`, `G`: the first line, the last one; `12G` is line 12
- `f` `t` and a sign: to it in this line, or just before it; `F` `T` go back, `;`
  and `,` repeat that
- `(`, `)`, `{`, `}`: by sentences and by paragraphs
- `%`: to the bracket that belongs to this one
- `Ctrl+F`, `Ctrl+B`, `Ctrl+D`, `Ctrl+U`: by pages and by half ones
- `H`, `M`, `L`: the top, the middle and the bottom of the screen
- `/TEXT`, `?TEXT`: looks for it, onwards or back; `n` and `N` go on, and `*`
  takes the word at the cursor
- `ma`, `'a`, `` `a ``: remembers this place as a, goes to its line, or to
  exactly there
- `Ctrl+O`, `Tab`: back to where you were before a jump, and forward again

A number in front repeats: `3w` is three words.

## Changing

- `i`, `a`: types in front of the cursor, or behind it; `I` and `A` at the
  beginning and at the end of the line
- `o`, `O`: types into a new line below, or above
- `d`, `c`, `y` and a move: deletes, replaces or copies up to there: `dw`, `d$`,
  `y}`; doubled they mean the whole line: `dd`
- `diw`, `ci"`, `da(`, `yip`: the same for the word, the text in quotes, a pair
  of brackets or the paragraph around the cursor; `i` is what is in it, `a` takes
  what is around it too
- `x`, `r`, `J`, `~`: deletes a sign, puts another in its place, joins two lines,
  turns small letters into capitals and back
- `p`, `P`: puts in what was deleted or copied, behind or in front
- `>>`, `<<`: moves the line to the right, or to the left
- `gu`, `gU` and a move: small letters, or capitals
- `gqip`: breaks the lines of a paragraph anew
- `!` and a move: sends these lines through a program: `!ipsort`
- `Ctrl+A`, `Ctrl+X`: a number becomes larger or smaller
- `u`, `Ctrl+R`: takes the last change back, and makes it again
- `.`: does the last change once more

`v` selects signs, `V` lines and `Ctrl+V` a block; then `d`, `c`, `y`, `>`, `J`, `u`,
`U` and the others work on that. In a block, `I` and `A` type into all its lines.

`"a` before `d`, `y` or `p` uses the store with the name a, of a to z. `qa` records
keys in it until the next `q`, and `@a` types them again.

While you type, `Ctrl+N` completes a word from those in the text, `Ctrl+W`
deletes the last word, and `Ctrl+V` takes the next key as it is.

## Files and everything else

Commands that begin with `:` are in the page [ex](ex.md): saving, replacing in
the whole text, other files, settings. `:help` shows the most important keys.

- `ZZ`, `ZQ`: saves and leaves, leaves without saving
- `Ctrl+Z`: back to the shell; `fg` there comes back
- `Ctrl+G`: which file this is, and where in it you are

## Options

- `-R`: only for reading, as with [view](view.md)
- `-r FILE`: brings back what was not saved when vi was ended; without a file it
  lists what there is
- `-c COMMAND`: does this first; `+COMMAND` is the same, and `+12` goes to line 12
- `-u FILE`: takes settings from here instead of `~/.exrc`; `-u NONE` takes none
- `-n`: keeps no copy of what is not saved
- `-e`: commands line by line, as [ex](ex.md)
- `-E`: the same as `-e`
- `-v`: the whole screen, also when it is called ex
- `-s`: with `-e`, says nothing but what it is asked for, for scripts
- `-w LINES`: `Ctrl+D` and `Ctrl+U` go half as far as this
- `-L`: the same as `-r`

## Settings

They are in `~/.exrc`, as lines like `set number shiftwidth=4 expandtab`. When
somebody else can write to this file, it is not read. When the variable `EXINIT`
is set, the commands in it are done instead. The page [ex](ex.md) lists the settings.

## When something goes wrong

vi keeps a copy of what is not saved, in `~/.local/state/omg/vi`. When the
terminal is closed or the computer stops, open the file again: vi says that
there is a copy, and `:recover` brings it back.

## Examples

    vi +/port /etc/services
    seq 10 | vi -
    vi -c 'set number' notes

See also [ex](ex.md), [nano](nano.md) for something simpler, [sed](sed.md), and
the program Text editor on the desktop.
