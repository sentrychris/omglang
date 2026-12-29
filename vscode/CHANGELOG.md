# Changelog

## 0.5.0

- **A debugger.** F5 on an OMG file: breakpoints, also with conditions,
  steps, variables, expressions in the Debug Console, and a stop where an
  error happens that nothing catches. It needs `omg-debug`, which belongs to
  OMG. On Linux on x86-64 the program runs as machine code, on Windows, macOS
  and ARM in the interpreter of OMG, which is slower.
- **Another language server**, the one that OMG has for all editors, written
  in OMG. The extension carries it and still needs nothing installed.
  - Several syntax errors at once, each with its place.
  - Values that cannot work with what is done to them, as in `"a" - 1`. The
    setting `omg.diagnostics.kinds` turns it off.
  - It knows more members, uses and types, and completes `else`, `except` and
    the like only where they can stand.
  - Six times as fast on a file of 10,000 lines, in a twentieth of the memory.
  - `omg.server.path` names one that was built for your computer.
  - **Format Document** gives what `omg-fmt` gives. Lines that were aligned by
    hand under an open bracket get the usual indentation.
- **Build Native Executable** offers Linux on ARM and macOS.
- An error that ends a program run with **Run File** is among the problems, at
  its line and column. So are all the syntax errors that `omg` finds, not only
  the first. For tasks of your own there are the problem matchers `$omg`,
  `$omg-traceback`, `$omg-traceback-built` (a program that was built shows no
  source) and `$omg-check` (`omg --check`).
- Colours and snippets for `defer` and `type NAME := ...`, and colours for types
  of procs (`proc(Int): Bool`), in brackets, in patterns, loops and
  comprehensions.

## 0.4.0

- Types behind names, parameters and results (`proc add(a: Int): Int`) are
  read, coloured and shown in hovers and signature help. A class in a type
  is found by go to definition, references and rename, and completion
  knows the members of what a type names.
- Errors with kinds: `except err: KeyError | IndexError`, more than one
  `except` behind a `try`, `raise("ConfigError", text)` and `raise()`. The
  kinds are coloured and completed.

## 0.3.0

A rewrite.

**Language server**

- Built on a port of the compiler's lexer and parser, so syntax errors
  appear as you type with the compiler's message, on the compiler's line.
- Hover documentation for every builtin (signature, parameters, result,
  errors, a tested example), every keyword and operator, and your own
  procs, variables, modules and dict entries, including the comment
  written above a declaration.
- Completion that fits the cursor: module and dict members after a dot,
  import paths, keywords only where they are allowed.
- Signature help for builtins and for your own procs.
- Go to definition, find references and rename across files.
- Checks for what the compiler leaves to run time: wrong argument counts,
  undefined names, assignment without `alloc`, procs hidden by builtins,
  broken imports, and more, several with quick fixes.
- Semantic highlighting, outline, workspace symbols, folding, clickable
  import paths, and a formatter for indentation.

**Editor**

- New grammar. Fixes: floats, exponents and `//` were not recognised; the
  first name of any `a.b` was coloured as a module; slices such as
  `xs[a:b]` could not be told from dict keys; `\'` was not an escape;
  builtins added since 0.2 were missing, and a builtin's name was coloured
  as one even as a variable or after a dot; block comments were toggled
  with `/** */`.
- OMG Dark and OMG Light themes.
- OMG highlighting inside Markdown code fences.
- Commands: Run File (Ctrl+F5), Build Native Executable, Show Bytecode,
  Open REPL, Restart Language Server.
- Snippets.
- New file icons. They are now the language's own icons, which every file
  icon theme falls back to; the separate "OMG Icons" icon theme is gone,
  since choosing it hid the icons of every other file type.

**Packaging**

- One `package.json`; the client and server are bundled with esbuild, so
  the `.vsix` carries two JavaScript files and no `node_modules`.
- A test suite that holds the extension to the compiler (`npm test`).

## 0.2.0

- Language server in TypeScript (completion, hover, go to definition for
  the open file), replacing the Python one.
