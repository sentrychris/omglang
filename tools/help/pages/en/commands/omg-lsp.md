# omg-lsp

Tells an editor what is wrong in a program in OMG, and what its names mean.

    omg-lsp [--stdio]
    omg-lsp --version | --help

You do not start this yourself: an editor does, and talks to it through standard input
and output in the Language Server Protocol, which most editors for programmers know.
The editor then shows mistakes while you type, offers the names that can come next,
says what a name is, goes to where it is declared and used, changes a name everywhere,
and puts lines in order.

Tell your editor that `omg-lsp` is the language server for files that end in `.omg`.
How to do that in some of them is in `tools/lsp/README.md` of OMG.

It reads the files that are open, what they import, and the folders that the editor has
open. It never runs your program and changes no file.

- `--stdio`: says the same as nothing. Some editors always add it
- `--version`: the version of the server
- `--help`: a short text about how it is used

What it finds is also said by [omg](omg.md) with `--check`, which needs no editor.

## Examples

    omg-lsp --version
    omg --check hello.omg
