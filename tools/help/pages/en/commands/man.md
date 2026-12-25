# man

Shows a page of this help in the terminal.

    man NAME...
    man -k WORD...

Without a name it lists all pages. The keys are those of [less](less.md): `q`
ends.

- `-k`: lists the pages that have all of these words in them
- `-f`: only the first sentence of a page
- `-w`: says which file a page is in
- `-P PROGRAM`: shows it with this program and not with `less`; so do the
  variables `MANPAGER` and `PAGER`
- `-a`: without effect: there is one page for each name

## Examples

    man ls
    man -k unpack

The program Help on the desktop shows the same pages, and guides as well.
