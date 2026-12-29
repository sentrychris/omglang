# OMG for VS Code

Everything for writing [OMG](https://versyx.digital/omglang/) in VS Code:
colouring that knows what each name is, documentation on hover, completion,
go to definition, rename, formatting, and the compiler's own errors as you
type. It needs nothing installed: the language server is part of the
extension, and it understands OMG by itself.

![An OMG file in the OMG Dark theme, with the hover for has_key open](images/preview-dark.png)

<sub>The pictures on this page are drawn by `scripts/preview.mjs` from the
extension's own grammar, themes and language server, so they change when
those do. The frame around the code is only an illustration.</sub>

## What you get

### Documentation on hover

Point at anything and it explains itself.

- **Builtins**: all of them, each with its signature, what every parameter is,
  what comes back, which errors it raises, and an example. The examples are
  run through `omg` by the test suite, so the output shown is the real
  output.
- **Keywords and operators**: what `alloc`, `loop`, `facts`, `:=`, `//` and
  the rest do, with the rules that catch people out (no block scope, `for`
  walks lists and strings but not dicts, which values count as false).
- **Your own code**: a proc shows its signature and the comment above it.
  `# @param name ...` and `# @return ...` lines are picked out. A variable
  shows where it was declared and what it holds; an imported module lists
  what it exports; a dict entry shows its value.
- **Numbers**: an integer literal in decimal, hex and binary.

### Completion and signature help

- After a dot: the procs and variables of an imported module, or the keys
  of a dict, including a dict returned by a proc in another file.
- Everywhere else: what fits. Statement keywords at the start of a line,
  only values inside an expression, `as` after an import path, `in` after
  `for x`, file names inside an import string, and nothing at all when you
  are naming a new variable.
- Inside a call: the parameters, with the one you are typing marked, for
  builtins and for your own procs.

### Problems, as you type

Syntax errors appear with the same message and on the same line as
`omg` would report them, and more than one at a time. The test suite checks
this by breaking real files in thousands of ways and comparing the two.

It also reports what the compiler would only tell you at run time, or
never:

| | |
|---|---|
| Wrong number of arguments | to a method, or through a value |
| A name that does not exist | with a "did you mean" and a quick fix |
| Assigning without `alloc` | with a quick fix that adds it |
| `alloc` of the same name twice | with a quick fix that turns it into an assignment |
| A proc named `raise` or `panic` | calls would raise an error, never run your proc |
| `return`, `break`, `continue` in the wrong place | |
| Imports that cannot be found, or import each other in a circle | |
| Writing to an imported module, or reading something it does not export | |
| Words from other languages (`while`, `def`, `null`, ...) | with the OMG way to say it |
| Values that cannot work: `"a" - 1`, a call of a number, an argument that is not of the type written there | a moment after you stop typing |
| Unused variables, parameters and imports; code after a `return` | faded, not underlined |
| Something of a module that will go away ("Outdated since ...") | struck through, with a quick fix where only the name changes |

![The same file in OMG Light with two mistakes and the problems reported for them](images/preview-light.png)

### Getting around

- **Go to definition** and **find all references**, across files and into
  dict literals. Ctrl+click an import path to open the file.
- **Rename** a proc, variable, parameter or dict key everywhere it is
  used, in every file that imports it. A rename that would collide with
  another name is refused.
- **Outline**, breadcrumbs and workspace symbol search (Ctrl+T).
- **Folding** for blocks, comment runs and import groups.

### Colour

- A TextMate grammar for the whole language: floats and binary literals,
  `//`, every escape, dict keys, properties and method calls, doc tags in
  comments. Things OMG does not have (`=`, `'single quotes'`, `&&`, `!`,
  `0xff`) are marked as you type them.
- **Semantic highlighting** on top: parameters, locals, globals, constants,
  modules, builtins and dict keys each get their own colour, which a
  grammar alone cannot tell apart.
- Two themes, **OMG Dark** and **OMG Light**, in the colours of the
  [web playground](https://versyx.digital/omglang/playground/). Pick one
  with *Preferences: Color Theme*. The highlighting works in any theme.
- OMG code inside Markdown is highlighted too: start a fence with
  <code>```omg</code>.
- File icons for `.omg` and `.omgb`.

### Running code

These need the `omg` binary. The extension looks for `bin/omg` in the
workspace (the layout of the OMG repository) and then on your `PATH`; set
`omg.path` if it lives somewhere else.

| Command | |
|---|---|
| **OMG: Run File** | Ctrl+F5, or the ▷ button at the top of the editor |
| **OMG: Debug File** | F5, see below |
| **OMG: Build Native Executable** | for this machine, Linux, Windows, macOS, or through C |
| **OMG: Show Bytecode** | the disassembly, in a tab beside the source |
| **OMG: Open REPL** | |
| **OMG: Restart Language Server** | |

What `omg` says when a program does not compile, or ends with an error, is
among the problems too, at its line and column. A task of your own gets that
with `"problemMatcher": ["$omg", "$omg-traceback"]`. `$omg-traceback-built` is
for programs that were built, which show no source, and `$omg-check` for
`omg --check`.

### Debugging

Click beside a line number, or press F9, and start with **F5** (or **OMG:
Debug File**). The program stops there, and you see its variables, change
them, step over, into and out of procs, and type expressions into the Debug
Console. Breakpoints can have a condition, a count, or a text to print. When
nothing catches an error, the program stops where that happens, with all
variables still there. No `launch.json` is needed. With one:

```json
{
    "type": "omg",
    "request": "launch",
    "name": "Shop with two arguments",
    "program": "${workspaceFolder}/shop.omg",
    "args": ["first", "second"],
    "stopOnEntry": true
}
```

| | |
|---|---|
| `program`, `args`, `cwd`, `env` | As usual. It starts in its own folder, and with the arguments of `omg.run.args`, if nothing else is said. |
| `stopOnEntry` | Stand before the first line. |
| `console` | `integratedTerminal` (as it is without this), `externalTerminal`, or `internalConsole`, the Debug Console, where the program cannot read what is typed. |
| `library` | A step also goes into the standard library. |
| `vm` | The interpreter runs the program, also where machine code would do (see below). |
| `output` | Where the built program goes, for one that looks for files beside itself. |

`"request": "attach"` with `"processId": "${command:pickProcess}"` takes hold
of a program that runs already and was built with `omg --build --steps`.

The debugger is `omg-debug`, a program that belongs to OMG. The extension
looks for it beside `omg`, then for its source in the repository that `omg`
lies in, then on your `PATH`; `omg.debug.path` names another one. On Linux on
x86-64 the program runs as machine code. On Windows, macOS and ARM the
interpreter of OMG runs it: the same stops, but slower where it only computes,
and it cannot take hold of a program that runs already. `"vm": true` asks for
that on Linux, too, where it is the faster way for a condition that is worked out
a million times
([more](https://github.com/sentrychris/omglang/blob/main/tools/debugger/README.md)).

### And the small things

- **Format Document**: writes the one style that OMG has, as `omg --fmt` does:
  indentation, spaces and empty lines, also for some lines only. Where a line ends
  stays as it is, and so does a file with a syntax error.
- Snippets for every statement (`proc`, `if`, `ifelse`, `loop`, `for`,
  `try`, `import`, `main`, ...).
- Typing `/**` and Enter continues a comment block; brackets and quotes
  close themselves.

## Settings

| Setting | Default | |
|---|---|---|
| `omg.path` | empty | Where the `omg` binary is. Empty means look in the workspace, then on `PATH`. |
| `omg.run.args` | `[]` | Arguments for **OMG: Run File**, and for **Debug File** without a `launch.json`. |
| `omg.debug.path` | empty | Where `omg-debug` is. Empty means look beside `omg`, for its source in the repository of `omg`, then on `PATH`. |
| `omg.server.path` | empty | An `omg-lsp` built for your computer, in place of the server in the extension. It is the same program; a built one needs a third of the memory. |
| `omg.diagnostics.enabled` | `true` | Check files as you type. |
| `omg.diagnostics.unused` | `true` | Fade unused names and unreachable code. |
| `omg.diagnostics.undefinedNames` | `true` | Warn about names that are not defined. |
| `omg.diagnostics.kinds` | `true` | Look at which kinds of values meet, and report what cannot work. |
| `omg.trace.server` | `off` | Log the traffic with the language server. |

## Install

The extension is not on the marketplace. Build the `.vsix` from this
folder and install it:

```sh
cd vscode
npm install
npm run package
code --install-extension omg-language-support.vsix --force
```

Then reload the window. Every push to `main` also builds the `.vsix` in
CI; it is attached to the run of the *VS Code extension* job.

## Working on it

```
vscode/
├── package.json                 the manifest: languages, grammars, themes, commands, settings
├── language-configuration.json  brackets, comments, indentation
├── syntaxes/                    the TextMate grammar, and the one for Markdown fences
├── themes/                      OMG Dark and OMG Light (generated by scripts/themes.mjs)
├── snippets/  icons/  images/
├── client/src/
│   ├── extension.ts             starts the server; the run, build and REPL commands
│   ├── debugger.ts              starts omg-debug, and what a configuration leaves out
│   └── find.ts                  where omg and omg-debug are
├── server/src/host.ts           runs the language server in Node
├── test/                        see below
├── sample/                      the small project in the pictures above
└── scripts/                     build (esbuild), themes, the pictures, a grammar token dump
```

| | |
|---|---|
| `npm run build` | compile the language server with `bin/omg`, and bundle it all into `out/` |
| `npm run watch` | the same, on every change |
| `npm test` | type-check, then run the tests |
| `npm run package` | build the `.vsix` |
| `npm run try` | use that in a real VS Code, by keys and by what is on the screen (Linux; downloads VS Code) |
| `npm run themes` | regenerate both themes from `scripts/themes.mjs` |
| `node scripts/tokens.mjs file.omg` | print the scopes the grammar gives each token |
| `node scripts/preview.mjs` | redraw the pictures in this README |

To try a change, open this folder in VS Code and press F5: a second window
opens with the extension loaded from source.

### The language server

It is [`tools/lsp`](../tools/lsp/README.md), written in OMG, the same for every
editor. The build compiles it to JavaScript (`out/omg-lsp.js`) with the `omg`
in `bin/`, or the one that the variable `OMG` names, and puts a copy of the
standard library beside it for computers without `omg`. So everything about the
language is changed there, in one place, and tested by `tests/run.sh lsp`.

What the extension knows about the language by itself is in `syntaxes/`: the
colours. The suite `lsp` checks that the grammar has all builtins, and
`npm test` that no program of the repository gets a token marked as wrong. That
runs the tests of `tests/lsp` against the server in `out/`, too.

## Credits

The themes use the [Catppuccin](https://catppuccin.com) Mocha and Latte
palettes (MIT).
