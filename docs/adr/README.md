# Decision records

One page for each decision that later work has to live with: what was
decided, why, and what it costs. They are numbered and never deleted. A
decision that changes gets a new page, and the old one says which page
replaced it.

| No. | Decision | State |
| --- | -------- | ----- |
| [1](0001-engineering-records.md) | Engineering records live in the repository | accepted |
| [2](0002-programs-on-omg-os.md) | OMG OS runs the Linux executables that `omg` builds | accepted; built |
| [3](0003-one-writer-for-src-and-bin.md) | One thread at a time changes `src/` and `bin/` | accepted |
| [6](0006-several-cores.md) | OMG OS runs on several cores under one kernel lock | accepted |
| [7](0007-omg-runs-machine-code.md) | `omg foo.omg` runs machine code, in its own process | accepted |
| [8](0008-layouts-in-raw-mode.md) | Raw mode names what is where in memory | accepted |
| [4](0004-the-desktop-is-programs.md) | The desktop is ordinary programs that speak what OMG programs already speak | accepted, not built yet |
| [4](0004-the-desktop-is-programs.md) | The desktop is ordinary programs that speak what OMG programs already speak | accepted; the window server is built |
| [5](0005-layout-and-start.md) | How OMG OS is laid out, and what starts what | accepted; the first program is built |
| [4](0004-the-desktop-is-programs.md) | The desktop is ordinary programs that speak what OMG programs already speak | accepted; built |
| [5](0005-layout-and-start.md) | How OMG OS is laid out, and what starts what | accepted; built |
| [7](0007-omg-runs-machine-code.md) | `omg foo.omg` runs machine code, in its own process | accepted |
| [8](0008-layouts-in-raw-mode.md) | Raw mode names what is where in memory | accepted |
| [9](0009-an-installed-disk.md) | An installed disk has a GPT, two ways to start, and one OMGFS | accepted; built |
| [10](0010-users-and-logging-in.md) | Users, passwords and logging in | accepted; built |

To add one, copy the headings of a page here: *Context*, *Decision*,
*Why not something else*, *Consequences*. Keep it to a page.
