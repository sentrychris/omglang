# OMG Code

An editor for programs in any language. It works as VS Code does: the same commands, keys, settings and files,
and its extensions as far as they declare things and do not run code. All of it is written in OMG.

```sh
omg --build tools/code/code.omg omg-code      # some seconds
omg-code                                      # an empty window
omg-code FOLDER                               # a project
omg-code FILE:12:3                            # a file, at a line and a column
omg-code --help                               # the options, which are those of VS Code's `code`
```

It is in the releases for Linux, macOS and Windows, beside `omg`, and on OMG OS. Nothing else has to be installed. For
languages other than OMG it uses what is there, as VS Code does: language servers, debuggers, `git`, shells.

**Not finished.** Still missing are the colours of syntax and colour themes, snippets and debugging, also where this page or
[ADR 112](../../docs/adr/0112-a-code-editor-like-vs-code.md) speak of them. It has been tested on Linux x86-64 only.

## First steps

`F1` or `Ctrl+Shift+P` has every command by its name, with its key beside it. `Ctrl+P` opens a file by some letters of its
name. On a Mac `Cmd` stands where `Ctrl` is here, as in VS Code.

## Windows and folders

`File > Open Folder...` (`Ctrl+K Ctrl+O`) opens a project in this window, `Ctrl+R` one of those that were open lately; with `Ctrl` held
it gets a window of its own. `File > Add Folder to Workspace...` puts another one beside it. When a folder is opened again its tabs,
groups and side bars are as they were, and so are texts that nobody has saved. After the last window was closed `omg-code` brings it
back, after `File > Exit` (`Ctrl+Q`) all of them; `window.restoreWindows` changes that.

Every window is a program of its own: one that goes down takes none with it.

From a terminal a file opens in the window that has its folder, or in the last one, and the terminal is free again:

| | |
| --- | --- |
| `omg-code -n FOLDER`, `omg-code -r FOLDER` | in a new window; in the one that is there |
| `omg-code --wait FILE` | comes back when the file is closed: `git config --global core.editor "omg-code --wait"` |
| `omg-code --diff A B` | compares two files |
| `omg-code --add FOLDER` | beside the folder in the last window |
| `ps aux \| omg-code -` | what another program writes |
| `omg-code --install-extension NAME` | also `--uninstall-extension`, `--list-extensions`, `--update-extensions`: no window is needed |
| `omg-code --user-data-dir FOLDER` | other settings and another memory; such windows know nothing of the usual ones |

## Finding things

`Ctrl+P` opens files by a few letters of their path; `main:120` goes to a line of it, `:120` to one of the open file. With `%` before
it the text of all files is searched, and `?` shows what else can stand there.

`Ctrl+Shift+F` searches all files of the folder, `Ctrl+Shift+H` replaces in them. It finds what VS Code finds, and reads `.gitignore`,
`.ignore`, `files.exclude` and `search.exclude` as it does; no ripgrep is needed.

- `F4` and `Shift+F4` go from match to match, `Delete` in the list takes one out, so that it is not replaced.
- What is replaced is saved at once. `Ctrl+Z` takes it back, in all files if you like.
- A match whose line is another one since the search is left alone, and so is a file that is not quite UTF-8.

## The terminal

`` Ctrl+` `` opens and closes it, `` Ctrl+Shift+` `` makes another one, `Ctrl+Shift+5` splits it. The arrow beside `+` has the shells
that are installed. A terminal can also stand among the editors ("Create New Terminal in Editor Area").

- A mark stands at each command: blue when it went well, red when not. `Ctrl+Up` and `Ctrl+Down` go from one to the next, a click on a mark copies
  the output or runs the command again, `Ctrl+Alt+R` has the commands of before. For this bash, zsh, fish and PowerShell read a small script when they start
  (`terminal.integrated.shellIntegration.enabled`). In a shell that you start yourself:
  `. "$(omg-code --locate-shell-integration-path bash)"`.
- `Ctrl` and a click open what looks like a file, with its line, or an address. `Alt` and the mouse select columns.
- Most keys go to the shell. Those that the editor keeps are in `terminal.integrated.commandsToSkipShell`.
- After a restart the terminals are there again with their text, and with new shells
  (`terminal.integrated.enablePersistentSessions`).
- Not on Windows yet: OMG has no way to a console there.

## Tasks

`Ctrl+Shift+B` builds: it runs the default build task of the folder, or lets you choose one. "Terminal > Run Task..." lists all.

- Tasks are written in `.vscode/tasks.json`, in the format of VS Code (version 2.0.0). "Configure Tasks..." begins one from an example, and
  puts the ones that were found into it. Those for all folders are in "Open User Tasks".
- Without that file there are the scripts of `package.json`, the targets of a `Makefile`, `tsconfig.json`, what `cargo` and `go` can do, and
  for OMG the programs of `omg.toml` and the tests in `tests/`. Those of gulp, grunt and jake are found when their setting is on
  (`gulp.autoDetect`), because their files have to be run for it.
- What a compiler writes becomes problems in the text and in the list. `"problemMatcher"` says how to read it: `$omg`, `$gcc` (clang too),
  `$tsc`, `$eslint-stylish`, `$msCompile`, `$go`, `$rustc`, `$python` and more, or a pattern of your own.
- Tasks that want to run when the folder is opened do so only after you have allowed it, once for each folder.

## Extensions

`Ctrl+Shift+X` searches [open-vsx.org](https://open-vsx.org), the registry of the Eclipse Foundation, and shows what is
installed. "Install from VSIX..." in the menu "..." of the view takes a file. A folder can recommend some in
`.vscode/extensions.json`.

What an extension declares works: colour themes, file icons, grammars, languages, snippets, keys, settings, JSON schemas, problem
matchers. What it does with code of its own does not: that is JavaScript for Node.js. Its page says what of it works here, and
its commands are grey.

Extensions from Microsoft's marketplace are not offered, because its terms allow that to Microsoft's own products only.

- Nothing is asked in the network before you search, open the page of an extension or install one.
  `extensions.autoCheckUpdates` turns on a question once a day; it tells the registry which extensions you have.
- `extensions.registry` names another server that answers as open-vsx.org does.
- They are in `~/.local/share/omg/code/extensions` (in `%APPDATA%` on Windows, in `~/Library/Application Support` on a Mac).

### Language servers and debuggers that extensions bring

Much of what extensions do is done by a program that needs no VS Code. Rust-analyzer, Ruff, Pyrefly, the Lua and the Terraform server, those for YAML,
ESLint, Tailwind, Svelte, Astro, Prisma and others lie in their extensions: install the extension, and the editor asks once whether it may start
the program. Some of them need Node.js or Python on this computer. For others (gopls, clangd, zls ...) it says on the page of the extension how the program is
installed. The table is in [ext/programs.omg](ext/programs.omg).

### Rules of a project and formatters

- `.editorconfig` files are followed without an extension: indentation, line ends, character set, blanks at the ends of lines, the last line. They count more than
  the settings. "Generate .editorconfig" in the menu of a folder writes a first one, `editorconfig.enable` switches it off.
- Prettier, Black, autopep8, YAPF, Clang-Format, shfmt, StyLua, gofmt, rustfmt, `dart format` and nixfmt format texts when they are installed,
  in `node_modules` or a virtual environment of the project or for the whole system. They offer themselves when the project uses them (Prettier has a
  `.prettierrc`, for example), when nobody else can format the language, or when `editor.defaultFormatter` names them by the id of their
  extension, as in `"esbenp.prettier-vscode"`.
- Any other program that reads a text and writes it anew:

```json
"customLocalFormatters.formatters": [{"command": "sqlformat --reindent -", "languages": ["sql"]}]
```

### Extensions of your own

An extension for OMG Code is a folder with a `package.json` as for VS Code and a program in any language that talks JSON over its standard input and output:
commands, suggestions, hovers, problems, decorations, lists in the side bar. [How to write one](../../docs/agents/extensions.md),
[an example](../../examples/omg-code-extension/).

## Where things are

How it is put together, for who changes it: [DESIGN.md](DESIGN.md). Why there is a new editor:
[ADR 112](../../docs/adr/0112-a-code-editor-like-vs-code.md). Tests: [`tests/code.sh`](../../tests/code.sh).
