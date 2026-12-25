# chmod

Says who may read, write and run a file.

    chmod [OPTIONS] MODE FILE...

There are three kinds of people: the user whom a file belongs to (`u`), the
group (`g`) and all others (`o`); `a` means everybody. Each of them can have
the right to read (`r`), to write (`w`) and to run it (`x`). For a folder
`x` means to go into it. `X` is `x` for folders, and for files that
somebody may run already.

A mode is written in letters, as changes: `u+x`, `go-w`, `a=r`, several with
a comma between them. Or it is a number with a digit for each kind of
people, made of 4 to read, 2 to write and 1 to run: 640 is `rw-r-----`.

- `-R`: also everything in the folders
- `-v`: says what it does with every file
- `-c`: says only what it has changed
- `-f`: says nothing when it does not work
- `--reference=FILE`: the same rights as this file

## Examples

    chmod +x script.sh            # it can be started
    chmod 600 secret.txt          # only you can read and write it
    chmod -R go-rwx Private       # nobody else gets in

See also [chown](chown.md), [ls](ls.md) with `-l`, [stat](stat.md).
