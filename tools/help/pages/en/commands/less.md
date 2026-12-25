# less, more

Shows a long text one screen after the other, forwards and back.

    less [OPTIONS] [FILE]...
    COMMAND | less

- `Space`, `Page Down`: a screen further; `b`, `Page Up` back
- `Down`, `Up`: a line; `d`, `u` half a screen
- `g`, `G`: to the beginning, to the end; `50g` to line 50
- `/`: looks for something, `?` backwards; `n` and `N` go to the next place
- `ma`: remembers this place as a; `'a` goes back to it
- `F`: waits for more at the end, until Ctrl+C
- `:n`, `:p`: the next file, and the one before
- `h`: lists all keys
- `q`: ends

These are the options:

- `-N`: numbers the lines
- `-S`: cuts long lines off; the arrows then move sideways
- `-i`: capital letters do not matter when looking for something, unless one is
  typed; `-I` never
- `-s`: makes one empty line of several
- `-x N`: a tab leads to the next N columns, 8 without it
- `-F`: ends at once when all of it fits on the screen
- `-R`: shows colours as they are meant
- `-X`: leaves the text on the screen at the end
- `-p TEXT`: begins where this is; `-E` ends at the end of the text
- `+50`: begins at line 50

`more` is the same, but ends when the text does.
