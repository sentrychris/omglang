# The language server's tests

`tests/lsp.sh` builds [`tools/lsp/`](../../tools/lsp/README.md) and
`lsp_test.omg`, which starts the server as an editor does and talks to it
through pipes. Its parts run beside each other, about a quarter of a minute.

| File | What it asks |
| ---- | ------------ |
| `lsp_test.omg` | Runs the others |
| `client.omg` | The editor: sends, waits for answers, remembers problems. Texts are written with the cursor at <code>&#124;</code> |
| `features_test.omg` | Hover, completion, signatures, definitions, uses, new names, outline, folding, links, colours, formatting, imports from `std/` and from packages. |
| `problems_test.omg` | Every problem with its place, the texts of the messages, repairs, settings, kinds of values, and files that cannot be read |
| `protocol_test.omg` | Messages in pieces, wrong ones, cancelled ones, what a position counts, editors that can do less, files that change on the disk, and every way to end |
| `random_test.omg` | What nobody would think of, see below |
| `words_test.omg` | `tools/lsp/words.omg`: is every builtin and keyword of the compiler in it, with all its parameters; does every example run and print what it says; does the grammar of VS Code colour the same names |
| `corpus_test.omg` | Every program of the repository: no errors in any, and no warnings outside of `tests/` |
| `neovim.sh`, `neovim.lua` | Not part of the suite: the server in a real Neovim, with the configuration from `tools/lsp/README.md` |

## At random

`random_test.omg` takes files of the repository and changes them. Everything
comes from a seed.

- **reading**: after each change the tree, of which only a part is read again,
  must be the one of the whole text read anew, and the first syntax error must
  be the compiler's, with its line.
- **programs**: names, lines and statements change places, so that most texts can
  still be read. There must be an error among the problems if and only if the
  compiler refuses the program.
- **unchanged**: not at random. The programs of `std/`, `examples/`, `benchmarks/`
  and the tests of the language as they are: an error if and only if the compiler
  refuses the program, and no warning in the first three.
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

## In real editors

```sh
tests/lsp/neovim.sh                          # needs nvim, 2 seconds
cd vscode && npm run package && npm run try  # downloads VS Code, 40 seconds
```

[`vscode/test/real/try.mjs`](../../vscode/test/real/try.mjs) uses the extension by keys and
reads what is on the screen, the debugger too.

The server inside the extension runs in Node. `npm test` in `vscode/` puts it through this
suite; by hand it is `lsp_test vscode/out/server.js FOLDER`.
