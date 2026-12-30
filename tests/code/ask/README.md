# Asking the real VS Code

`tests/code/edit_test.omg` compares what our commands do to a text with what VS Code does. The answers are kept in `tests/code/data`, so nobody
needs VS Code to run the test. This is how they are made anew, and how many more cases than those can be compared:

1. `node edit_cases.mjs SEED COUNT KINDS [LANGUAGES] > cases.json` makes cases: pieces of real code with tabs, emoji, `\r\n`, empty lines, one or
   several carets in both directions, settings, and one to six commands one after the other. KINDS is `all` or some of the names in the file
   (`moves`, `writing`, `lines`, ...), with commas.
2. `edit.js` runs inside VS Code's window (through the debugger's port of a VS Code that was started with `--remote-debugging-port`, as an
   expression that is a function of the cases) and gives for each command the selections and the text after it, and what the lines were made of
   before it (`edit_test` has no grammars: it takes strings and comments as VS Code saw them).
3. `edit_test cases.json answers.json 10` says how often each command differs and shows the first ten.
4. `node edit_pick.mjs` chooses the few that are kept.

`edit_languages.json` has what the extensions of VS Code 1.151.1 say about 18 languages (brackets, comments, indentation, `onEnterRules`), taken
out of the running program. Those files are part of VS Code: Copyright (c) Microsoft Corporation, MIT licence.

`fold_cases.mjs` (SEED COUNT), `fold.js`, `fold_test` and `fold_pick.mjs` do the same for folding: what can be folded by indentation, by marks and
by what a language server says, all commands for it, and what becomes of closed blocks when the text changes. 2,600 cases, 4 differ.

`graph_cases.mjs` (the file `workbench.desktop.main.js` of VS Code, SEED, COUNT) makes histories by chance and asks VS Code's own function for the
lines of the graph of commits. 3,000 of them: none differs. All have one first commit: with several, VS Code ends all lines at the first of them.

## What differs, on purpose or not

- A command that changes nothing leaves a step for Undo in VS Code. Ours leaves none; both sides of the comparison pass over them.
- `editor.action.transpose` at the end of a line that ends with `\r\n`: VS Code makes one more line.
- `editor.action.reindentselectedlines` with two carets on one line: VS Code indents that line twice.
- `editor.action.removeBrackets` with several carets: after the first change on a line the test does not know any more what is a string.
- `deleteAllLeft` with several carets in one line with characters outside ASCII: VS Code is off by the difference between bytes and characters.
- How wide emoji and Chinese are in lines that are broken at a column is not compared: that is a question of the font.
- "Go to Next Folding Range" from the last block in the first one: VS Code goes to line 1, ours stays.
