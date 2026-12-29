# The language server's tests

`tests/lsp.sh` builds [`tools/lsp/`](../../tools/lsp/README.md) and
`lsp_test.omg`, which starts the server as an editor does and talks to it
through pipes. All of it takes about half a minute.

| File | What it asks |
| ---- | ------------ |
| `lsp_test.omg` | Runs the others |
| `client.omg` | The editor: sends, waits for answers, remembers problems. Texts are written with the cursor at <code>&#124;</code> |
| `features_test.omg` | Hover, completion, signatures, definitions, uses, new names, outline, folding, links, colours, formatting, imports from `std/` and from packages. Nearly all cases come from `vscode/test/features.test.ts` |
| `problems_test.omg` | Every problem with its place, the texts of the messages, repairs, settings, kinds of values, and files that cannot be read |
| `protocol_test.omg` | Messages in pieces, wrong ones, cancelled ones, what a position counts, editors that can do less, files that change on the disk, and every way to end |
| `random_test.omg` | What nobody would think of, see below |
| `words_test.omg` | Whether `tools/lsp/words.omg` is what `make_words.mjs` makes from the extension's words, and whether every builtin of the compiler is in it |
| `compare.mjs` | Not part of the suite: compares the answers with those of the server of the VS Code extension |

## At random

`random_test.omg` takes files of the repository and changes them. Everything
comes from a seed.

- **reading**: after each change the tree, of which only a part is read again,
  must be the one of the whole text read anew, and the first syntax error must
  be the compiler's, with its line.
- **programs**: names, lines and statements change places, so that most texts can
  still be read. There must be an error among the problems if and only if the
  compiler refuses the program.
- **typing**: two servers. One gets the changes, the other one each text for the
  first time. Both must answer thirteen questions in the same way.
- **nonsense**: messages with something wrong in them, and with wrong bytes.
  Every request must get an answer, and the server must know what it is doing
  afterwards.

For a longer hunt, each of the four for a quarter of the time:

```sh
bin/omg --build tools/lsp/lsp.omg /tmp/omg-lsp
bin/omg --build tests/lsp/lsp_test.omg /tmp/lsp_test
mkdir -p /tmp/lsp && /tmp/lsp_test /tmp/omg-lsp /tmp/lsp --seed 7 --minutes 10
```

A text that shows a mistake is left in the folder.

Three things are left out, because the compiler is wrong there: what is behind a
backslash at the end of a line in a string (its line numbers are one too small
from there on), the line of an error in the width of a value in an f-string
that goes on in the next line (`f"{value:{width⏎}}"`, one too large), and a
default value with an error, which the compiler remembers for the programs
after it (`cc_waiting` in `compile_reset`).

## Beside the TypeScript server

The extension's server was the model for this one. `compare.mjs` puts the same
questions to both, on many files and at random places, and shows where the
answers differ. It needs Node and the packages of the extension (`npm ci` in
`vscode/`).

```sh
bin/omg --build tools/lsp/lsp.omg /tmp/omg-lsp
node tests/lsp/compare.mjs /tmp/omg-lsp --files 60 --places 25 --seed 5   # all kinds of requests
node tests/lsp/compare.mjs /tmp/omg-lsp --only problems                    # problems of every file
node tests/lsp/compare.mjs /tmp/omg-lsp --broken --seed 5                  # on files with something broken
```

Differences that are meant are taken out before (`meant()` in that file says
which and why). The ones that are left should be answers that say more here;
[the README of the server](../../tools/lsp/README.md#beside-the-server-of-the-vs-code-extension)
names them.
