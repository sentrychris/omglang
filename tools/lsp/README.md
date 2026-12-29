# omg-lsp, the language server

Tells an editor what it needs to know about programs in OMG while somebody
writes them: what is wrong, what a name is, what can come next, where something
is declared and used. It speaks the
[Language Server Protocol](https://microsoft.github.io/language-server-protocol/)
through its standard input and output, so every editor that knows the protocol
can use it. It is written in OMG and needs nothing else, not even `omg`.

```sh
omg --build tools/lsp/lsp.omg omg-lsp     # 2 seconds
omg-lsp --version
```

It never runs the program that is being written.

## What it can do

| In the editor | |
| ------------- | - |
| Problems while typing | Syntax errors with the compiler's own words, exact places and hints, several at once; names that nobody has declared, with "Did you mean ...?"; wrong numbers of arguments; what is declared twice, never used or never reached; imports that are not there or go round in a circle; storing into a module; what will go away, struck through |
| Kinds of values | What `omg --check` finds, when typing rests and after saving, with the text of the editor and not that of the disk |
| Completion | Behind a dot what a module, a class, an object or a dict has; in the quotes of an import files, `std/` and packages; elsewhere the names that can be used there, builtins, and keywords where they fit |
| Words about a name | What it is, the comment that is written above it, what a dict or a class has in it; the documentation of builtins, keywords, operators and types; numbers in other notations |
| The call around the cursor | Its parameters, and which one is next |
| Going somewhere | To the declaration, to all uses in all files, through the names of the file and of the project |
| Another name | In all files, unless it would mean something else then |
| Repairs | The name that was meant, the one that takes the place of an outdated one, `alloc` where it is missing or too much, words of other languages (`while`, `let`, `null`), imports that nobody uses |
| The rest | Outline, folding, links to imported files, colours by meaning, formatting as `omg --fmt` does it, all or some lines |

Files can import by relative paths, from `std/` and from the packages of a
project ([`docs/13-packages.md`](../../docs/13-packages.md)), and be in
[raw mode](../../docs/12-raw-mode.md).

## Editors

The program has to be found, so either it is in a directory of `PATH` or its whole
path stands where `omg-lsp` is below. The first two were tried as they are here;
the others follow what their manuals say.

**Neovim** (tried with 0.9.5: [`tests/lsp/neovim.sh`](../../tests/lsp/neovim.sh) does it again), in
`init.lua`:

```lua
vim.filetype.add({ extension = { omg = 'omg' } })
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'omg',
  callback = function()
    vim.bo.expandtab, vim.bo.shiftwidth, vim.bo.commentstring = true, 4, '# %s'
    local top = vim.fs.find({ 'omg.toml', '.git' }, { upward = true })[1]
    vim.lsp.start({ name = 'omg-lsp', cmd = { 'omg-lsp' }, root_dir = top and vim.fs.dirname(top) or vim.fn.getcwd() })
  end,
})
```

**Emacs** (tried with 29.3, which has Eglot):

```lisp
(define-derived-mode omg-mode prog-mode "OMG" (setq-local comment-start "# " indent-tabs-mode nil))
(add-to-list 'auto-mode-alist '("\\.omg\\'" . omg-mode))
(with-eval-after-load 'eglot (add-to-list 'eglot-server-programs '(omg-mode "omg-lsp")))
(add-hook 'omg-mode-hook #'eglot-ensure)
```

**Vim** with the plugin [vim-lsp](https://github.com/prabirshrestha/vim-lsp):

```vim
autocmd BufRead,BufNewFile *.omg setfiletype omg
autocmd User lsp_setup call lsp#register_server({'name': 'omg-lsp', 'cmd': ['omg-lsp'], 'allowlist': ['omg']})
```

**Helix**, in `languages.toml`:

```toml
[language-server.omg-lsp]
command = "omg-lsp"

[[language]]
name = "omg"
scope = "source.omg"
file-types = ["omg"]
comment-token = "#"
indent = { tab-width = 4, unit = "    " }
roots = ["omg.toml"]
language-servers = ["omg-lsp"]
```

**VS Code** has [an extension for OMG](../../vscode/README.md) with this server in it,
compiled to JavaScript. There is nothing to install or to configure.

### Settings

The section `omg` of the settings of the editor, or `initializationOptions`.
All of them are `true` when nothing is said:

```json
{"diagnostics": {"enabled": true, "unused": true, "undefinedNames": true, "kinds": true}}
```

## For somebody who writes an editor

- Positions count UTF-16, as the protocol wants it, unless the editor offers
  something else: the first of `utf-8`, `utf-16` and `utf-32` in
  `general.positionEncodings` is taken. A program in OMG asks for `utf-32`: then a
  position is an index into a string.
- Read while you write. The server writes its answers at once and waits until
  they are taken; an editor that writes a long text and does not read meanwhile
  can stop both.
- Problems come without being asked, in up to three turns for each change: what
  can be told at once, a few milliseconds after it; after 150 ms without typing
  the same for all open files, since a change can matter to those; after 400 ms,
  or after saving, with the kinds of values. With `versionSupport` each says to
  which version of the text it belongs, and there is one for every version that
  the server has looked at. If several changes come at once it looks at the last
  one only.
- Code of a problem: `problem.code` (`syntax`, `undefined-name`, `arity`,
  `outdated`, `kinds`, ...). The first line of `message` is what was found, a second one a hint.
- Send changes in the order in which they were made. Several in one message are
  as good as one, and faster.
- After a change ask for `textDocument/semanticTokens/full/delta`, not for all
  colours again.
- When a file changes on the disk, `workspace/didChangeWatchedFiles` makes the
  server look at once. Otherwise it notices within a second of being asked.
- It ends when its input ends. The exit code is 0 only after `shutdown`.

## How it works

A text is a row of **chunks**, one for each statement at the left margin with the
comments above it. All places in a chunk count from its start. So after a change
only the chunks that it touches are read again; the ones above and below stay
the same objects, with all that has been found out about them: names, problems,
colours. What a chunk knows of the names of the file is asked for by name, and it
is looked at again only when one of these answers has changed.

A statement with an error is read twice: once as the compiler reads it, for the
error, and once with patience, for a tree of what is there. This is why
completion works in the middle of a line that is not finished.

| File | What it is |
| ---- | ---------- |
| `lsp.omg` | The program: its options and the start |
| `embedded.omg` | The way in for a program that has the server inside of it, as the VS Code extension has |
| `pipes.omg` | All waiting, reading and writing, and starting the second process: by itself, or with procs that the program around it gives |
| `server.omg` | Reads messages, keeps texts, answers, says when which problems are looked for |
| `rpc.omg` | Messages with their lengths, addresses of files |
| `answers.omg` | What is found, in the words of the protocol |
| `lexer.omg`, `tree.omg` | Tokens and trees, with places, for texts that are broken, too |
| `document.omg` | A text and its chunks while somebody types |
| `analysis.omg` | Names: where each is declared and used, and what is wrong with them |
| `infer.omg` | What an expression holds: a module, an object of a class, a dict with these keys |
| `space.omg` | The files: open ones, imported ones, the project |
| `place.omg` | What is at one place, and positions as an editor counts them |
| `features.omg` | Hover, completion, signature help |
| `navigation.omg` | Declarations, uses, new names, outline, folding, links |
| `problems.omg` | All problems of a file, and their repairs |
| `kinds.omg` | The second process, which looks at kinds of values with `src/types.omg` |
| `semantic.omg` | Colours by meaning |
| `render.omg` | What is shown about something, as Markdown |
| `tables.omg` | What is said about builtins, keywords and operators: the tables of [`src/words.omg`](../../src/words.omg), which is written by hand and which `omg --doc` shows as well |

From the compiler it takes the tables of keywords, builtins and types, how an
import is resolved, and the hints of `src/diagnostics.omg`. The lexer and the
parser are its own, since those of the compiler have no places in a line and stop at the
first error; the tests hold both to the same first error on thousands of broken
files.

A new builtin goes into `src/words.omg`, with an example. The suite runs that, and compares
what it prints with what stands behind `# →`; an example that needs a network, a terminal or
the like says `runs: false`. New syntax needs `lexer.omg` and `tree.omg`, and
usually `analysis.omg`. The suite notices when any of it was forgotten.

### As JavaScript

`omg --emit-js` makes the same server for Node, and
[`vscode/server/src/host.ts`](../../vscode/server/src/host.ts) runs it. The server goes
straight on and waits where it has to, and Node cannot wait for a pipe. So it has a thread of its own, and
the main thread has the pipes. The kinds of values are looked at in one more thread
instead of a second process. The suite runs against it as well (`npm test` in `vscode/`).

## How fast

Built, on a computer with four processors at 2.6 GHz, from sending a message to having the
whole answer. One piece of text (`x`, ` + 1` or `(`) is typed at the end of some line,
120 times. The two figures are the middle one and the one that 95 of 100 stay below:

| | `src/compiler.omg` (10,700 lines) | `tools/browser/page.omg` (5,800 lines) |
| - | - | - |
| Problems after opening | 81 ms | 55 ms |
| All colours, the first time | 8 ms | 6 ms |
| Problems after a change | 5 ms, 24 ms | 5 ms, 7 ms |
| Colours after a change | 8 ms, 13 ms | 6 ms, 8 ms |
| Completion after a change | 9 ms, 17 ms | 7 ms, 8 ms |
| Memory | 84 MB | 53 MB |

About one answer in a hundred takes longer, up to 90 ms, because memory is collected
just then.

As JavaScript in Node 22, measured in the same way on 2026-12-29:

| | `src/compiler.omg` | `tools/browser/page.omg` |
| - | - | - |
| Problems after opening | 383 ms | 272 ms |
| Problems after a change | 16 ms, 36 ms | 11 ms, 41 ms |
| Colours after a change | 27 ms, 41 ms | 17 ms, 24 ms |
| Completion after a change | 33 ms, 76 ms | 18 ms, 42 ms |
| Memory | 286 MB | 341 MB |

All uses of a name in this repository take 10 to 100 ms, a name that hundreds of files
use up to two seconds.

## Limits

- What stands at the left margin inside of a proc that is not closed is taken
  for the next statement, so names of that proc are not known there until the `}` is typed.
- As long as a file has a syntax error, only those other problems are shown
  that cannot come from it. The kinds of values are not looked at then either.
- It never guesses. The members of a parameter without a type are not known, even if
  all callers give it the same kind of object.
- The names of the project (`workspace/symbol`) are procs, classes and variables at
  the left margin. At most 5,000 files below the folders that are open are
  looked at. Folders called `node_modules`, `target`, `out` and `dist`, or with a
  dot in front, are left out.
- The trees of files that are not open are kept for about 4 MB of text. While they are
  collected again the server can stand still for up to a tenth of a second.
- Its tests pass on Linux (x86-64 and 64-bit ARM) and on Windows. Nobody has used it
  with an editor on Windows, and on macOS it has not been tried at all.
