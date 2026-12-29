# Tests of the code editor

`tests/code.sh` builds the editor (`tools/code`), the language server and the debugger, and then every
`*_test.omg` here, and runs them side by side. `tests/code.sh text shop` takes only these two.

There is no screen. `user.omg` is somebody with keys, a mouse, eyes and patience: `u.press("ctrl+shift+p")`,
`u.write("save all")`, `u.click("tab", "a.omg")`, `u.wait("the file is saved", proc() { ... })`. What it sees is what a
screen reader would, by role and name. `u.picture("/tmp/now.png")` helps while a test is written.

| File | What |
| --- | --- |
| `*_test.omg` | one part each, as its first lines say |
| `user.omg` | the user, and helpers for files |
| `data/` | answers of the real VS Code that ours are held against, and how they were got |

Each test has an empty folder (`CODE_TEST_DIR`) and a home of its own, no network, and no VS Code. A program that a
test needs and that is not installed (`git`, `gdb`, `python3`) is a reason to skip that part and say so, not to fail.
`CODE_PATIENCE` is how many ms something may take before a test gives up waiting, 30,000 where nothing is said.
