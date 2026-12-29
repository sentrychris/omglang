# OMG Code

An editor for programs in any language. It works as VS Code does: the same commands, keys, settings and files,
and its extensions as far as they declare things and do not run code. All of it is written in OMG.

```sh
omg --build tools/code/code.omg omg-code      # some seconds
omg-code                                      # an empty window
omg-code FOLDER                               # a project
omg-code FILE:12:3                            # a file, at a line and a column
```

It is in the releases for Linux, macOS and Windows, beside `omg`, and on OMG OS. Nothing else has to be installed. For
languages other than OMG it uses what is there, as VS Code does: language servers, debuggers, `git`, shells.

## First steps

`F1` or `Ctrl+Shift+P` has every command by its name, with its key beside it. `Ctrl+P` opens a file by some letters of its
name. On a Mac `Cmd` stands where `Ctrl` is here, as in VS Code.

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

## Where things are

How it is put together, for who changes it: [DESIGN.md](DESIGN.md). Why there is a new editor:
[ADR 112](../../docs/adr/0112-a-code-editor-like-vs-code.md). Tests: [`tests/code.sh`](../../tests/code.sh).
