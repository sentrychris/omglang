# The code editor (`omg-code`, tools/code), as it stood on 30 December 2026, 03:00 UTC

Item G73, ADR 112. An editor in OMG that works as VS Code does: same commands, keys, settings and files, and extensions as far as they
declare things. **It is not finished: texts have no syntax colours yet, and there is no debugger in it.** Work was stopped in the middle.

## Where the work is

| What | Where |
| ---- | ----- |
| All of it | branch `claude/project-thread-npzmbu`, 98 commits, no pull request |
| Its base | 3f48f1f66, an older head of `claude/project-thread-abcpic` (pull request 218) |
| How to use it, how it is put together, why | `tools/code/README.md`, `tools/code/DESIGN.md`, `docs/adr/0112-a-code-editor-like-vs-code.md` |
| Extensions of one's own | `docs/agents/extensions.md`, `examples/omg-code-extension` |
| The main window in parts, half done, does not build | `docs/handoff/code-editor-window.patch` on the branch |

`git rebase --onto origin/claude/project-thread-abcpic 3f48f1f66` puts it on 218. Files taken as a whole, one of them meets a change there:
`docs/agents/releasing.md` (seen at bd1f8f538). Nothing was rebased or tried on it. Without 218 below it the branch does not fit main.

**Before you merge it:** the branch takes the smaller editor away (`tools/apps/code`), and that one has colours and a debugger. Merge
when the new one has both, or bring `tools/apps/code` and its tests back beside it until then.

## Design in short

- `app.omg` lists the parts. Each has `proc start(wb)` and adds commands, settings, views and providers to the services of the window
  (`wb.commands`, `wb.settings`, `wb.files`, `wb.editors`, `wb.languages`, ...). DESIGN.md has the contract of each.
- Texts are UTF-8 bytes. A place is `[line, column in bytes]`, from 0.
- The window waits for nothing. Slow work runs in other processes: `omg-code --part NAME`, language servers, git, shells (`base/run.omg`).
- Ids of commands, settings, conditions and colours are those of VS Code 1.151.1. The keys come from `work/default_keys.omg`; a key whose
  command does not exist does nothing.

## What is there

- Text: many carets, 128 editing commands, folding, bracket pairs, sticky lines, minimap, wrapping, encodings, undo over several files, find and replace with
  regular expressions, texts of 100 MB (large files got their last change just before the stop).
- Window: tabs and groups, command palette, quick open, settings page, keyboard shortcuts page, status bar, notifications, explorer with file operations, several windows, hot exit, local history.
- Languages: a client for language servers with completion, hover, signature help, go to, peek, rename with preview, code actions, formatting, outline; JSON with schemas; Markdown preview.
- Git: changes, staging parts, branches, stashes, comparing, blame, timeline, graph of commits.
- Search view and search editor, terminal (not on Windows), tasks with problem matchers, `.editorconfig`, formatters that are programs.
- Extensions from open-vsx.org or a file: icons, languages, keys, settings, schemas, problem matchers, walkthroughs, language servers that lie in them.

## What was tested

All on Linux x86-64, without a screen. `tests/code.sh` has 50 parts. In one full run on the joined state 46 passed. Afterwards only tests were changed:

| Part | State |
| ---- | ----- |
| `files` | failed, because the test did not know that "Open Anyway" asks how. Repaired, 102 of 102 |
| `watch` | 45 of 46 twice while all parts ran, 46 of 46 beside one other part. Something about time, cause not found |
| `view` | **122 of 123.** Known fault: after some random steps (the 588th: side bar, write, undo, erase) a part of the window that is drawn again looks different from the whole |
| `graph` | **fails.** After "Create Branch" the graph does not come to show the history of the new branch, deleting the branch is not seen, and the test does not end. In the full run it used up the memory of a machine with 16 GB: run it alone, with a limit |

Many answers were compared with the real VS Code (editing commands, folding, comparing texts, scorers, lanes of the graph); `tests/code/ask/README.md` says how and what differs.

## Not tested

- The joined program was never looked at on a screen by anybody, nor used for work.
- Windows, macOS, 64-bit ARM and OMG OS. `scripts/try.sh --on "windows mac" code` was wanted and not run.
- `benchmarks/editors.omg` was written and not checked. There are no figures for speed beside VS Code.
- The branch on 218 or main, and the other suites of the repository on the branch.

## What VS Code has and this has not

- **Syntax colours and colour themes.** Nothing gives `model.tokens` for normal texts. Only the engine for regular expressions is there (`grammar/onig.omg`, `pattern.omg`). The README and the ADR speak of grammars and themes as if they worked.
- **Debugging**: no view, no breakpoints, no debug console, no `launch.json` that runs.
- **Snippets** (`editor.action.insertSnippet` does not exist), Emmet, a view for tests.
- A merge editor (`text/merge.omg` can compute it), workspace trust, `.code-workspace` files, zen mode, a custom title bar, side bars that can be rearranged (that is the patch).
- A page for bytes: `pages/hex*.omg` are in the repository and not in use.
- Code of extensions (JavaScript for Node.js) does not run, on purpose: ADR 112 has the reasons. Pages of HTML, notebooks, remote work, settings sync and the marketplace of Microsoft are not there either.

## Next steps, in this order

1. Put the branch on 218, run `tests/code.sh`, repair `graph` and `view`.
2. Colours: TextMate grammars on top of `grammar/onig.omg`, `model.tokens` as `tools/code/DESIGN.md` describes it (`line`, `pieces`, `kind_if`, `palette`, `on_change`), then themes from extensions and one light and one dark of its own.
3. Snippets, because suggestions of language servers need them.
4. Debugging with `omg-debug --dap` and other debug adapters. The old `tools/apps/code/debugger.omg` and `looking.omg` (at 3f48f1f66) show how it was done.
5. Windows, ARM and macOS, then open it on a real screen and work with it for a day.
6. The patch of the window: `work/workbench.omg` still makes `views.Activity` and `views.Holder`, which moved into files of their own.

## Traps

- At the top level of a file all turns of a loop share one variable, so procs made there see its last value. Inside a proc each turn has its own.
- A field of a subclass can hide a method of `Widget` (`shift`, `moved`, `parts`). Look in `tools/ui/core.omg` before you name one.
- In tests wait for a question (`u.wait(..., proc() { return wb.quick.is_open() })`) before you write into it: some are asked after git has answered.
- New texts of the window belong in `tools/lang/data`. Data from VS Code has its licence beside it.
