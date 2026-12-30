# How OMG Code is put together

For who changes the editor, people and agents alike. How to use it: [README.md](README.md). Why it was
written anew: [ADR 112](../../docs/adr/0112-a-code-editor-like-vs-code.md).

**The measure is VS Code.** Whoever knows it should find everything where they expect it: the same
names of commands, settings, conditions (`when`), theme colours and icons, the same keys, the same
files (`settings.json`, `keybindings.json`, `.vscode/tasks.json`, `launch.json`, `extensions`), and what a
command does to a text is byte for byte the same. In doubt, look at what VS Code does and do that. It has
its own name and its own drawings.

Everything is pure OMG: no JavaScript engine, no library in C. External programs are used where VS Code uses
them too: git, language servers, debug adapters, shells. ripgrep is not: search is our own.

## The parts

| Folder | What | Who fills it |
| --- | --- | --- |
| `base/` | events, paths and URIs, JSON with comments, fuzzy search, globs, child processes, watching files | text |
| `text/` | the text engine: `buffer.omg` (lines in chunks), `model.omg` (edits, undo, marks), words, finding, character sets, comparing (`diff.omg`, `apart.omg` without waiting), merging (`merge.omg`) | text |
| `disk/` | between a text and the disk: settings `files.*`, character sets, read-only files, conflicts, auto save, what is unsaved after a crash, local history, file operations with undo, changes by others | text |
| `grammar/` | TextMate grammars and their regular expressions, themes, colours of lines, brackets, language configuration | grammar |
| `share/` | data: grammars, themes, snippets of languages, icon themes, each with its licence | grammar |
| `editor/` | the widget: `editor.omg` (view), `actions*.omg` (commands), find widget, suggestions, hovers | view, commands, languages |
| `work/` | the window: workbench, layout, groups, views, settings, keys, menus, notifications | window, files |
| `lang/` | language servers and all that they know | languages |
| `git/` | source control, the diff editor, merging | git |
| `debug/`, `term/`, `tasks/` | debugger, terminal, tasks | debug |
| `search/` | search in files, quick open, symbols | search |
| `ext/` | extensions | extensions |
| `windows/`, `cli.omg` | several windows, what was open, the command line | extensions |

`code.omg` is the program, `app.omg` puts the parts together. A part is a module with `proc start(wb)`, one line in
`PARTS` in `app.omg`; it adds its commands, keys, menus, views, settings, status entries. It never reaches into another
part: it uses the services below, or a command by its id.

## Places

- Texts are UTF-8, `Bytes` everywhere. A **place** is `[line, column]`, both from 0, the column in bytes. A **range** is
  `[line, column, line, column]`, the end not in it. A **selection** is `[anchor line, anchor column, caret line, caret column]`.
- "\n" between lines inside; `model.eol` says what the file has.
- UTF-16 (language servers, debug adapters) and columns on the screen (tabs, wide letters) are worked out at the edges only.
- A document is named by its URI (`base/uri.omg`), a file on the disk by its clean path (`uris.clean`).

## Services: the fields of the workbench `wb`

The head of each file says how it is used. In short:

- `commands` (`work/commands.omg`): `add(id, {title, category, run, when, icon})`, `run(id, args)`. **Everything that a user can do
  is a command.** An error in one becomes a notification; with `OMG_CODE_STRICT=1` (tests) it ends the program.
- `context`: `set(name, value)`, `holds(when)`. A widget says what is so while it has the keyboard in its field `context`, a dict.
- `keys`: `add("ctrl+k ctrl+s", id, when, args)`, `label(id)`. A widget with `keeps_key(command, name, held, chord)` has the first word: a terminal gives
  most keys to its program.
- `settings`: `define(id, {type, default, description, enum, ...})` as in an extension's `contributes.configuration`, `get(id)`,
  `get_for(id, language)`, `set(id, value, layer, language)`, `on_change` with `e.affects(id)`. Define a setting before it is read; read it when it is
  used, or follow `on_change`.
  All that is defined is in the settings page by itself, in VS Code's groups (`settings_model.omg`): `scope: "application"` for what is not
  taken from a folder, `"language-overridable"` for what can stand in `"[python]"`, `section` for the group of what VS Code does not have. In a
  description, `` `#editor.fontSize#` `` is a link. `inspect(id, language)` says which file a value comes from.
- Widgets for pages: `tool.Tool` (an icon to push), `tool.Push` (a button), `tool.Box` (on or off), `choose.Choose` (one of several, with a
  description for each), `prose.Prose` (short Markdown with links), `input.Input`. A widget with `copy_text()` is what Copy copies.
- `menus`: `add(menu, {command, group, when})`, menus named as in VS Code. In "view/title" also `label: proc() -> {text, icon, ink, tip, run}` (a button with
  words), `items` (a button that opens a menu), `small` (a narrow one, for the arrow beside "+"), `shown: proc() -> Bool`.
- `views`: `add_container`, `add`, `show(id, focus)`, `badge(container, n, tip)`.
- `editors` (`work/groups.omg`): `open(uri or Page, {preview, side, selection, focus, group})`, `register(kind, ...)`, `active`, `editor()`, `on_active`.
- `files` (`work/files.omg`): `open(uri)` -> model, `save`, `savers`, `readers`, `on_open`, `on_save`, `on_close`. `files.operations.operate(steps, how, fn)`
  creates, moves, copies and deletes with undo; `history` has the old versions, `backups` what is not saved.
- `files.on_disk`: files have changed, `{created: [path], changed: [path], deleted: [path]}`, through us or through others: `omg-code --part watch`
  (`base/watch.omg`, `disk/watching.omg`) watches the open folders without what `files.watcherExclude` leaves out. Of a deleted folder only the folder
  is told. At most 500 paths at a time; with `lost: true` it was too much to tell, `changed` has the open folders, and all can be different. Who writes a
  file without `files.save` or `files.operations` need not say so: the watcher does, a moment later.
- `languages`: which language a file is in, its configuration, and providers (below).
- `schemas` (`work/schemas.omg`): `add({uri, files: ["/.vscode/x.json"], schema or proc() -> schema, names, values})`: suggestions, explanations and problems for a kind of JSON file. Settings
  and commands are in the schemas of settings.json and keybindings.json by themselves; a command says what its `args` are with `args_schema`.
- `markers`: problems. `output.channel(name)`: logs.
- `status.add({id, name, text, tip, command, side, priority, kind})` -> entry with `update({...})` and `remove()`; `text` may have icons, also turning ones (`$(sync~spin)`); `status.message(text, ms)` -> what ends it.
- `notify.info/warn/error(text, actions)`, `notify.tell({kind, text, source, actions, more, once, sticky, silent})` with all that VS Code's have. What takes time: `progress.begin({place: "notification" | "window" | id of a view, title, stop})` -> `report({text, add})`, `done()`.
- `quick.pick/input/wizard/add` (its head lists all options). `ask(text, detail, [buttons], fn)`: a question that has to be answered. `storage`, `storage.of_folder`.
- `layout.float(widget, fn)`: a widget over the rest. `win.after(ms, fn)`, `win.every`, `win.hear(handle, fn)`. `wb.editor()`: the editor that has the
  keyboard. `wb.new_editor(options)`: one more, for a diff, a peek, an input with colours.
- `terminals` (`term/terminals.omg`): `create({name, argv or profile, dir, env, location: "panel", "editor" or "hidden", stays, before, on_end, on_data, focus})`
  gives a terminal with `send(text, enter)`, `kill()`, `show(focus)`, `view.screen` (its text), `marks` (its commands, their codes and output).
  `tasks/variables.omg` puts values for `${file}`, `${workspaceFolder}`, `${config:...}`, `${input:...}` and so on: `now(wb, text, how)`, `ask(wb, value, how, fn)`.
- `tasks` (`tasks/tasks.omg`): `all(fn)`, `find("build", folder, fn)`, `run(task, {}, proc(r) { r.code, r.problems, r.worst })`, `runs`, `terminate(run, fn)`,
  `provide({type, title, names, list, resolve})` for tasks of another kind (`tasks/detect.omg`), `on_change`, `on_ended`, `matchers` (what finds problems in output).
- `wb.quit_asks`: procs that say what to ask before the window closes. `Page.question(n)`: the same for a tab when that is not about saving.
- `wb.folders`: the open folders; `set_folders(list)`, `on_folders`. `wb.on_start`: the window is there. `wb.on_quit`; `wb.on_stay`: the user did
  not want to go after all.
- What the project says about a text (`.editorconfig`, ext/house.omg) is in `model.wishes`, by the names of the settings that it takes the place of:
  who asks `files.eol`, `files.encoding`, `files.trimTrailingWhitespace` or `files.insertFinalNewline` for a text looks there first. `indent.sizes(e)`
  does so for the indentation. Programs that format (Prettier, Black ...) are in ext/formatters.omg.
- `wb.windows` (windows/windows.omg): `open({folders, files: [{uri, selection}]}, {new, here})`, `another(what)`, `recent.add("files", path)`. Each
  window is a program of its own. Another folder in this window is another beginning of the program, so `wb.folders[0]` never changes: keep what
  belongs to a folder in `wb.storage.of_folder`, and pages say what they need to come back in `state()` and `restore()`.

Shared widgets: `work/tree.omg` (every list and tree), `work/input.omg` (every field), `work/tool.omg` (small buttons with an icon, the line for work that goes on), `work/look.omg` (colours `look.c["..."]`, `look.sign` for icons, by any name that VS Code has, fonts), `../ui`.

## The editor widget (`editor/editor.omg`)

What others rely on. The owner may change all else.

```
set_model(m)  model  selections  set_selections(list, reason)  caret()
edit(edits, after, join)      type_in(text)      undo()  redo()
show_place(place, "near" | "center" | "center-if-far" | "top")   reveal_caret()   spot_of(place) -> [x, y, w, h]   place_at(x, y)
seen() -> [first line, last line]        row_h()      font()     options (the settings "editor.*" without that beginning)
context        services        state() restore(state)
zones.add({line | above, rows | height, widget | paint, order, full}) -> a gap with remove(), update()      below or above a line: peek, lenses, diffs, comments (gaps.omg)
overlays.add(widget, proc(editor) -> [x, y, w, h] or none, {outside})  overlays.remove(widget)             hover, suggestions, find (gaps.omg)
folds.set(ranges)  toggle(line)  change(lines, closed)  closed()  at(line)      hidden(owner, ranges)      (folds.omg)
set_options({lineNumbers: "off"})          options for this editor only
decorate(owner, list)                      looks for this editor only       marks_at(place)
next_row(place, by, left) -> [line, column, left]    row_start(place)  row_end(place)  page_rows()  block(...)     rows of the screen: broken and folded lines
on_cursor {editor, reason}   on_scroll   on_model   on_focus   on_blur   on_type text   on_hover {place, part, mark, x, y ...} or none   on_click the same with {button, clicks, held}: set `taken` and nothing else happens (mouse.omg)
```

**Looks of text**: `model.decorate(owner, [{range, style, grows}])`. A `style` is a dict: `{color, background, border, underline: "wavy" | "line" | "dotted" | "double", underline_color,
bold, italic, strike, fade (0 to 1), whole_line, before: text, after: text, after_color, gutter: icon name, gutter_color, ruler: colour, minimap: colour, tip, class}`; colours are
names of theme colours or 0xAARRGGBB. All keys, and names for the usual ones ("error", "find match", ...): `editor/marks.omg`.

**Colours of a line**: `model.tokens.line(i)` -> a flat list `[end column, colour index, flags, end column, ...]` (flags: 1 italic, 2 bold, 4 underline, 8 strike), made by `grammar/tokens.omg`; the view asks only for the lines it
draws. The colours are `model.tokens.palette[colour index]`, 0xAARRGGBB, where 0 is the foreground of the editor. Until a line is known, the list is empty and the text has the colour `editor.foreground`; `tokens.on_change` says which lines have become known, [first, last], or none for all.
When `model.tokens` becomes another object, fire `model.on_state` with "tokens". `model.tokens.kind_at(place)` -> "code", "comment", "string" or "regex", for
brackets, comments, suggestions.

## Languages

`wb.languages.provide(kind, selector, {ask: proc(model, how, give) -> a proc that stops it, or none})`. `give(none)` when there is nothing. Kinds, `how`, what is given:

| Kind | `how` | Given |
| --- | --- | --- |
| `completion` | `{at, trigger, kind}` | `{items: [{label, detail, description, kind, insert, snippet, range, filter, sort, preselect, commit, edits, command, docs, deprecated, data}], partial}`; `resolve(item, give)` in the provider |
| `hover` | `{at}` | `{text: Markdown, range}` |
| `signature` | `{at, trigger}` | `{signatures: [{label, docs, params: [{label: [from, to], docs}]}], active, param}` |
| `definition`, `declaration`, `type_definition`, `implementation`, `references` | `{at, declaration}` | `[{uri, range, target}]` |
| `highlight` | `{at}` | `[{range, kind: "read", "write", "text"}]` |
| `symbols` | `{}` | `[{name, detail, kind, range, selection, kids, deprecated}]` |
| `workspace_symbols` | `{query}`, model none | `[{name, detail, kind, uri, range}]` |
| `actions` | `{range, only, problems}` | `[{title, kind, preferred, edit, command, args, disabled}]`; `resolve` |
| `lens` | `{}` | `[{range, title, command, args}]`; `resolve` |
| `format`, `format_range`, `format_type` | `{range, at, typed, tab_size, spaces}` | `[{range, text}]` |
| `rename` | `{at, name}` | a workspace edit; `prepare(model, at, give)` -> `{range, text}` |
| `links` | `{}` | `[{range, target, tip}]` |
| `colors` | `{}` | `[{range, color: 0xAARRGGBB, forms}]` |
| `folding` | `{}` | `[{from, to, kind}]`, lines |
| `selection` | `{at}` | ranges, the smallest first |
| `semantic` | `{range}` | `[{range, type, modifiers}]` |
| `inlay` | `{range}` | `[{at, text, kind, tip, before, after}]` |
| `calls`, `types` | `{at}` or `{item, way}` | items `{name, detail, kind, uri, range, selection, data}` |
| `linked` | `{at}` | ranges that are changed together |
| `inline` | `{at}` | `[{text, range}]`: grey text to take with Tab |

A **workspace edit** is `{changes: [{uri, edits: [{range, text}]} | {create | delete | rename, to}]}`; `wb.commands.run("_applyEdit", edit)` carries it out, one undo step for each text.

## Processes

The window never waits. What can take longer than a few milliseconds runs in another process (`base/run.omg`: start, talk in lines or in `Content-Length` messages, stop, with `wb.win.hear`) or in
slices from `win.after(0, ...)`. A big job of our own (search, watching, comparing) is the same program started again with a hidden word: `omg-code --part search`.

## Rules

- Read `AGENTS.md`, `docs/agents/language.md` and `docs/agents/pitfalls.md`. Traps met here: names of methods of `core.Widget` (`moved`, `parts`, `take`, `add`, `show`, `state`, `press`, `value`, `label`,
  `changed`, `focus`, `reveal`) are taken: a class that extends it and uses one for something else breaks when the pointer moves. `has_key(widget, "parts")` is true for methods. `is`, `in`, `return`, `match`, `type` and other keywords cannot
  be names of fields after a dot. A variable that was given a type keeps it in all of the proc.
- Comments, names and texts are plain English, as in the rest of the repository: say what a thing is for, not how clever it is. Titles of commands are VS Code's.
- No placeholders: what is there works, and what does not work is not there. What is missing is written down in `README.md`, "What is missing".
- Nothing slows down typing. A key in a file of 100,000 lines: under 8 ms until it is drawn.
- Every part has a file of tests, `tests/code/PART_test.omg`, which `tests/code.sh` finds by itself. It uses the editor as somebody would, through `tests/code/user.omg`, and
  compares with the real thing wherever there is one (VS Code, git, a language server).
- Works on Linux, Windows, macOS and OMG OS: paths through `std/path` and `base/uri.omg`, processes through `base/run.omg`.
