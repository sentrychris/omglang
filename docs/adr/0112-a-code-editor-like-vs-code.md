# 112. A code editor that works as VS Code does

2026-12-29. Accepted.

## Context

OMG Code was an editor for programs in OMG: the [text editor](../../tools/apps/edit/README.md) with a
project around it, 6,400 lines. It knew one language server, one debugger, one language with
suggestions, and its own names for everything. To be of use for somebody's daily work an editor has to
do much more, and much of that is not in the editor at all: grammars, themes, snippets, language
servers and debug adapters for hundreds of languages, which others have written. Nearly all of them
are made for VS Code or work with it.

## Decision

**A new editor in `tools/code` takes the place of the old one**, under the same name, `omg-code`. The old
one is not kept beside it: two editors for programs would be two of everything to look after. `edit`
stays, a small window for a text.

**What it does is what VS Code does.** Names of commands, settings, conditions, colours and icons, the
keys on each system, `settings.json`, `keybindings.json`, `.vscode/tasks.json`, `launch.json` and
`extensions.json`, snippets and themes are the same. That is no imitation for its own sake:

- A folder that a team works in has these files. They mean the same here.
- There is an answer to nearly every question of the kind "what should happen when": look it up. The
  tests hold the editor against what the real one did.
- Whoever comes from there knows it already.

Name, icons, texts of settings and drawings are our own. The code is, too: it is all OMG.

**Extensions of VS Code can be installed, and what they declare works**: languages, grammars, themes, icons,
snippets, keys, settings, commands and menus as far as somebody does them, JSON schemas, problem matchers. That
is most of what a language needs to look right. Their code is JavaScript for Node.js and does not run in an editor
without one. The page of an extension says so before somebody installs it.

**They come from open-vsx.org**, the registry of the Eclipse Foundation, or from a file. Microsoft's marketplace may
only be used by products of Microsoft; its terms say so, and we keep to them. Nothing is asked in the network
unless the user searches, opens a page or installs.

**Whatever takes time is another process**, started by `omg-code` as itself with `--part NAME`: searching in files, the
registry, comparing long texts. Language servers, debug adapters, git and shells are processes anyway. A window that
waits for none of them is why typing stays quick, and what crashes there takes nothing along.

## Why not something else

- **Make the old one grow.** It was built around one language and a text that is a list of lines with one caret. Several
  carets, any number of pages beside each other, commands and conditions that others add, and texts of
  100 MB would have changed every file of it. What it did well (the debugger's page, git) was taken over.
- **Names and formats of our own.** They would be nicer in places. Every grammar, theme and `launch.json` would
  need a translator, and every user a manual.
- **A JavaScript engine in it**, for the code of extensions. The browser of this repository has one, but extensions
  call Node.js: files, sockets, native modules, threads. An editor that can run some extensions a little is worse than one that
  says which part works.
- **An extension host in the Node.js of the user**, a small script that gives a part of the `vscode` API over a pipe. Looked at in
  December 2026 by reading 45 archives of open-vsx.org, nothing of them was run. Of the 19 most used ones with code, 12 mainly start a
  language server or a debug adapter that is a program of its own: the editor starts these itself
  (`tools/code/ext/programs.omg` and the table in `tools/code/lang/table.omg`). 9 show pages of HTML, for which it would need a browser.
  Together 17 of them name 203 members of the API, and 104 of these are named by five or more, so a small part of it carries
  hardly any: ms-python.python names 156, golang.go 112, gitlens 101, rust-analyzer 94. The two that are content with little are
  EditorConfig (15) and Prettier (24). What these do, the editor does without them: it follows `.editorconfig`
  and starts Prettier and other formatters (`tools/code/ext/house.omg`, `formatters.omg`). Extensions of our own get
  [a protocol of pipes](../agents/extensions.md) that every language can speak.
- **The extensions that Microsoft makes for its own editor only** (Pylance, C/C++, Remote). Their licences allow
  them nowhere else.

## Consequences

- When VS Code changes, somebody has to look whether we want to follow. The lists of its commands, keys and settings that
  the tests use say from which version they are.
- Extensions are archives by strangers. They are unpacked by code that expects harm
  (`tools/code/ext/install.omg`), and nothing in them runs by itself.
- The names of settings and commands are a promise to users now, as they are there.
