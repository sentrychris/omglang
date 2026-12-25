# ls

Shows what is in a folder. Without a name it is the folder you are in.

    ls [OPTIONS] [NAME]...

Names that begin with a dot are left out: programs keep their settings in
such files.

- `-a`: these too, and `.` for the folder itself and `..` for the one above
- `-A`: these too, but not `.` and `..`
- `-l`: a line for each, with its rights, whose it is, its size, and when it was
  changed; `-g` without the user, `-o` without the group, `-n` with numbers in
  place of names
- `-h`: with `-l`, sizes in K, M and G
- `-t`: the newest first
- `-S`: the largest first
- `-r`: the other way around
- `-c`: goes by the time when the name or the rights changed, `-u` by when it was
  read
- `-U`: does not sort; `-f` so with `-a`
- `-R`: also what is in the folders
- `-d`: the folders themselves, not what is in them
- `-F`: a sign behind each name: `/` a folder, `*` a program, `@` a link
- `-p`: only the `/` for folders
- `-1`: one in each row; `-C` in columns, as on a terminal without it
- `-L`: what links lead to, and not the links
- `-s`: also what room each takes on the disk
- `-i`: also its number
- `--color=WHEN`: `always`, `never`, or `auto`, which is on a terminal
- `-v`: in the order of versions: `file9` before `file10`
- `-X`: by the ending of the name
- `-H`: links that are named here lead to what they mean
- `-m`: with commas between them; `-x` in columns, but in rows one after the
  other
- `-w COLUMNS`: takes the terminal for this wide
- `-k`: counts room in units of 1,024 bytes
- `-q`: a `?` for signs that cannot be seen, as on a terminal; `-N` leaves them
  as they are
- `--sort=WORD`, `--time=WORD`: `size`, `time`, `version`, `extension`, `none`,
  and `atime`, `ctime`
- `--group-directories-first`: folders before files
- `--full-time`: the whole time, `--time-style=+FORMAT` as with [date](date.md)

## Examples

    ls -lh Documents
    ls -t | head -n 5

The letters at the beginning of a line of `ls -l` are the rights: see
[chmod](chmod.md). See also [tree](tree.md), [stat](stat.md), [find](find.md).
