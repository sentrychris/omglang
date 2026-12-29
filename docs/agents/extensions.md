# Extensions for OMG Code

An extension of [OMG Code](../../tools/code/README.md) is a folder with a `package.json`, as in
VS Code. What it *declares* there works without any code: colours, icons, grammars, languages,
snippets, keys, settings, commands in menus. For what it *does* it may bring a program, in OMG or
in any other language. This page is about that program.

The program runs in a process of its own and talks with the editor over its standard input and
output: [JSON-RPC 2.0](https://www.jsonrpc.org/specification) with a `Content-Length` before each
message, just as a language server does. In fact it *is* a language server that can do more:
everything in the
[Language Server Protocol 3.17](https://microsoft.github.io/language-server-protocol/specifications/lsp/3.17/specification/)
works for it (completion, hover, diagnostics, code actions, formatting ...), and there are more
methods for commands, views, the status bar, looks and questions. A program that crashes harms
nobody: what it had shown goes away, and it is started again.

[`examples/omg-code-extension/`](../../examples/omg-code-extension/README.md) is a whole one, and
[`tests/code/host_test.omg`](../../tests/code/host_test.omg) uses it.

## The shortest one

Two files and a copy of [`talk.omg`](../../examples/omg-code-extension/talk.omg) in one folder.
`package.json`:

```json
{
  "name": "hello", "displayName": "Hello", "publisher": "me", "version": "0.0.1",
  "engines": { "vscode": "*" },
  "omgCode": { "run": ["./hello.omg"] },
  "contributes": { "commands": [{ "command": "hello.greet", "title": "Greet Me", "category": "Hello" }] }
}
```

`hello.omg`:

<!-- omg: part -->
```omg
;;;omg
import "talk.omg" as talk

alloc me := talk.Extension()
me.command("hello.greet", proc(args) {
    alloc name := me.ask("editor/input", {prompt: "What is your name?"})
    if name != none { me.message("Hello, " + name) }
})
me.run()
```

Then `Ctrl+Shift+P`, "Install Extension from Location...", the folder, and
`Ctrl+Shift+P`, "Hello: Greet Me". After a change to the program: "Restart Extension Host".

## package.json

`omgCode.run` is the program and its arguments. Words that begin with `./` are files of the
extension. One that ends in `.omg` is run by `omg` (beside the editor, in `$OMG`, or on the
`PATH`); any other first word is looked for on the `PATH`. For a system that needs another one:

```json
"omgCode": { "run": ["python3", "./main.py"], "windows": ["py", "./main.py"], "macos": ["./main-mac"] }
```

It is started when something needs it, never before:

- one of its commands is run, one of its views is seen, a text of a language is opened that it declares;
- an event in `activationEvents` happens: `onLanguage:python`, `onView:id`, `onCommand:id`,
  `workspaceContains:**/*.toml`, `onStartupFinished`, `*`.

Before the first time the user is asked whether it may run, because it can do whatever they can. One
that was installed from its folder with "Install Extension from Location..." may.

`contributes` has the points of VS Code. For programs these matter most: `commands`, `menus`
(with `when`), `keybindings`, `configuration`, `viewsContainers`, `views`, `viewsWelcome`.
The view of a webview (`"type": "webview"`) is not possible.

## The first words

The editor sends `initialize`. In its `initializationOptions`:

| Key | What it is |
| --- | ---------- |
| `extension` | `{id, path, version}`: `path` is its folder |
| `why` | the event that started it |
| `storage` | `{folder, global, here}`: a folder for its files (make it when you need it), and what it asked to remember, everywhere and for the open folder |
| `language`, `dark` | the language of the user (`de`), and whether the colours are dark |

The answer says what it can do, as for a language server. The commands belong into
`executeCommandProvider`; those that are not in `package.json` can be run too, but are not in the
palette:

```json
{"capabilities": {"positionEncoding": "utf-32", "textDocumentSync": 1,
                  "executeCommandProvider": {"commands": ["hello.greet"]}, "hoverProvider": true}}
```

Places are `{line, character}`, from 0. What a character is, is agreed on here: `utf-8` bytes,
`utf-16` (when nothing is said) or `utf-32`, whole characters, which suits OMG and Python.
Whoever wants the texts says so with `textDocumentSync`, and gets `textDocument/didOpen`,
`didChange`, `didClose` and `didSave` for all open ones, whatever their language.

A command arrives as `workspace/executeCommand` `{command, arguments}`. A menu about files gives
`[uri, [all chosen]]`, the row of a view `[{view, item}, [all chosen]]`. What is answered goes to
whoever ran the command; an error is shown to the user.

## What the editor does for it

Questions get an answer; those with ○ may as well be sent as notices, without an `id`.

| Method | Parameters | Answer |
| ------ | ---------- | ------ |
| `editor/executeCommand` | `{command, arguments}`: any command of the editor or of another extension, by the names that VS Code has | what it returns, if JSON can say it |
| `editor/setContext` ○ | `{key, value}`, for `when` in menus and keys | |
| `editor/setState` ○ | `{key, value, scope: "global" or "here"}`: to be remembered | |
| `editor/setConfiguration` ○ | `{key, value, target: "user" or "workspace", language}` | |
| `editor/open` | `{uri, selection, column, preview, focus, show}`; `show: false` only reads it | `{uri, editor}` |
| `editor/openExternal` ○ | `{uri}`: a web page; the user is asked | |
| `editor/copy` ○ | `{text}` | |
| `editor/setLanguage` ○ | `{uri, language}` | |

### Asking the user

| Method | Parameters | Answer |
| ------ | ---------- | ------ |
| `window/showMessage` ○ | `{type, message}`: 1 error, 2 warning, 3 information | |
| `editor/showMessage` | `{type, message, detail, items: ["Yes", "No"], modal}` | the word, or `null` |
| `editor/pick` | `{items: [{label, description, detail, picked, buttons}], title, placeholder, many, matchOnDescription, matchOnDetail, value}`; `kind: -1` is a line between them | `[numbers of the items]`, or `null` |
| `editor/input` | `{prompt, value, placeholder, title, password, select: [from, to], validate}` | the text, or `null` |
| `editor/dialog` | `{kind: "open", "folder" or "save", title, folder, name, many, kinds: [["Pictures", [".png"]]]}` | `[uris]`, or `null` |

With `validate: true` and an `id` the editor asks `editor/validateInput` `{id, value}` after each
change, and shows what comes back. A list with an `id` can change while it is open:
`editor/updatePick` `{id, items, busy, value, title, placeholder, says, wrong, close}`; the program
hears `editor/didChangePick` `{id, value}` or `{id, active}`, `editor/didPressPickButton`
`{id, item, button}` and, with `stays: true`, `editor/didAcceptPick` `{id, items}`.

### Status bar, output, work that goes on

`editor/status` ○ `{id, text, tip, command, side: "left" or "right", priority, color, background}`.
`text` may have icons in it, `"$(check) 3"`, and no text takes the entry away.

`editor/output` ○ `{text, channel, do}`: a line for the view Output. `do` is `"clear"`, `"replace"`
or `"show"`.

`$/progress` with a `token` of its own shows work: `{kind: "begin", title, message, percentage}`,
`"report"`, `"end"`, in the status bar or, with `where: "notification"`, in the corner. With
`cancellable: true` there is a button, which sends `window/workDoneProgress/cancel`.

### Texts

The editor tells of `editor/didChangeEditors` `{active, editors: [{id, uri, column, selections, first,
last, tabSize, insertSpaces}]}`: all that are open side by side, what is chosen in them, and which
lines can be seen. The methods here take `editor` (its `id`) or `uri`; without either it is the one in use.

| Method | Parameters |
| ------ | ---------- |
| `editor/edit` | `{edits: [{range, newText}], version, join}`: one step for Undo. The answer is `{applied}`; with `version` it is refused when the text is another by now |
| `editor/snippet` | `{snippet, ranges}` |
| `editor/select` ○ | `{selections: [range, ...]}` |
| `editor/reveal` ○ | `{range, how}`: 0 as little as possible, 1 into the middle, 2 into the middle if it cannot be seen, 3 to the top |
| `editor/look` ○ | `{id, look}`: how marked text looks. Without `look` it is forgotten, and with it all that has it |
| `editor/decorate` ○ | `{look, ranges: [{range, tip, look}]}`: where it is now, in place of where it was |

A look has the names of VS Code's decorations: `color`, `backgroundColor`, `border`,
`textDecoration`, `fontStyle`, `fontWeight`, `opacity`, `isWholeLine`, `overviewRulerColor`,
`gutterIconPath`, `before` and `after` with `contentText`, and `dark` and `light` for what differs.
A colour is one of CSS, or `{"id": "editorWarning.foreground"}` for one of the theme.

To change several files, or one that is not open: `workspace/applyEdit` of the protocol.

### Views

A view is declared in `package.json` and filled by the program:

1. `views/register` `{view, message, title, many, badge: {value, tooltip}}`: here I am.
2. The editor asks `views/children` `{view, item}` for the rows below `item`, or for the first ones
   when it is `null`. A row:
   `{id, label, description, tooltip, icon, iconColor, collapsible, command: {command, arguments}, contextValue, checked}`.
   The `id` tells it from all others of the view, and an open row stays open by it. `collapsible` is
   0 for a leaf, 1 for closed, 2 for open. `contextValue` is `viewItem` in the `when` of menus;
   those in the group `inline` are buttons in the row.
3. `views/changed` ○ `{view, item}`: the rows below it are others now; `item` `null` for all.

Also `views/update` ○ (as `register`), `views/reveal` ○ `{view, item, parents, select, focus, open}` and
`views/unregister` ○. The editor tells of `views/didSelect` `{view, items}`, `views/didFold`
`{view, item, open}` and `views/didCheck` `{view, item, checked}`.

An `icon` is the name of one of [VS Code's icons](https://microsoft.github.io/vscode-codicons/dist/codicon.html)
or a picture in the folder of the extension.

## talk.omg

It does the reading and writing, so that a program in OMG is only what it does:

| Call | What it does |
| ---- | ------------ |
| `command(id, fn)` | `fn(args)` runs, and what it returns is the answer |
| `view(id, {children: fn})` | `fn(item)` gives the rows; `renew(id, item)` says that they are others |
| `offer(name, options, method, fn)` | an ability of language servers: `offer("hoverProvider", true, "textDocument/hover", fn)` |
| `on(method, fn)` | a notice of the editor; `on("changed", fn)` gets the URI of a text that changed |
| `on_start(fn)` | when the editor is there |
| `ask(method, params)` | asks, and waits for the answer. Meanwhile everything else goes on. Raises when it is refused |
| `tell(method, params)` | does not wait |
| `message(text)`, `log(text)` | for the user, for the view Output |
| `get(key, other)`, `set(key, value)` | remembered; with `true` at the end for this folder only |
| `texts`, `folders`, `start` | the open texts by their URIs, the open folders, the first words |

`talk.path_of(uri)` and `talk.uri_of(path)` go between the two names of a file. Never `emit`
anything: the editor would read it. A long loop should call `me.step(0)` now and then, which does
what has come in.

## Finding out what is wrong

- "Show Running Extensions" lists the programs and their processes.
- What a program writes to stderr is in the view Output, under its name; so is the traceback of an
  OMG program that breaks.
- The setting `me.hello.trace.server` (publisher, name) set to `"verbose"` shows every message there.
- One that has died five times in three minutes is left alone until somebody presses "Restart".

## Shipping it

A `.vsix` is a ZIP with all of it in a folder `extension/`:

```sh
mkdir extension && cp package.json README.md hello.omg talk.omg extension/
zip -r hello-0.0.1.vsix extension
```

"Install from VSIX..." installs it. For [open-vsx.org](https://open-vsx.org) and VS Code's
own `vsce` it is an extension like any other; `omgCode` means nothing to VS Code itself.
