# stty

Says how the terminal treats what is typed and written, and changes it.

    stty
    stty -a | -g
    stty SETTING...

Without a word it tells only what is not as usual. A setting with `-` in front
is switched off.

- `-a`: all of it
- `-g`: all of it in one word that `stty` understands, to put it back later
- `-F TERMINAL`: another terminal than this one, such as `/dev/pts/2`

These are used most:

- `sane`: everything as usual. Type `stty sane` and `Ctrl+J` when a program has
  left the terminal in a mess, also when you do not see it
- `echo`: shows what is typed; `-echo` is for passwords
- `icanon`: hands over whole lines, so that `Backspace` works; with `-icanon`
  each key at once
- `isig`: `Ctrl+C` and `Ctrl+Z` do what they do
- `ixon`: `Ctrl+S` holds what is written and `Ctrl+Q` lets it go on
- `raw`: nothing is done to keys nor to what is written; `cooked` is the opposite
- `size`: only says the rows and columns
- `intr KEY`, `erase KEY`, `susp KEY` and the others in `-a`: which key it is,
  such as `^C`; `undef` for none

The rest are the names of POSIX and of Linux, for lines to a modem as well.

## Examples

    stty -a
    before=$(stty -g); stty -echo; read password; stty "$before"
    stty susp undef

See also [tty](tty.md), [tput](tput.md).
